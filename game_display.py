#!/usr/bin/env python3
"""
game_display.py  –  Party Game display.

Run:  python3 game_display.py
Connects automatically to bridge.py (TCP 127.0.0.1:6000).
The lobby shows the room PIN and a QR code with the controller URL.
"""
from display.game_display import GameDisplay

if __name__ == '__main__':
    GameDisplay().run()
