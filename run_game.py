"""Run the bridge with the Pygame display or the Godot lobby on Linux."""

import os
import signal
import subprocess
import sys
import time
from contextlib import suppress
from pathlib import Path


def _exit_on_signal(signum, _frame) -> None:
    raise SystemExit(128 + signum)


def main() -> int:
    project_dir = Path(__file__).resolve().parent
    signal.signal(signal.SIGTERM, _exit_on_signal)
    processes = []
    try:
        display = [sys.executable, '-u', 'game_display.py']
        if '--3d' in sys.argv:
            engine = os.environ.get('GODOT', 'godot')
            display = [engine, '--path', 'godot', '--', '--python', sys.executable]
            if engine.lower().endswith('.exe'):
                display.append('--wsl')
            if '--shots' in sys.argv:
                display.append('--shots')
        for command in ([sys.executable, '-u', 'bridge.py'], display):
            process = subprocess.Popen(
                command, cwd=project_dir, start_new_session=True,
            )
            processes.append(process)

        while True:
            for process in processes:
                status = process.poll()
                if status is not None:
                    return status if status >= 0 else 128 - status
            time.sleep(0.1)
    except KeyboardInterrupt:
        return 130
    finally:
        for process in reversed(processes):
            with suppress(ProcessLookupError):
                os.killpg(process.pid, signal.SIGTERM)
        for process in processes:
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                with suppress(ProcessLookupError):
                    os.killpg(process.pid, signal.SIGKILL)
                process.wait()


if __name__ == '__main__':
    raise SystemExit(main())
