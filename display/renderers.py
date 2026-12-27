import math
import pygame
import qrcode
from display.constants import (
    ARENA_W, ARENA_H, PANEL_W, WIN_H,
    PAD_W, PAD_H, BALL_R, PAD_X0, PAD_X1,
    C, PLAYER_RGB, PLAYER_R, PHASE_LBL, PHASE_COL,
)
from display.fonts import Fonts



def _glow_circle(surf: pygame.Surface, color: tuple, cx: int, cy: int,
                 r: int, alpha: int = 60) -> None:
    s = pygame.Surface((r * 2 + 4, r * 2 + 4), pygame.SRCALPHA)
    pygame.draw.circle(s, (*color, alpha), (r + 2, r + 2), r)
    surf.blit(s, (cx - r - 2, cy - r - 2))



class ArenaRenderer:
    def __init__(self, screen: pygame.Surface, fonts: Fonts) -> None:
        self.screen = screen
        self.fonts  = fonts

        self.plate = pygame.Surface((ARENA_W, ARENA_H))
        self.plate.fill(C['arena'])
        for y in range(24, ARENA_H, 48):
            for x in range(24, ARENA_W, 48):
                pygame.draw.circle(self.plate, C['border'], (x, y + 1), 4)
                pygame.draw.circle(self.plate, C['grid'], (x, y), 4)
        pygame.draw.rect(self.plate, C['border'], self.plate.get_rect(), 4)

    def draw(self, _state: dict) -> None:
        self.screen.blit(self.plate, (0, 0))


def toy_head(surface, x, y, color, slot, radius, face='smile'):
    """Keep the silhouette tied to the seat as colors change."""
    box = pygame.Rect(x - radius, y - radius, 2 * radius, 2 * radius)
    if slot == 1:
        pygame.draw.rect(surface, color, box, border_radius=radius // 3)
    elif slot == 3:
        pygame.draw.polygon(surface, color, [(x, box.top), (box.right, y),
                                            (x, box.bottom), (box.left, y)])
    elif slot == 2:
        pygame.draw.polygon(surface, color, [(x, box.top), (box.right, box.bottom - 3),
                                            (box.left, box.bottom - 3)])
    else:
        pygame.draw.circle(surface, color, (x, y), radius)
    eye = max(1, radius // 9)
    span = radius // 4
    ink = C['border']
    pygame.draw.circle(surface, ink, (x - span, y), eye)
    if face == 'wink':
        pygame.draw.line(surface, ink, (x + span - eye, y), (x + span + eye, y), eye)
    else:
        pygame.draw.circle(surface, ink, (x + span, y), eye)
    if face == 'surprised':
        pygame.draw.circle(surface, ink, (x, y + span + eye), eye + 1)
    else:
        pygame.draw.arc(surface, ink, (x - span, y + eye, span * 2, span + eye),
                        math.pi, math.tau, eye)


class CoinRenderer:
    def __init__(self, screen: pygame.Surface, fonts: Fonts) -> None:
        self.screen = screen
        self.fonts  = fonts

    def draw_coin(self, x: float, y: float, tick: int = 0) -> None:
        ix, iy = int(x), int(y)
        r = 15
        # subtle bob
        iy += int(math.sin(tick * 0.06 + x * 0.05) * 2)
        _glow_circle(self.screen, C['gold'], ix, iy, r + 6, 35)
        pygame.draw.circle(self.screen, (0, 0, 0),       (ix+2, iy+3), r)
        pygame.draw.circle(self.screen, C['gold'],        (ix,   iy),   r)
        pygame.draw.circle(self.screen, (255, 255, 180),  (ix-4, iy-4), r//3)
        pygame.draw.circle(self.screen, (170, 140, 5),    (ix,   iy),   r, 2)
        lbl = self.fonts.xs.render('$', True, (110, 80, 0))
        self.screen.blit(lbl, (ix - lbl.get_width()//2, iy - lbl.get_height()//2))


class FloorRenderer:
    def __init__(self, screen: pygame.Surface, player_renderer) -> None:
        self.screen = screen
        self.players = player_renderer

    def draw(self, state: dict) -> None:
        board = state.get('floor', {})
        cols, rows = board.get('cols', 8), board.get('rows', 6)
        w, h = ARENA_W // cols, ARENA_H // rows
        ticks = board.get('ticks', 0) + state.get('result_ticks', 0)
        pygame.draw.rect(self.screen, C['border'], (0, 0, ARENA_W, ARENA_H))
        for i, tile in enumerate(board.get('tiles', '')):
            if tile == 'x':
                continue
            x, y = i % cols * w, i // cols * h
            rect = pygame.Rect(x + 2, y + 2, w - 4, h - 4)
            warning = tile == 'w'
            color = (173, 94, 49) if warning else ((53, 105, 107) if (i + i // cols) % 2 else (44, 90, 93))
            pygame.draw.rect(self.screen, color, rect, border_radius=8)
            pygame.draw.rect(self.screen, (255, 190, 108) if warning else C['grid'],
                             rect, 2, border_radius=8)
            if warning:
                # The crack distinguishes warning tiles by shape as well as color.
                pygame.draw.lines(self.screen, C['border'], False,
                                  [(x + 12, y + 12), (x + 37, y + 44), (x + 54, y + 34),
                                   (x + 65, y + 60), (x + w - 12, y + h - 12)], 4)
            else:
                pygame.draw.circle(self.screen, C['grid'], rect.center, 7, 2)

        fall_times = board.get('fell_at', [-1] * 4)
        for player in state.get('players', []):
            pid = player['id']
            if board.get('alive', 0) & (1 << pid):
                self.players.draw_player(player, show_score=False)
            elif fall_times[pid] >= 0:
                progress = (ticks - fall_times[pid]) / 28
                if 0 <= progress < 1:
                    color = PLAYER_RGB.get(player.get('color'), C['white'])
                    toy_head(self.screen, int(player['x']), int(player['y'] + 22 * progress),
                             color, pid, max(4, round(PLAYER_R * (1 - progress))), player.get('face'))


class PlayerRenderer:
    practice = False

    def __init__(self, screen: pygame.Surface, fonts: Fonts) -> None:
        self.screen = screen
        self.fonts  = fonts

    def draw_player(self, p: dict, bomb_holder: bool = False, tick: int = 0,
                    show_score: bool = True) -> None:
        x, y  = int(p['x']), int(p['y'])
        color = PLAYER_RGB.get(p.get('color', 'red'), C['white'])
        name  = p.get('name', '?')[:10]

        # outer glow
        glow_r = PLAYER_R + 10 + (int(math.sin(tick * 0.12) * 3) if bomb_holder else 0)
        glow_c = (255, 120, 0) if bomb_holder else color
        _glow_circle(self.screen, glow_c, x, y, glow_r, 45)

        # shadow
        sh = pygame.Surface((PLAYER_R*2+6, PLAYER_R*2+6), pygame.SRCALPHA)
        pygame.draw.circle(sh, (0, 0, 0, 80), (PLAYER_R+3, PLAYER_R+5), PLAYER_R)
        self.screen.blit(sh, (x - PLAYER_R, y - PLAYER_R))

        if bomb_holder:
            pygame.draw.circle(self.screen, (255, 120, 0), (x, y), PLAYER_R + 8, 3)

        toy_head(self.screen, x, y, color, p.get('id'), PLAYER_R, p.get('face'))

        ns  = self.fonts.sm.render(name, True, C['white'])
        nx  = x - ns.get_width()//2
        ny  = y - PLAYER_R - 22
        sh2 = self.fonts.sm.render(name, True, C['border'])
        self.screen.blit(sh2, (nx+1, ny+1))
        self.screen.blit(ns,  (nx,   ny))

        if show_score and not self.practice:
            sc = self.fonts.xs.render(str(p.get('score', 0)), True, C['gold'])
            self.screen.blit(sc, (x - sc.get_width()//2, ny - 16))


class PongRenderer:
    _BALL_LERP  = 0.55
    _PAD_LERP   = 0.25
    _TRAIL_LEN  = 10

    def __init__(self, screen: pygame.Surface, fonts: Fonts) -> None:
        self.screen   = screen
        self.fonts    = fonts
        self._ball_x  = float(ARENA_W / 2)
        self._ball_y  = float(ARENA_H / 2)
        self._pad0_y  = float(ARENA_H / 2)
        self._pad1_y  = float(ARENA_H / 2)
        self._last_ball = None
        self._direction = 0
        self._impact = None
        self._trail: list[tuple[float, float]] = []

    def _polygon(self, state: dict) -> None:
        pg = state['pong']
        self.screen.fill(C['pong_bg'], (0, 0, ARENA_W, ARENA_H))
        rows = {p['id']: p for p in state['match']['standings']}
        for i, side in enumerate(pg['sides']):
            player = rows[side['id']]
            color = PLAYER_RGB[player['color']]
            a = pygame.Vector2(side['x'], side['y'])
            b = pygame.Vector2(side['ex'], side['ey'])
            lives = side['lives']
            pygame.draw.line(self.screen, color if lives else C['dim'], a, b, 3 if lives else 16)
            if lives:
                pad = pygame.Vector2(side['px'], side['py'])
                half = (b-a).normalize()*54
                pygame.draw.line(self.screen, color, pad-half, pad+half, 12)
            caption = self.fonts.xs.render(f"{player['name']}  x{lives}", True, color)
            pos = [(78,180),(722,180),(400,586),(400,12)][i]
            self.screen.blit(caption,caption.get_rect(center=pos))
        pygame.draw.circle(self.screen,C['gold'],(int(pg['bx']),int(pg['by'])),10)

    def draw(self, state: dict, show_win_overlay: bool = False) -> None:
        pg  = state.get('pong', {})
        if pg.get('sides'):
            self._polygon(state)
            return
        bx  = float(pg.get('bx', ARENA_W/2))
        by  = float(pg.get('by', ARENA_H/2))
        py0 = float(pg.get('py0', ARENA_H/2))
        py1 = float(pg.get('py1', ARENA_H/2))
        s0  = pg.get('s0', 0)
        s1  = pg.get('s1', 0)
        win = pg.get('win', -1)
        spd = float(pg.get('spd', 6.5))

        now = pygame.time.get_ticks()
        if state.get('countdown_ticks', 0) > 0:
            self._ball_x, self._ball_y = bx, by
            self._pad0_y, self._pad1_y = py0, py1
            self._last_ball = None
            self._direction = 0
            self._impact = None
            self._trail.clear()
        if self._last_ball:
            old_x, old_y = self._last_ball
            dx = bx - old_x
            if abs(dx) > ARENA_W / 3:
                self._trail.clear()
                self._ball_x, self._ball_y = bx, by
                self._direction = 0
            elif dx:
                direction = 1 if dx > 0 else -1
                near_pad = min(old_x, ARENA_W - old_x) < PAD_W * 5
                if near_pad and direction == -self._direction:
                    self._impact = (old_x, old_y, now)
                self._direction = direction
        self._last_ball = (bx, by)

        self._ball_x += (bx  - self._ball_x) * self._BALL_LERP
        self._ball_y += (by  - self._ball_y) * self._BALL_LERP
        self._pad0_y += (py0 - self._pad0_y) * self._PAD_LERP
        self._pad1_y += (py1 - self._pad1_y) * self._PAD_LERP

        ibx  = int(self._ball_x)
        iby  = int(self._ball_y)
        ip0y = int(self._pad0_y)
        ip1y = int(self._pad1_y)

        # update trail
        self._trail.append((self._ball_x, self._ball_y))
        if len(self._trail) > self._TRAIL_LEN:
            self._trail.pop(0)

        pygame.draw.rect(self.screen, C['pong_bg'], (0, 0, ARENA_W, ARENA_H))

        # center dashes
        for y in range(8, ARENA_H, 24):
            pygame.draw.rect(self.screen, C['mid_line'], (ARENA_W//2 - 3, y, 6, 14))

        if self._impact:
            x, y, start = self._impact
            progress = (now - start) / 230
            if progress < 1:
                pygame.draw.circle(self.screen, C['gold'], (int(x), int(y)),
                                   12 + int(22 * progress), max(1, round(3 * (1 - progress))))
            else:
                self._impact = None

        # scores
        s0s = self.fonts.xl.render(str(s0), True, C['pad0'])
        s1s = self.fonts.xl.render(str(s1), True, C['pad1'])
        if not state.get('practice'):
            self.screen.blit(s0s, (ARENA_W//4   - s0s.get_width()//2, 18))
            self.screen.blit(s1s, (3*ARENA_W//4 - s1s.get_width()//2, 18))

        info = self.fonts.xs.render('FIRST TO 3 POINTS', True, C['dim'])
        self.screen.blit(info, (ARENA_W//2 - info.get_width()//2, 72))

        spd_s = self.fonts.xs.render(f'speed: {spd:.0f}', True, C['dim'])
        self.screen.blit(spd_s, (ARENA_W//2 - spd_s.get_width()//2, ARENA_H - 22))

        # pads
        self._draw_pad(PAD_X0, ip0y, C['pad0'], -14)
        self._draw_pad(PAD_X1, ip1y, C['pad1'], -12)

        # ball trail
        for i, (tx, ty) in enumerate(self._trail[:-1]):
            alpha = int(120 * (i / self._TRAIL_LEN))
            r     = max(2, int(BALL_R * 0.6 * (i / self._TRAIL_LEN)))
            ts    = pygame.Surface((r*2+2, r*2+2), pygame.SRCALPHA)
            pygame.draw.circle(ts, (220, 220, 255, alpha), (r+1, r+1), r)
            self.screen.blit(ts, (int(tx) - r - 1, int(ty) - r - 1))

        # ball glow + ball
        _glow_circle(self.screen, C['white'], ibx, iby, BALL_R + 8, 50)
        pygame.draw.circle(self.screen, (160, 160, 160), (ibx+2, iby+2), BALL_R)
        pygame.draw.circle(self.screen, C['white'],      (ibx,   iby),   BALL_R)
        pygame.draw.circle(self.screen, (220, 220, 255), (ibx-3, iby-3), BALL_R//3)

        pygame.draw.rect(self.screen, C['border'], (0, 0, ARENA_W, ARENA_H), 4)

        if show_win_overlay and win >= 0:
            col = C['pad0'] if win == 0 else C['pad1']
            ov  = self.fonts.xl.render(f'Team {win} wins!', True, col)
            self.screen.blit(ov, (ARENA_W//2 - ov.get_width()//2, ARENA_H//2 - 30))

    def _draw_pad(self, px: int, py: int, color: tuple, glow_off: int) -> None:
        _glow_circle(self.screen, color, px + PAD_W//2, py, PAD_H//2 + 10, 35)
        pygame.draw.rect(self.screen, color,
                         (px, py - PAD_H//2, PAD_W, PAD_H), border_radius=5)
        shine = pygame.Surface((PAD_W, PAD_H), pygame.SRCALPHA)
        pygame.draw.rect(shine, (255, 255, 255, 25), (0, 0, PAD_W, PAD_H//2), border_radius=5)
        self.screen.blit(shine, (px, py - PAD_H//2))


class VotingRenderer:
    def __init__(self, screen: pygame.Surface, fonts: Fonts) -> None:
        self.screen = screen
        self.fonts  = fonts

    def draw(self, state: dict) -> None:
        pygame.draw.rect(self.screen, C['arena'],  (0, 0, ARENA_W, ARENA_H))
        pygame.draw.rect(self.screen, C['border'], (0, 0, ARENA_W, ARENA_H), 4)

        title = self.fonts.lg.render('CHOOSE YOUR GAME', True, C['gold'])
        self.screen.blit(title, (ARENA_W//2 - title.get_width()//2, 30))

        vl = state.get('vote_left', 10)
        tc = C['red'] if vl <= 3 else C['white']
        ts = self.fonts.xl.render(f'{vl}s', True, tc)
        self.screen.blit(ts, (ARENA_W//2 - ts.get_width()//2, 76))

        games = [('Coins', C['vote_a']), ('Pong', C['vote_b']), ('Hot Potato', C['vote_c']),
                 ('Random', (77, 85, 107)), ('Falling Floor', C['vote_e']), ('Cosmic Sumo', (177, 69, 31)),
                 ('Color Rush', (172, 40, 127)), ('Cosmic Racers', (63, 117, 34)),
                 ('Blaster Battle', (174, 33, 75)), ('Light Trails', (12, 125, 134)), ('Tower Trouble', (194, 103, 34)), ('Cosmic Run', (65, 117, 2)), ('Pixel Pulse', (173, 54, 124)), ('Frost Drift', (35, 100, 189)), ('Crown Chase', (168, 117, 10)), ('Lava Climb', (179, 56, 36)), ('Sky Stack', (21, 134, 117)), ('Rocket Rush', (32, 90, 172)), ('Shopping Chaos', (171, 40, 113)), ('Lunar Rescue', (55, 139, 171)), ('Alien Abduction', (75, 146, 54))]
        for i, mode in enumerate(state['choices']):
            letter, key = 'ABCD'[i], 'v' + 'abcd'[i]
            name, color = games[mode]
            x = 183 + (i % 2) * 226
            y = 158 + (i // 2) * 128
            pygame.draw.rect(self.screen, C['border'], (x, y + 6, 208, 110), border_radius=16)
            pygame.draw.rect(self.screen, color, (x, y, 208, 110), border_radius=16)
            pygame.draw.circle(self.screen, C['panel'], (x + 31, y + 28), 16)
            glyph = self.fonts.sm.render(letter, True, C['white'])
            self.screen.blit(glyph, glyph.get_rect(center=(x + 31, y + 28)))
            self.screen.blit(self.fonts.md.render(name, True, C['white']), (x + 16, y + 60))
            count = state.get(key, 0)
            for dot in range(4):
                pygame.draw.circle(self.screen, C['white'] if dot < count else C['panel'],
                                   (x + 133 + dot * 17, y + 29), 5)

        players = state.get('players', [])
        votes   = state.get('votes', [-1,-1,-1,-1])
        vote_letters = ('A', 'B', 'C', 'D')
        y0 = 440

        for p in players:
            pid = p.get('id', 0)
            v   = votes[pid] if pid < 4 else -1
            pc  = PLAYER_RGB.get(p.get('color','red'), C['white'])
            nm  = self.fonts.md.render(p.get('name','?'), True, pc)
            ar  = self.fonts.md.render(' -> ',            True, C['dim'])
            vs  = self.fonts.md.render(vote_letters[v] if 0 <= v < len(vote_letters) else '?',
                                       True, C['white'] if v >= 0 else C['dim'])
            rw  = nm.get_width() + ar.get_width() + vs.get_width()
            rx  = ARENA_W//2 - rw//2
            self.screen.blit(nm, (rx, y0))
            self.screen.blit(ar, (rx + nm.get_width(), y0))
            self.screen.blit(vs, (rx + nm.get_width() + ar.get_width(), y0))
            y0 += 30


class LobbyRenderer:
    QR_SIZE = 156

    def __init__(self, screen: pygame.Surface, fonts: Fonts,
                 arena: ArenaRenderer, player_r: PlayerRenderer) -> None:
        self.screen   = screen
        self.fonts    = fonts
        self.arena    = arena
        self.player_r = player_r
        self._tick    = 0
        self._qr_surf: pygame.Surface | None = None
        self._qr_url: str | None = None
    def _make_qr(self, url: str, size: int) -> pygame.Surface:
        qr = qrcode.QRCode(border=4)
        qr.add_data(url)
        qr.make(fit=True)
        matrix = qr.get_matrix()
        module_size = size // len(matrix)
        offset = (size - len(matrix) * module_size) // 2
        surface = pygame.Surface((size, size))
        surface.fill((255, 255, 255))
        for y, row in enumerate(matrix):
            for x, dark in enumerate(row):
                if dark:
                    pygame.draw.rect(surface, (0, 0, 0), (
                        offset + x * module_size, offset + y * module_size,
                        module_size, module_size,
                    ))
        return surface

    def join_qr(self, state: dict) -> pygame.Surface | None:
        controller_url = state.get('controller_url')
        pin = state.get('pin')
        join_url = f'{controller_url}?pin={pin}' if controller_url and pin else None
        if join_url != self._qr_url:
            self._qr_surf = self._make_qr(join_url, self.QR_SIZE) if join_url else None
            self._qr_url = join_url
        return self._qr_surf

    def draw(self, state: dict) -> None:
        self._tick += 1
        self.arena.draw(state)

        def label(value, font, color, center):
            line = font.render(value, True, color)
            self.screen.blit(line, line.get_rect(center=center))

        label('Toy Factory', self.fonts.xl, C['white'], (400, 66))
        label('Scan to join the workshop', self.fonts.md, C['dim'], (400, 114))
        pygame.draw.rect(self.screen, C['panel'], (98, 155, 604, 207), border_radius=22)
        qr = self.join_qr(state)
        if qr:
            self.screen.blit(qr, (124, 180))
        else:
            label('QR unavailable' if state.get('pin') else 'Waiting for PIN',
                  self.fonts.sm, C['dim'], (202, 255))
        label('ROOM PIN', self.fonts.sm, C['dim'], (483, 211))
        label(str(state.get('pin') or '----'), self.fonts.xl, C['gold'], (483, 259))
        label(state.get('controller_url') or 'See bridge terminal for LAN setup',
              self.fonts.xs, C['dim'], (483, 320))

        players = {p['id']: p for p in state.get('players', [])}
        for slot in range(4):
            x = 130 + slot * 180
            p = players.get(slot)
            if p:
                label('Ready' if p.get('ready') else 'Not ready', self.fonts.xs,
                      C['green'] if p.get('ready') else C['p_red'], (x, 382))
                kind = p.get('color')
                y = 425 + round(3 * math.sin(self._tick / 25 + slot))
                toy_head(self.screen, x, y, PLAYER_RGB.get(kind, C['white']), slot, 26, p.get('face'))
            else:
                pygame.draw.circle(self.screen, C['dim'], (x, 425), 22, 2)
            name = self.fonts.sm.render(p['name'] if p else 'Open', True,
                                        C['white'] if p else C['dim'])
            if name.get_width() > 166:
                name = pygame.transform.smoothscale(name, (166, name.get_height()))
            self.screen.blit(name, name.get_rect(center=(x, 477)))
        pygame.draw.rect(self.screen, C['panel'], (40, 500, 720, 20), border_radius=10)
        for x in range(53, 750, 30):
            pygame.draw.circle(self.screen, C['grid'], (x, 510), 6)
            angle = self._tick / 26
            pygame.draw.line(self.screen, C['dim'], (x, 510),
                             (x + round(4 * math.cos(angle)), 510 + round(4 * math.sin(angle))), 2)
        hint = 'Match starts when everyone is ready' if len(players) >= 2 else 'Waiting for at least 2 players'
        label(hint, self.fonts.sm, C['white'], (400, 555))


class BombRenderer:
    _BOMB_COLOR   = (255, 120,  0)
    _FUSE_COLOR   = (255, 220, 50)

    def __init__(self, screen: pygame.Surface, fonts: Fonts,
                 arena: ArenaRenderer, player_r: PlayerRenderer) -> None:
        self.screen   = screen
        self.fonts    = fonts
        self.arena    = arena
        self.player_r = player_r
        self._tick    = 0

    def draw(self, state: dict) -> None:
        self._tick += 1
        self.arena.draw(state)

        bomb     = state.get('bomb', {})
        holder   = bomb.get('holder', -1)
        exploded = bomb.get('exploded', 0)
        players  = state.get('players', [])

        for player in players:
            is_holder = player.get('id', -1) == holder
            if exploded and is_holder:
                continue
            self.player_r.draw_player(player, bomb_holder=is_holder, tick=self._tick)
            if is_holder:
                x, y = int(player['x']), int(player['y'])
                _glow_circle(self.screen, self._BOMB_COLOR, x, y, 60, 18)
                ring = pygame.Surface((122, 122), pygame.SRCALPHA)
                pygame.draw.circle(ring, (*self._BOMB_COLOR, 55), (61, 61), 60, 2)
                self.screen.blit(ring, (x - 61, y - 61))
                self._draw_bomb_icon(x, max(22, y - PLAYER_R - 38))

        if exploded:
            self._draw_explosion(int(bomb.get('blast_x', ARENA_W // 2)),
                                 int(bomb.get('blast_y', ARENA_H // 2)),
                                 bomb.get('blast_progress', 1))
        else:
            self._draw_tick_indicator()

        pygame.draw.rect(self.screen, C['border'], (0, 0, ARENA_W, ARENA_H), 4)

    def _draw_explosion(self, x: int, y: int, progress: float) -> None:
        if progress >= 1:
            return
        layer = pygame.Surface((ARENA_W, ARENA_H), pygame.SRCALPHA)
        wave = 1 - (1 - progress) ** 2
        alpha = round(255 * (1 - progress))
        colors = ((255, 233, 162), C['gold'], self._BOMB_COLOR, C['p_red'])
        if progress < .24:
            pygame.draw.circle(layer, (*colors[0], round(215 * (1 - progress / .24))),
                               (x, y), 22 + round(wave * 88))
        for offset, strength in ((0, 1), (12, .5)):
            pygame.draw.circle(layer, (*colors[1], round(alpha * strength)), (x, y),
                               26 + round(132 * wave) - offset, max(1, round(7 * (1 - progress))))
        for i in range(32):
            angle = i * 2.39996
            distance = (45 + (i * 43) % 147) * wave + 12
            px = round(x + math.cos(angle) * distance)
            py = round(y + math.sin(angle) * distance + 36 * progress ** 2)
            size = max(1, round((4 + i % 7) * (1 - progress)))
            pygame.draw.polygon(layer, (*colors[i % len(colors)], alpha),
                                [(px, py - size), (px + size, py), (px, py + size), (px - size, py)])
        self.screen.blit(layer, (0, 0))

    def _draw_bomb_icon(self, cx: int, cy: int) -> None:
        t = self._tick
        r = 18

        _glow_circle(self.screen, self._BOMB_COLOR, cx, cy, r + 14, 40)
        pygame.draw.circle(self.screen, (0, 0, 0), (cx+3, cy+4), r)
        pygame.draw.circle(self.screen, self._BOMB_COLOR, (cx, cy), r)
        pygame.draw.circle(self.screen, (0, 0, 0), (cx, cy), r, 2)
        pygame.draw.circle(self.screen, (255, 200, 100), (cx - r//3, cy - r//3), r//4)
        if (t // 5) % 2 == 0:
            pygame.draw.circle(self.screen, self._FUSE_COLOR, (cx + r//2, cy - r - 4), 5)
        pygame.draw.arc(self.screen, C['gold'], (cx + 4, cy - 25, 16, 15), 0, math.pi, 3)

    def _draw_tick_indicator(self) -> None:
        t  = self._tick
        cx = ARENA_W // 2
        cy = 22
        for i, offset in enumerate((-30, 0, 30)):
            phase = (t // 12 + i) % 3
            alpha = 220 if phase == 0 else 60
            s = pygame.Surface((14, 14), pygame.SRCALPHA)
            pygame.draw.circle(s, (255, 120, 0, alpha), (7, 7), 7)
            self.screen.blit(s, (cx + offset - 7, cy - 7))


class PanelRenderer:
    def __init__(self, screen: pygame.Surface, fonts: Fonts,
                 connected_ref) -> None:
        self.screen        = screen
        self.fonts         = fonts
        self._connected_fn = connected_ref

    def draw(self, state: dict, fps: float = 0.0, join_qr: pygame.Surface | None = None) -> None:
        px = ARENA_W
        pygame.draw.rect(self.screen, C['panel'], (px, 0, PANEL_W, WIN_H))

        # gradient-like left strip
        for i in range(4):
            alpha = 20 - i * 5
            s = pygame.Surface((1, WIN_H), pygame.SRCALPHA)
            s.fill((255, 255, 255, alpha))
            self.screen.blit(s, (px + i, 0))

        pygame.draw.line(self.screen, C['border'], (px, 0), (px, WIN_H), 2)

        phase   = state.get('phase', 0)
        match = state.get('match', {})
        in_match = phase != 0 and bool(match.get('round'))
        players = match.get('standings', []) if in_match else state.get('players', [])

        cy = 18
        t1 = self.fonts.lg.render('Toy Factory', True, C['gold'])
        subtitle = ''
        if in_match and phase != 6:
            subtitle = f'ROUND {match["round"]} / {match["total"]}'
        elif not in_match and match.get('total'):
            subtitle = f'{match["total"]} ROUNDS'
        t2 = self.fonts.xs.render(subtitle, True, C['dim'])
        self.screen.blit(t1, (px + PANEL_W//2 - t1.get_width()//2, cy)); cy += 42
        self.screen.blit(t2, (px + PANEL_W//2 - t2.get_width()//2, cy)); cy += 22

        idx  = phase if phase < len(PHASE_LBL) else 0
        ph_s = self.fonts.sm.render(PHASE_LBL[idx], True, PHASE_COL[idx])
        self.screen.blit(ph_s, (px + PANEL_W//2 - ph_s.get_width()//2, cy)); cy += 28

        if state.get('practice'):
            title = self.fonts.sm.render('PRACTICE', True, C['gold'])
            self.screen.blit(title, title.get_rect(center=(px + PANEL_W // 2, cy + 18)))
            for i, p in enumerate(state['players']):
                y = cy + 72 + 62 * i
                color = PLAYER_RGB[p['color']]
                pygame.draw.circle(self.screen, color, (px+26, y), 10)
                label = self.fonts.sm.render(p['name'], True, color)
                self.screen.blit(label, (px+46, y-18))
                status = 'READY' if p['ready'] else 'Practicing'
                self.screen.blit(self.fonts.xs.render(status, True, C['green'] if p['ready'] else C['dim']), (px+46, y+5))
            return
        if phase in (2, 10, 12, 14, 15, 18, 22):
            tl = state.get('time_left', 0)
            tc = C['red'] if tl <= 8 else C['white']
            ts = self.fonts.xl.render(f'{tl}s', True, tc)
            self.screen.blit(ts, (px + PANEL_W//2 - ts.get_width()//2, cy))
        elif phase == 4 and state.get('result_seconds'):
            next_screen = 'Podium' if match.get('completed') == match.get('total') else 'Next round'
            timer = self.fonts.sm.render(f"{next_screen} in {state['result_seconds']}s", True, C['gold'])
            self.screen.blit(timer, timer.get_rect(center=(px + PANEL_W // 2, cy + 20)))
        elif phase == 8:
            for i, line in enumerate(('Move off cracked tiles', 'Last player standing wins')):
                hint = self.fonts.sm.render(line, True, C['dim'])
                self.screen.blit(hint, hint.get_rect(center=(px + PANEL_W // 2, cy + 13 + 22 * i)))
        cy += 60

        pygame.draw.line(self.screen, C['border'],
                         (px+10, cy), (px+PANEL_W-10, cy)); cy += 10

        if phase != 4:
            sc_l = self.fonts.sm.render('MATCH POINTS' if in_match else 'PLAYERS', True, C['dim'])
            self.screen.blit(sc_l, (px + PANEL_W//2 - sc_l.get_width()//2, cy))
        else:
            players = []
        cy += 22

        winners = set(state.get('result', {}).get('winners', []))
        for i, p in enumerate(players):
            col = PLAYER_RGB.get(p.get('color','red'), C['white'])
            highlighted = phase == 4 and p.get('name') in winners
            bg = C['row_hi'] if highlighted else C['row_lo']
            pygame.draw.rect(self.screen, bg,
                             (px+8, cy, PANEL_W-16, 38), border_radius=6)
            pygame.draw.rect(self.screen, col,
                             (px+8, cy, 5, 38), border_radius=3)
            label = f'{p["rank"]}.' if in_match else '•'
            rk = self.fonts.sm.render(label, True, C['dim'])
            self.screen.blit(rk, (px+16, cy+10))
            toy_head(self.screen, px + 48, cy + 19, col, p.get('id'), 12, p.get('face'))
            nm = self.fonts.sm.render(p.get('name','?')[:12], True, C['white'] if p.get('active', True) else C['dim'])
            if nm.get_width() > 137:
                nm = pygame.transform.smoothscale(nm, (137, nm.get_height()))
            self.screen.blit(nm, (px+67, cy+10))
            sc = self.fonts.md.render(str(p.get('points', 0)) if in_match else '', True, C['gold'])
            self.screen.blit(sc, (px+PANEL_W-18-sc.get_width(), cy+8))
            cy += 46

        if join_qr is not None:
            self.screen.blit(join_qr, (px + (PANEL_W - join_qr.get_width()) // 2, 386))
            hint = self.fonts.xs.render('SCAN TO WATCH', True, C['white'])
            self.screen.blit(hint, (px + (PANEL_W - hint.get_width()) // 2, 547))

        # connection status
        ok = self._connected_fn()
        st = self.fonts.xs.render(
            'Connected' if ok else 'Disconnected',
            True, C['green'] if ok else C['red'],
        )
        self.screen.blit(st, (px + PANEL_W//2 - st.get_width()//2, WIN_H - 32))

        # FPS counter
        fps_s = self.fonts.xs.render(f'{fps:.0f} fps', True, C['dim'])
        self.screen.blit(fps_s, (px + PANEL_W//2 - fps_s.get_width()//2, WIN_H - 16))
