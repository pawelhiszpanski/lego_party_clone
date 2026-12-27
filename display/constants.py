"""
display/constants.py
Stałe kolorów, rozmiarów i etykiet używanych w całym module display.
"""

ARENA_W, ARENA_H = 800, 600
PANEL_W          = 260
WIN_W            = ARENA_W + PANEL_W
WIN_H            = ARENA_H
FPS              = 60

PAD_W, PAD_H = 14, 88
BALL_R       = 10
PAD_X0       = PAD_W
PAD_X1       = ARENA_W - PAD_W * 2

C: dict[str, tuple[int, int, int]] = {
    'bg':       (16, 31, 37),
    'arena':    (25, 53, 59),
    'grid':     (36, 66, 73),
    'border':   (13, 37, 43),
    'panel':    (17, 41, 47),
    'white':    (255, 255, 255),
    'dim':      (171, 193, 188),
    'gold':     (255, 208, 106),
    'green':    ( 55, 210,  85),
    'red':      (220,  55,  55),
    'row_hi':   (53, 89, 78),
    'row_lo':   (33, 62, 67),
    'p_red':    (255, 128, 116),
    'p_blue':   (121, 175, 255),
    'p_green':  (101, 214, 154),
    'p_yellow': (255, 208, 94),
    'vote_a':   (34, 116, 109),
    'vote_b':   (52, 94, 145),
    'vote_c':   (161, 75, 57),
    'vote_e':   (122, 67, 144),
    'pong_bg':  (23, 53, 59),
    'pad0':     (121, 175, 255),
    'pad1':     (255, 128, 116),
    'mid_line': (66, 98, 103),
}

PLAYER_RGB: dict[str, tuple[int, int, int]] = {
    'red':    C['p_red'],
    'blue':   C['p_blue'],
    'green':  C['p_green'],
    'yellow': C['p_yellow'],
    'orange': (255, 163, 91),
    'purple': (196, 164, 255),
    'pink':   (255, 159, 202),
    'cyan':   (100, 223, 223),
}

PLAYER_R = 22

PHASE_LBL = ['LOBBY', 'VOTING', 'COINS', 'PONG', 'ROUND RESULTS', 'HOT POTATO', 'PODIUM', 'PAUSED', 'FALLING FLOOR', 'COSMIC SUMO', 'COLOR RUSH', 'COSMIC RACERS', 'BLASTER BATTLE', 'LIGHT TRAILS', 'TOWER TROUBLE', 'COSMIC RUN', 'PIXEL PULSE', 'FROST DRIFT', 'CROWN CHASE', 'LAVA CLIMB', 'SKY STACK', 'ROCKET RUSH', 'SHOPPING CHAOS', 'LUNAR RESCUE', 'ALIEN ABDUCTION']
PHASE_COL = [C['gold'], C['vote_c'], C['green'], C['vote_b'], C['red'], (220, 100, 20), C['gold'], C['dim'], C['white'], C['gold'], C['green'], C['gold'], C['red'], C['green'], C['gold'], C['green'], C['vote_b'], C['white'], C['gold'], C['red'], C['green'], C['vote_b'], C['gold'], C['green'], C['gold']]
