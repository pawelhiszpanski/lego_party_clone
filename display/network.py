import socket
import threading
import time
import json
from typing import Any


class NetworkClient:
    STATE_TIMEOUT = 3.0
    DEFAULT_STATE: dict[str, Any] = {
        'phase': 0, 'time_left': 30, 'vote_left': 10,
        'va': 0, 'vb': 0, 'vc': 0, 'vd': 0,
        'votes': [-1, -1, -1, -1],
        'last_game': 0, 'players': [], 'coins': [],
        'pong': {'bx': 400, 'by': 300, 'py0': 300, 'py1': 300,
                 's0': 0, 's1': 0, 'win': -1, 'spd': 6.5},
        'bomb': {'holder': -1, 'time_left': 20, 'exploded': 0},
        'result': {'winners': [], 'eliminated': None},
        'pin': '',
    }

    def __init__(self, host: str, port: int = 6000) -> None:
        self.host      = host
        self.port      = port
        self.state     = dict(self.DEFAULT_STATE)
        self.lock      = threading.Lock()
        self.connected = False

    def start(self) -> None:
        threading.Thread(target=self._run, daemon=True).start()

    def get_state(self) -> dict[str, Any]:
        with self.lock:
            return dict(self.state)

    def _run(self) -> None:
        while True:
            try:
                with socket.create_connection((self.host, self.port), timeout=self.STATE_TIMEOUT) as s:
                    s.sendall(b'DISPLAY\n')
                    deadline = time.monotonic() + self.STATE_TIMEOUT
                    buf = b''
                    while True:
                        remaining = deadline - time.monotonic()
                        if remaining <= 0:
                            raise TimeoutError('No valid game state received')
                        s.settimeout(remaining)
                        data = s.recv(8192)
                        if not data:
                            break
                        buf += data
                        while b'\n' in buf:
                            line, buf = buf.split(b'\n', 1)
                            if not line.startswith(b'STATE:'):
                                continue
                            try:
                                state = json.loads(line[6:].decode('utf-8'))
                            except (json.JSONDecodeError, UnicodeDecodeError):
                                continue
                            if not isinstance(state, dict) or not isinstance(state.get('phase'), int):
                                continue
                            deadline = time.monotonic() + self.STATE_TIMEOUT
                            with self.lock:
                                self.state = state
                                self.connected = True
            except OSError as e:
                print(f'[DISPLAY] {e}, reconnecting in 2s')
            finally:
                with self.lock:
                    self.state = dict(self.DEFAULT_STATE)
                    self.connected = False
                time.sleep(2)
