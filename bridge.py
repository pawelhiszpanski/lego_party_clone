#!/usr/bin/env python3
"""
bridge.py  –  WebSocket relay + C-server launcher.

Architecture:
  Browser      -> WebSocket:8080  -> bridge.py -> TCP:15001 -> game_server (C)
  game_display -> TCP:127.0.0.1:6000 -> bridge.py -> TCP:15001 -> game_server (C)

The C server generates a random 4-digit PIN on startup and includes it in
every STATE broadcast.  bridge.py reads it from stderr so it can inject
ROOM:<pin> into the WebSocket stream before a successful join or reconnect.
"""
import atexit
import json
import os
import signal
import socket
import subprocess
import threading
import time
from collections.abc import Iterator
from contextlib import suppress
from ipaddress import IPv4Address

from flask import Flask, request, send_from_directory
from flask_sock import Sock
from simple_websocket import ConnectionClosed

BRIDGE_PORT  = 8080       # WebSocket / HTTP port (phones connect here)
DISPLAY_PORT = 6000       # TCP port for game_display.py
SERVER_PORT  = 15001      # internal TCP port for the C game server
STATIC_DIR   = os.path.join(os.path.dirname(__file__), 'static')
SERVER_BIN   = os.path.join(os.path.dirname(__file__), 'game_server')

app  = Flask(__name__)
sock = Sock(app)

def _get_local_ip() -> str | None:
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            probe.connect(('8.8.8.8', 80))
            return probe.getsockname()[0]
    except OSError:
        return None


def _get_controller_url() -> str | None:
    host = os.environ.get('CONTROLLER_IP') or _get_local_ip()
    if host is None:
        return None
    try:
        address = IPv4Address(host)
    except ValueError:
        raise SystemExit('CONTROLLER_IP must be a valid IPv4 address') from None
    if address.is_loopback or address.is_unspecified:
        return None
    return f'http://{address}:{BRIDGE_PORT}/'


CONTROLLER_URL = _get_controller_url()

# ── C-server management ───────────────────────────────────────────────────────

_server_proc: subprocess.Popen | None = None
_server_pin:  str | None              = None
_pin_ready    = threading.Event()
_latest_display_state: tuple[float, str] | None = None


def _launch_server() -> None:
    global _server_proc, _server_pin
    _server_proc = subprocess.Popen(
        [SERVER_BIN, str(SERVER_PORT)],
        stderr=subprocess.PIPE,
        stdout=subprocess.DEVNULL,
    )

    def _read_stderr():
        global _server_pin
        for raw in _server_proc.stderr:
            line = raw.decode('utf-8', errors='replace').strip()
            print('[C]', line)
            if 'PIN:' in line and not _pin_ready.is_set():
                try:
                    _server_pin = line.split('PIN:')[1].strip().split()[0]
                    _pin_ready.set()
                except Exception:
                    pass
        _pin_ready.set()

    threading.Thread(target=_read_stderr, daemon=True).start()


def _stop_server() -> None:
    if _server_proc is None or _server_proc.poll() is not None:
        return
    _server_proc.terminate()
    try:
        _server_proc.wait(timeout=3)
    except subprocess.TimeoutExpired:
        _server_proc.kill()
        _server_proc.wait()


def _exit_on_signal(signum, _frame) -> None:
    raise SystemExit(128 + signum)


def _connect_to_server(timeout: float = 5.0) -> socket.socket:
    """Open a TCP connection to the C game server; retry for up to *timeout* seconds."""
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            s = socket.create_connection(('127.0.0.1', SERVER_PORT), timeout=1.0)
            s.settimeout(None)
            return s
        except OSError:
            time.sleep(0.1)
    raise RuntimeError(f'Cannot connect to game_server on port {SERVER_PORT}')


# ── Relay helpers ─────────────────────────────────────────────────────────────

def _recv_lines(s: socket.socket) -> Iterator[str]:
    """Yield decoded, stripped lines from *s*."""
    buf = b''
    while True:
        try:
            chunk = s.recv(8192)
        except OSError:
            break
        if not chunk:
            break
        buf += chunk
        while b'\n' in buf:
            line, buf = buf.split(b'\n', 1)
            yield line.decode('utf-8', errors='replace').strip()


def _send_player_line(ws, line: str) -> None:
    if _server_pin is not None and line.startswith(('WELCOME:', 'RECONNECT:')):
        ws.send(f'ROOM:{_server_pin}')
    ws.send(line)


def _tcp_to_ws(lines: Iterator[str], ws) -> None:
    """
    Relay TCP lines -> WebSocket.
    Send the room PIN before acknowledging the phone's join or reconnect.
    """
    try:
        for line in lines:
            _send_player_line(ws, line)
    except (ConnectionClosed, OSError):
        pass
    finally:
        with suppress(ConnectionClosed, OSError):
            ws.close()


def _pipe(src: socket.socket, dst: socket.socket) -> None:
    """Forward raw bytes from *src* to *dst* (for display relay)."""
    try:
        while True:
            data = src.recv(8192)
            if not data:
                break
            dst.sendall(data)
    except OSError:
        pass


# ── WebSocket handler (players / phones) ─────────────────────────────────────

@sock.route('/ws')
def ws_handler(ws):
    tcp: socket.socket | None = None
    try:
        while True:
            msg = ws.receive(timeout=35)
            if msg is None:
                break
            msg = msg.strip()
            if not msg:
                continue

            # CREATE:Name is treated as JOIN:PIN:Name (same C-server command)
            if msg.startswith('CREATE:'):
                name = msg[7:]
                msg  = f'JOIN:{_server_pin or ""}:{name}'

            data = (msg + '\n').encode()
            if tcp is not None:
                tcp.sendall(data)
                continue

            if not msg.startswith(('JOIN:', 'RESUME:')):
                continue

            # Only a successfully joined controller keeps a C-server connection.
            response = 'ERROR:Game server unavailable'
            try:
                tcp = _connect_to_server()
                tcp.settimeout(3.0)
                tcp.sendall(data)
                lines = _recv_lines(tcp)
                deadline = time.monotonic() + 3.0
                for line in lines:
                    if line.startswith('TOKEN:'):
                        ws.send(line)
                    if line.startswith(('WELCOME:', 'RECONNECT:', 'ERROR:')):
                        response = line
                        break
                    if time.monotonic() >= deadline:
                        break
            except (OSError, RuntimeError):
                pass

            if response.startswith('ERROR:'):
                if tcp is not None:
                    tcp.close()
                    tcp = None
                ws.send(response)
                continue

            tcp.settimeout(None)
            _send_player_line(ws, response)
            threading.Thread(target=_tcp_to_ws, args=(lines, ws), daemon=True).start()

    except (ConnectionClosed, OSError):
        pass
    except Exception as e:
        print(f'[WS] error: {e}')
    finally:
        if tcp is not None:
            with suppress(OSError):
                tcp.shutdown(socket.SHUT_RDWR)
            tcp.close()


# ── TCP relay for game_display.py ─────────────────────────────────────────────

def _handle_display(conn: socket.socket) -> None:
    """
    game_display.py connects here (DISPLAY_PORT) and sends 'DISPLAY\n'.
    We open a fresh TCP connection to the C server, register it as DISPLAY,
    then relay traffic bidirectionally, adding the controller URL to STATE.
    """
    srv: socket.socket | None = None
    try:
        srv = _connect_to_server()
        srv.sendall(b'DISPLAY\n')   # register as display with C server

        controller_url = json.dumps(CONTROLLER_URL)

        def _display_forward(src, dst):
            global _latest_display_state
            try:
                for line in _recv_lines(src):
                    if line.startswith('STATE:{') and line.endswith('}'):
                        _latest_display_state = time.monotonic(), line[6:]
                        line = line[:-1] + f',"controller_url":{controller_url}}}'
                    dst.sendall((line + '\n').encode('utf-8'))
            except OSError:
                pass
            finally:
                with suppress(OSError):
                    dst.shutdown(socket.SHUT_RDWR)

        t = threading.Thread(target=_display_forward, args=(srv, conn), daemon=True)
        t.start()
        _pipe(conn, srv)
    except Exception as e:
        print(f'[DISPLAY relay] {e}')
    finally:
        for s in (conn, srv):
            if s:
                try:
                    s.close()
                except OSError:
                    pass


def _start_display_server() -> None:
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    try:
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind(('127.0.0.1', DISPLAY_PORT))
        srv.listen(20)
    except OSError:
        srv.close()
        raise
    print(f'[DISPLAY] TCP relay ready on port {DISPLAY_PORT}')
    threading.Thread(target=_display_server, args=(srv,), daemon=True).start()


def _display_server(srv: socket.socket) -> None:
    while True:
        try:
            conn, _ = srv.accept()
            threading.Thread(target=_handle_display, args=(conn,), daemon=True).start()
        except OSError:
            break
    srv.close()


# ── Flask HTTP routes ─────────────────────────────────────────────────────────

@app.route('/')
def index():
    return send_from_directory(STATIC_DIR, 'controller.html')


@app.get('/fonts/exo.ttf')
def controller_font():
    return send_from_directory(os.path.join(app.root_path, 'godot'), 'Exo.ttf')


@app.route('/room-status')
def room_status():
    snapshot = _latest_display_state
    if snapshot is None or time.monotonic() - snapshot[0] > 2.0:
        return {}, 503
    try:
        state = json.loads(snapshot[1])
    except ValueError:
        return {}, 503
    match = state.get('match', {})
    return {'phase': state['phase'], 'round': match.get('round', 0), 'total': match.get('total', 0)}


@app.get('/spectate')
def spectate():
    if _server_pin is None:
        return {}, 503
    if request.args.get('pin') != _server_pin:
        return {}, 403
    snapshot = _latest_display_state
    if snapshot is None or time.monotonic() - snapshot[0] > 2.0:
        return {}, 503
    try:
        state = json.loads(snapshot[1])
    except ValueError:
        return {}, 503
    view = {key: state[key] for key in (
        'phase', 'practice', 'players', 'match', 'time_left', 'vote_left', 'coins', 'pong', 'result_seconds',
        'flight_ticks',
        'countdown_ticks',
    )}
    view['bomb'] = {'holder': state['bomb']['holder']}
    for game in ('crown', 'lava', 'rocket', 'shop', 'rescue', 'alien', 'stack'):
        if game in state:
            view[game] = state[game]
    if 'ice' in state:
        view['ice'] = state['ice']
    if 'pixel' in state:
        view['pixel'] = state['pixel']
    if 'run' in state:
        view['run'] = state['run']
    if 'tower' in state:
        view['tower'] = state['tower']
    if 'trails' in state:
        view['trails'] = state['trails']
    if 'battle' in state:
        view['battle'] = state['battle']
    if 'race' in state:
        view['race'] = state['race']
    if 'rush' in state:
        view['rush'] = state['rush']
    if 'sumo' in state:
        view['sumo'] = state['sumo']
    if 'floor' in state:
        view['floor'] = state['floor']
    return view, 200, {'Cache-Control': 'no-store'}


# ── Entry point ───────────────────────────────────────────────────────────────

if __name__ == '__main__':
    if not os.path.isfile(SERVER_BIN):
        print(f'ERROR: {SERVER_BIN} not found.')
        print('Build:  gcc -O2 -o game_server server.c -lpthread -lm')
        raise SystemExit(1)

    signal.signal(signal.SIGTERM, _exit_on_signal)
    atexit.register(_stop_server)
    _launch_server()

    if not _pin_ready.wait(timeout=6.0) or _server_pin is None:
        raise SystemExit(f'[BRIDGE] No game PIN received. Check server port {SERVER_PORT}.')
    print(f'[BRIDGE] Game PIN from C server: {_server_pin}')

    try:
        _start_display_server()
    except OSError as e:
        raise SystemExit(f'[DISPLAY] Cannot bind on port {DISPLAY_PORT}: {e}') from None

    # 4. Print banner
    print('=' * 55)
    print('  Party Game  –  Server Ready')
    print('=' * 55)
    if CONTROLLER_URL:
        print(f'  Controller URL:  {CONTROLLER_URL}')
    else:
        print('  Controller URL unavailable. Set CONTROLLER_IP to the host LAN address.')
    print(f'  Room PIN:        {_server_pin}')
    print(f'  C game server:   port {SERVER_PORT}')
    print(f'  Display relay:   port {DISPLAY_PORT}')
    print('=' * 55)

    # 5. Run Flask (handles WebSocket + HTTP)
    app.run(host='0.0.0.0', port=BRIDGE_PORT, threaded=True)
