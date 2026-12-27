import math
import sys
import pygame

from display.constants import WIN_W, WIN_H, FPS, ARENA_W, ARENA_H, C, PLAYER_RGB
from display.fonts import Fonts
from display.network import NetworkClient
from display.podium import PodiumRenderer
from display.round_results import RoundStandingsRenderer
from display.renderers import (
    ArenaRenderer, CoinRenderer, PlayerRenderer,
    PongRenderer, VotingRenderer, LobbyRenderer,
    BombRenderer, FloorRenderer, PanelRenderer,
)

SERVER_HOST = '127.0.0.1'
SERVER_PORT = 6000


class GameDisplay:
    def __init__(self) -> None:
        pygame.init()
        pygame.display.set_mode((WIN_W, WIN_H), pygame.RESIZABLE)
        self.screen = pygame.Surface((WIN_W, WIN_H)).convert()
        pygame.display.set_caption('Toy Factory')
        self.clock  = pygame.time.Clock()
        self._tick  = 0
        self._phase = None
        self._coin_scores = {}
        self._pickups = []

        self._fonts = Fonts()
        self._countdown_digits = {
            digit: (self._fonts.countdown.render(str(digit), True, C['gold']),
                    self._fonts.countdown.render(str(digit), True, C['border']))
            for digit in (1, 2, 3)
        }

        self.net = NetworkClient(SERVER_HOST, SERVER_PORT)
        self.net.start()

        arena_r  = ArenaRenderer(self.screen, self._fonts)
        coin_r   = CoinRenderer(self.screen, self._fonts)
        player_r = PlayerRenderer(self.screen, self._fonts)

        self.pong_r   = PongRenderer(self.screen, self._fonts)
        self.voting_r = VotingRenderer(self.screen, self._fonts)
        self.lobby_r  = LobbyRenderer(self.screen, self._fonts,
                                      arena_r, player_r)
        self.bomb_r   = BombRenderer(self.screen, self._fonts, arena_r, player_r)
        self.floor_r  = FloorRenderer(self.screen, player_r)
        self.podium_r = PodiumRenderer(self.screen, self._fonts)
        self.round_standings = RoundStandingsRenderer(self.screen, self._fonts)
        self.panel_r  = PanelRenderer(self.screen, self._fonts,
                                      lambda: self.net.connected)

        self._arena_r  = arena_r
        self._coin_r   = coin_r
        self._player_r = player_r

    def run(self) -> None:
        while True:
            for e in pygame.event.get():
                if e.type == pygame.QUIT:
                    pygame.quit(); sys.exit()
                if e.type == pygame.KEYDOWN and e.key == pygame.K_ESCAPE:
                    pygame.quit(); sys.exit()

            self._tick += 1
            self.screen.fill(C['bg'])
            state = self.net.get_state()
            phase = state.get('phase', 0)
            self._player_r.practice = state.get('practice', False)

            if phase != self._phase:
                self._phase = phase
                self._phase_start = pygame.time.get_ticks()
                self._coin_scores.clear()
                self._pickups.clear()

            if phase == 0:
                self.lobby_r.draw(state)
            elif phase == 1:
                self.voting_r.draw(state)
            elif phase == 2:
                self._arena_r.draw(state)
                for coin in state.get('coins', []):
                    self._coin_r.draw_coin(coin['x'], coin['y'], self._tick)
                for p in state.get('players', []):
                    self._player_r.draw_player(p, tick=self._tick)
                self._draw_pickups(state.get('players', []))
            elif phase == 3:
                self.pong_r.draw(state, show_win_overlay=True)
            elif phase == 4:
                self._draw_ended(state)
            elif phase == 5:
                self.bomb_r.draw(state)
            elif phase == 6:
                self.podium_r.draw(state.get('match', {}))
            elif phase == 7:
                self._draw_paused(state.get('match', {}))
            elif phase == 18:
                self._draw_crown(state)
            elif phase == 24:
                self._draw_alien(state)
            elif phase == 23:
                self._draw_rescue(state)
            elif phase == 22:
                self._draw_shop(state)
            elif phase == 21:
                self._draw_rocket(state)
            elif phase == 20:
                self._draw_stack(state)
            elif phase == 19:
                self._draw_lava(state)
            elif phase == 17:
                self._draw_ice(state)
            elif phase == 16:
                self._draw_pixel(state)
            elif phase == 15:
                self._draw_run(state)
            elif phase == 14:
                self._draw_tower(state)
            elif phase == 13:
                self._draw_trails(state)
            elif phase == 12:
                self._draw_battle(state)
            elif phase == 11:
                self._draw_race(state)
            elif phase == 10:
                self._draw_rush(state)
            elif phase == 9:
                self._draw_sumo(state)
            elif phase == 8:
                self.floor_r.draw(state)

            countdown_ticks = state.get('countdown_ticks', 0)
            if countdown_ticks > 0 and not state.get('flight_ticks') and not state.get('expand_ticks'):
                self._draw_countdown(countdown_ticks)
                rule = state.get('round_rule')
                if rule:
                    caption = self._fonts.md.render(rule, True, C['white'])
                    width = min(caption.get_width(), ARENA_W - 80)
                    if width < caption.get_width():
                        height = round(caption.get_height() * width / caption.get_width())
                        caption = pygame.transform.smoothscale(caption, (width, height))
                    bounds = caption.get_rect(center=(ARENA_W // 2, ARENA_H - 80))
                    pygame.draw.rect(self.screen, C['panel'], bounds.inflate(28, 16), border_radius=12)
                    self.screen.blit(caption, bounds)

            qr = self.lobby_r.join_qr(state) if phase != 0 else None
            self.panel_r.draw(state, fps=self.clock.get_fps(), join_qr=qr)
            self._present()
            self.clock.tick(FPS)

    def _draw_countdown(self, ticks: int) -> None:
        digit = (ticks - 1) // FPS + 1
        progress = (digit * FPS - ticks) / FPS
        glyph, shadow = self._countdown_digits[digit]
        scale = .65 + progress * 1.05
        size = tuple(round(length * scale) for length in glyph.get_size())
        fade = max(0.0, (progress - .22) / .78)
        alpha = round(255 * (1 - fade ** 1.35))
        blur = max(0.0, (progress - .4) / .6)
        # Downsampling before scaling up softens the edges as the digit fades.
        softened_size = tuple(max(3, round(length / (1 + 13 * blur))) for length in size)
        center = (ARENA_W // 2, ARENA_H // 2)
        for source, offset, opacity in ((shadow, 6, round(alpha * .8)), (glyph, 0, alpha)):
            image = pygame.transform.smoothscale(source, softened_size)
            if softened_size != size:
                image = pygame.transform.smoothscale(image, size)
            image.set_alpha(opacity)
            self.screen.blit(image, image.get_rect(center=(center[0], center[1] + offset)))

    def _draw_pickups(self, players: list[dict]) -> None:
        now = pygame.time.get_ticks()
        for player in players:
            pid, score = player['id'], player['score']
            gained = score - self._coin_scores.get(pid, score)
            if gained > 0:
                label = self._fonts.md.render(f'+{gained}', True, C['gold'])
                self._pickups.append((now, player['x'], player['y'], label))
            self._coin_scores[pid] = score
        self._pickups = [item for item in self._pickups if now - item[0] < 650]
        for start, x, y, label in self._pickups:
            progress = (now - start) / 650
            label.set_alpha(round(255 * (1 - progress ** 2)))
            self.screen.blit(label, label.get_rect(center=(int(x), max(16, int(y - 32 - 40 * progress)))))

    def _present(self) -> None:
        window = pygame.display.get_surface()
        bounds = window.get_rect()
        viewport = self.screen.get_rect().fit(bounds)
        if viewport != bounds:
            window.fill(C['bg'])

        if viewport.size == self.screen.get_size():
            window.blit(self.screen, viewport)
        elif viewport.width and viewport.height:
            pygame.transform.smoothscale(self.screen, viewport.size, window.subsurface(viewport))
        pygame.display.flip()

    def _draw_crown(self, state):
        self._arena_r.draw(state)
        for x in (245, 555):
            for y in (175, 425):
                pygame.draw.circle(self.screen, (105, 84, 152), (x, y), 42)
        for x in (77, 723):
            pygame.draw.circle(self.screen, (189, 99, 255), (x, 300), 34)
        for y in (90, 510):
            pygame.draw.circle(self.screen, (56, 236, 207), (400, y), 33)
        owner = state['crown']['owner']
        if owner < 0:
            pygame.draw.circle(self.screen, C['gold'], (400, 300), 17)
        for p in state['players']:
            if p['id'] == owner:
                pygame.draw.circle(self.screen, C['gold'], (p['x'], p['y']), 34)
            self._player_r.draw_player(p, show_score=False)

    def _draw_alien(self, state):
        pygame.draw.rect(self.screen, (48, 112, 64), (0, 0, 800, 600))
        data = state['alien']
        for a in data['animals']:
            if not a['wait']:
                color = [C['white'], (190, 182, 170), C['panel'], C['gold']][a['kind']]
                pygame.draw.circle(self.screen, color, (a['x'], a['y']), 10 + 3*a['kind'])
        for p in state['players']:
            s = data['craft'][p['id']]
            pos = (p['x'], p['y'])
            color = PLAYER_RGB[p['color']]
            pygame.draw.circle(self.screen, color, pos, 62 if s['beam'] else 35, 4)
            self._player_r.draw_player(p)

    def _draw_rescue(self, state):
        self._arena_r.draw(state)
        r = state['rescue']
        colors = {p['id']: PLAYER_RGB[p['color']] for p in state['players']}
        for k, h in enumerate(r['pads']):
            rect = (16+112*k, 515-h, 96, h)
            pygame.draw.rect(self.screen, (95, 48, 132), rect)
            tint = colors.get(r['winner'], C['white']) if k == r['target'] else (214, 82, 171)
            pygame.draw.rect(self.screen, tint, (*rect[:3], 12))
        for p in state['players']:
            s = r['ships'][p['id']]
            pos = pygame.Vector2(p['x'], 515-p['y'])
            model = [pygame.Vector2(x,y).rotate_rad(s['tilt'])+pos for x,y in [(0,-25),(17,24),(-17,24)]]
            pygame.draw.polygon(self.screen, colors[p['id']], model)
            pygame.draw.rect(self.screen, C['white'], (pos.x-30,pos.y-35,s['hold'],4))

    def _draw_shop(self, state):
        self._arena_r.draw(state)
        data = state['shop']
        colors = [(81,238,255),(255,184,51),(120,255,132),(255,117,219)]
        for k, kind in enumerate(data['stock']):
            pos = (235+110*(k%4),150+100*(k//4))
            pygame.draw.circle(self.screen, C['dim'], pos, 40, 2)
            if kind>=0:
                pygame.draw.circle(self.screen, colors[kind], pos, 30)
        for p in state['players']:
            b = data['buyers'][p['id']]
            c = b['corner']
            pos = (715 if c%2 else 85, 520 if c>=2 else 80)
            pygame.draw.circle(self.screen, PLAYER_RGB[p['color']], pos, 65, 5)
            pygame.draw.circle(self.screen, colors[b['order']], pos, 32)
            if b['carry']>=0:
                pygame.draw.circle(self.screen, colors[b['carry']], (p['x']+29,p['y']-25), 13)
            self._player_r.draw_player(p)

    def _draw_rocket(self, state):
        self._arena_r.draw(state)
        data = state['rocket']
        base = 530 + data['floor']
        pygame.draw.line(self.screen, C['red'], (0,530), (800,530), 4)
        for k, x in enumerate(data['gaps']):
            for side in (-1,1):
                for j in range(4):
                    cx = x+side*(106+j*52) if j<2 else 400+side*(400-(j-2)*44)
                    pygame.draw.circle(self.screen, (111,99,150), (cx,base-200*(k+1)), 38)
        pygame.draw.rect(self.screen, C['green'], (333,base-3010,134,10))
        for p in state['players']:
            if not data['pilots'][p['id']]['dead']:
                pygame.draw.circle(self.screen, PLAYER_RGB[p['color']], (p['x'],base-p['y']), 14)

    def _draw_stack(self, state):
        self._arena_r.draw(state)
        for i, p in enumerate(state['players']):
            s = state['stack'][p['id']]
            x = 400 + (i - (len(state['players'])-1)/2) * 200
            for k, (a, b, w, d) in enumerate(s['rows']):
                rect = (x+(a+b)*.55-(w+d)*.28, 490-25*k, (w+d)*.56, 22)
                pygame.draw.rect(self.screen, PLAYER_RGB[p['color']], rect)
            if not s['cool']:
                rect = (x+(a+b+s['offset'])*.55-(w+d)*.28, 470-25*len(s['rows']), (w+d)*.56, 22)
                pygame.draw.rect(self.screen, C['gold'], rect)

    def _draw_lava(self, state):
        self._arena_r.draw(state)
        lava = state['lava']
        for i, p in enumerate(state['players']):
            s = lava['climbers'][p['id']]
            left = 400 + (i - len(state['players']) / 2) * 200
            for k, x in enumerate(lava['ledges']):
                color = (130, 118, 153)
                if k and k % 4 == 0:
                    color = C['green'] if k % 8 else C['vote_b']
                pygame.draw.rect(self.screen, color, (left + x * 5/6 - 40, 420 - (k*80 - s['h'])*.9, 80, 10))
            top = min(560, 420 - (lava['height'] - s['h'])*.9)
            pygame.draw.rect(self.screen, C['red'], (left, top, 198, 600))
            if not s['dead']:
                pygame.draw.circle(self.screen, PLAYER_RGB[p['color']], (left + s['x'] * 5/6, 408), 12)

    def _draw_ice(self, state):
        ice = state['ice']
        if getattr(self, '_ice_zones', None) != ice['zones']:
            self._ice_zones = ice['zones']
            self._rink = pygame.Surface((800, 600))
            for x, y, value in ice['zones']:
                center = pygame.Vector2(x, y)
                poly = [pygame.Vector2(p) for p in [(0,0), (800,0), (800,600), (0,600)]]
                for u, v, _ in ice['zones']:
                    normal = pygame.Vector2(u, v) - center
                    mid = center + normal / 2
                    clipped = []
                    for p, q in zip(poly, poly[1:] + poly[:1]):
                        a, b = (p-mid).dot(normal), (q-mid).dot(normal)
                        if a <= 0:
                            clipped.append(p)
                        if (a <= 0) != (b <= 0):
                            clipped.append(p.lerp(q, a/(a-b)))
                    poly = clipped
                pygame.draw.polygon(self._rink, (185-14*value, 235-10*value, 255), poly)
                pygame.draw.polygon(self._rink, C['white'], poly, 2)
                label = self._fonts.md.render(str(value), True, C['panel'])
                self._rink.blit(label, label.get_rect(center=(x,y)))
        self.screen.blit(self._rink, (0,0))
        for p in state['players']:
            s = ice['skaters'][p['id']]
            if not ice['mode']:
                pos = pygame.Vector2(p['x'], p['y'])
                tip = pos + pygame.Vector2(s['dx'], s['dy']) * (40+s['power'])
                pygame.draw.line(self.screen, PLAYER_RGB[p['color']], pos, tip, 8)
            self._player_r.draw_player(p)

    def _draw_pixel(self, state):
        self._arena_r.draw(state)
        for i, p in enumerate(state['players']):
            x = 400 + 196*i - 98*(len(state['players'])-1)
            a = state['pixel'][p['id']]
            color = PLAYER_RGB[p['color']]
            label = self._fonts.sm.render(p['name'], True, color)
            self.screen.blit(label, label.get_rect(center=(x, 520)))
            for j in range(3):
                pygame.draw.circle(self.screen, color if j < a['stage'] else '#354576', (x+25*(j-1), 245), 8)
            for key, y, size in [('target', 73, 28), ('board', 290, 36)]:
                for k in range(25):
                    cell = pygame.Rect(x+(k%5-2.5)*size, y+k//5*size, size-2, size-2)
                    pygame.draw.rect(self.screen, color if a[key] & (1<<k) else '#243154', cell)
                    if key == 'board' and a['cursor'] == k:
                        pygame.draw.rect(self.screen, C['white'], cell, 3)

    def _draw_run(self, state):
        self._arena_r.draw(state)
        t = state['run']['ticks']
        for row in range(3):
            y = 110 + row * 190
            sign = -1 if row == 1 else 1
            pygame.draw.rect(self.screen, '#344c86', (15, y-77, 770, 154))
            if row < 2:
                pygame.draw.rect(self.screen, '#526395', (350+320*sign, y+77, 100, 36))
            pygame.draw.circle(self.screen, '#ff3257', (400-200*sign, y+int(52*math.sin(t*.058+2*row))), 22)
            pygame.draw.rect(self.screen, '#a4ff33', (380-98*sign, y-38*sign-20, 40, 40))
            pygame.draw.circle(self.screen, '#152643', (400, y), 72)
            angle = t*.044+row
            dx, dy = 70*math.cos(angle), -70*math.sin(angle)
            pygame.draw.line(self.screen, '#ff3257', (400-dx, y-dy), (400+dx, y+dy), 12)
            pygame.draw.rect(self.screen, '#ff3257', (587 if row != 1 else 203, y-70, 10, 140))
        pygame.draw.line(self.screen, C['gold'], (720, 420), (720, 560), 7)
        for p in state['players']:
            if state['run']['runners'][p['id']]['jump']:
                pygame.draw.circle(self.screen, C['white'], (p['x'], p['y']), 30, 3)
            self._player_r.draw_player(p, show_score=False)

    def _draw_tower(self, state):
        self._arena_r.draw(state)
        tower = state['tower']
        colors = [None, '#ff5376', '#49afff', '#30e5b3', '#ae71ff', '#ffd132']
        for p in state['players']:
            b = tower['builders'][p['id']]
            pygame.draw.circle(self.screen, PLAYER_RGB[p['color']], (b['x'], b['y']), 65, 6)
            for i, block in enumerate(b['stack'][-15:]):
                pygame.draw.rect(self.screen, colors[int(block)], (b['x']-18, b['y']+34-i*5, 36, 4))
        for k in tower['bricks']:
            if k['kind']:
                pygame.draw.rect(self.screen, colors[k['kind']], (k['x']-18, k['y']-12, 36, 24))
        for p in state['players']:
            self._player_r.draw_player(p)
            carry = tower['builders'][p['id']]['carry']
            if carry:
                pygame.draw.rect(self.screen, colors[carry], (p['x']-14, p['y']-30, 28, 16))

    def _draw_trails(self, state):
        pygame.draw.rect(self.screen, (9, 15, 40), (0, 0, 800, 600))
        for p in state['players']:
            r = state['trails']['riders'][p['id']]
            x, y = 10 + 20*r['sx'], 10 + 20*r['sy']
            points = [(x, y)]
            for step in r['path']:
                dx, dy = ((20,0),(0,20),(-20,0),(0,-20))[int(step)]
                x, y = x+dx, y+dy
                points.append((x, y))
            points.append((p['x'], p['y']))
            color = PLAYER_RGB[p['color']]
            pygame.draw.lines(self.screen, color, False, points, 7)
            if r['alive']:
                pygame.draw.circle(self.screen, color, points[-1], 10)
                pygame.draw.circle(self.screen, (255,255,255), points[-1], 5)

    def _draw_battle(self, state):
        battle = state['battle']
        self._arena_r.draw(state)
        for x, y, radius in battle['cover']:
            pygame.draw.circle(self.screen, (36, 44, 71), (x, y), radius)
            pygame.draw.circle(self.screen, (255, 65, 108), (x, y), radius, 4)
        for p in state['players']:
            g = battle['guns'][p['id']]
            if g['beam']:
                pygame.draw.line(self.screen, PLAYER_RGB[p['color']], g['ray'][:2], g['ray'][2:], 6)
            if not g['out']:
                if g['dodge'] or g['shield']:
                    pygame.draw.circle(self.screen, (90, 234, 255), (p['x'], p['y']), 30, 3)
                self._player_r.draw_player(p)
                pygame.draw.rect(self.screen, C['green'], (p['x']-20,p['y']+24,g['hp']*10,5))

    def _draw_race(self, state):
        race = state['race']
        knots = list(map(pygame.Vector2, race['track']))
        for i, b in enumerate(knots):
            a, c, d = knots[i-1], knots[(i+1) % len(knots)], knots[(i+2) % len(knots)]
            for j in range(12):
                t = j / 12
                pos = b + .5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*b-a-3*c+d)))
                pygame.draw.circle(self.screen, (48, 57, 84), pos, 51)
        for index in (2, 8, 14):
            pygame.draw.circle(self.screen, (151, 71, 255), knots[index], 15)
        for obj in race.get('objects', []):
            color = [(255, 242, 171), (255, 53, 87), (8, 9, 26)][obj['type']-1]
            pygame.draw.circle(self.screen, color, (obj['x'], obj['y']), 21 if obj['type']==3 else 13)
        for p in state['players']:
            car = race['cars'][p['id']]
            if car.get('shield'):
                pygame.draw.circle(self.screen, (57, 234, 255), (p['x'],p['y']), 29)
            self._player_r.draw_player(p, show_score=False)
            text = self._fonts.xs.render(f"P{car['rank']}  {car['lap']}/3", True, C['white'])
            self.screen.blit(text, text.get_rect(center=(p['x'], p['y']-30)))

    def _draw_rush(self, state):
        rush = state['rush']
        colors = {str(p['id']): PLAYER_RGB[p['color']] for p in state['match']['standings']}
        for i, owner in enumerate(rush['cells']):
            x, y = i % 16 * 50, i // 16 * 50
            pygame.draw.rect(self.screen, colors.get(owner, (38, 53, 90)), (x, y, 48, 48))
            if i == rush['pickup']:
                color = C['gold'] if rush['kind'] > 0 else (255, 84, 215)
                pygame.draw.circle(self.screen, color, (x + 25, y + 25), 18)
        for player in state['players']:
            self._player_r.draw_player(player, tick=self._tick)

    def _draw_sumo(self, state):
        radius = round(state['sumo']['radius'])
        pygame.draw.circle(self.screen, (44, 42, 87), (400, 300), radius)
        pygame.draw.circle(self.screen, (255, 158, 66), (400, 300), radius, 6)
        for player in state['players']:
            f = state['sumo']['fighters'][player['id']]
            if f['out']:
                continue
            self._player_r.draw_player(player, tick=self._tick)
            for i in range(f['lives']):
                pygame.draw.circle(self.screen, (255, 210, 90), (player['x']+11*i-11, player['y']+30), 4)

    def _draw_ended(self, state: dict) -> None:
        ticks = state.get('result_ticks', 0)
        if ticks >= self.round_standings.START_TICK:
            self.round_standings.draw(state.get('match', {}), ticks)
            return
        last_game = state.get('last_game', 0)
        if last_game == 1:
            self.pong_r.draw(state, show_win_overlay=False)
        elif last_game == 2:
            self.bomb_r.draw(state)
            if state.get('bomb', {}).get('blast_progress', 1) < 1:
                return
        elif last_game == 14:
            self._draw_crown(state)
        elif last_game == 20:
            self._draw_alien(state)
        elif last_game == 19:
            self._draw_rescue(state)
        elif last_game == 18:
            self._draw_shop(state)
        elif last_game == 17:
            self._draw_rocket(state)
        elif last_game == 16:
            self._draw_stack(state)
        elif last_game == 15:
            self._draw_lava(state)
        elif last_game == 13:
            self._draw_ice(state)
        elif last_game == 12:
            self._draw_pixel(state)
        elif last_game == 11:
            self._draw_run(state)
        elif last_game == 10:
            self._draw_tower(state)
        elif last_game == 9:
            self._draw_trails(state)
        elif last_game == 8:
            self._draw_battle(state)
        elif last_game == 7:
            self._draw_race(state)
        elif last_game == 6:
            self._draw_rush(state)
        elif last_game == 5:
            self._draw_sumo(state)
        elif last_game == 4:
            self.floor_r.draw(state)
            if ticks < 28:
                return
        else:
            self._arena_r.draw(state)
            for p in state.get('players', []):
                self._player_r.draw_player(p, tick=self._tick)
        self._draw_end_overlay(state, last_game)

    def _draw_paused(self, match: dict) -> None:
        title = self._fonts.lg.render('Waiting for players to return', True, C['white'])
        timer = self._fonts.xl.render(f'{match.get("wait_left", 0)}s', True, C['gold'])
        for y, row in ((ARENA_H // 2 - 31, title), (ARENA_H // 2 + 28, timer)):
            self.screen.blit(row, row.get_rect(center=(ARENA_W // 2, y)))

    def _draw_end_overlay(self, state: dict, last_game: int) -> None:
        f = self._fonts
        round_number = state.get('match', {}).get('round', 0)
        title = f'ROUND {round_number} COMPLETE' if round_number else 'ROUND COMPLETE'
        rows = [f.xl.render(title, True, C['gold'])]

        if last_game == 1 and not state['pong'].get('sides'):
            win = state.get('pong', {}).get('win', -1)
            if win >= 0:
                col = C['pad0'] if win == 0 else C['pad1']
                rows.append(f.lg.render(f'Team {win} wins!', True, col))
        else:
            result = state.get('result', {})
            winners = result.get('winners', [])
            if last_game == 2:
                eliminated = result.get('eliminated')
                if eliminated is not None:
                    rows.append(f.md.render(f'{eliminated} exploded!', True, C['red']))
                heading = 'Survivors' if winners else 'No survivors'
            elif len(winners) == 1:
                heading = f'{winners[0]} wins!'
                winners = []
            else:
                heading = 'Tie' if winners else 'No winners'
            rows.append(f.lg.render(heading, True, C['white']))
            rows.extend(f.md.render(name, True, C['white']) for name in winners)

        padding, spacing = 16, 5
        height = 2 * padding + sum(row.get_height() for row in rows) + spacing * (len(rows) - 1)
        overlay = pygame.Surface((ARENA_W, height), pygame.SRCALPHA)
        pygame.draw.rect(overlay, C['panel'], (22, 0, ARENA_W - 44, height), border_radius=18)
        pygame.draw.rect(overlay, C['gold'], (44, 0, ARENA_W - 88, 4), border_radius=2)
        top = (ARENA_H - height) // 2
        progress = min(1, (pygame.time.get_ticks() - self._phase_start) / 320)
        top += round(60 * (1 - progress) ** 3)
        self.screen.blit(overlay, (0, top))
        y = top + padding
        for row in rows:
            self.screen.blit(row, ((ARENA_W - row.get_width()) // 2, y))
            y += row.get_height() + spacing
