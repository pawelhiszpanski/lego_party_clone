import pygame

from display.constants import ARENA_H, ARENA_W, C, PLAYER_RGB
from display.fonts import Fonts
from display.renderers import toy_head


class PodiumRenderer:
    # Rank, horizontal center, height, reveal delay in server ticks, and accent.
    _STEPS = (
        (3, 644, 86, 0, (231, 154, 104)),
        (2, 156, 128, 27, (178, 200, 237)),
        (1, 400, 180, 54, C['gold']),
    )

    def __init__(self, screen: pygame.Surface, fonts: Fonts) -> None:
        self.screen = screen
        self.fonts = fonts
        self.backdrop = pygame.Surface((ARENA_W, ARENA_H)).convert()
        for y in range(ARENA_H):
            ratio = y / ARENA_H
            color = (int(39 - 20 * ratio), int(80 - 40 * ratio), int(81 - 38 * ratio))
            pygame.draw.line(self.backdrop, color, (0, y), (ARENA_W, y))
        for i in range(78):
            x, y = (i * 197 + 29) % ARENA_W, (i * 127 + 23) % ARENA_H
            pygame.draw.circle(self.backdrop, C['grid'], (x, y), 1 + (i % 5 == 0))

    def _center(self, label: str, font: pygame.font.Font, color: tuple[int, int, int],
                x: int, y: int, width: int = 0) -> None:
        text = font.render(label, True, color)
        if width and text.get_width() > width:
            ratio = width / text.get_width()
            text = pygame.transform.smoothscale(text, (width, max(1, round(text.get_height() * ratio))))
        self.screen.blit(text, text.get_rect(center=(x, y)))

    def draw(self, match: dict) -> None:
        self.screen.blit(self.backdrop, (0, 0))
        completed = match.get('completed', 0)
        self._center('FINAL STANDINGS', self.fonts.xl, C['gold'], ARENA_W // 2, 65)
        self._center(f'{completed} of {match.get("total", 0)} rounds played', self.fonts.sm,
                     C['white'], ARENA_W // 2, 113)
        if not completed:
            self._center('The match ended before a round was completed', self.fonts.md,
                         C['white'], ARENA_W // 2, ARENA_H // 2)
        else:
            self._draw_steps(match.get('standings', []), match.get('podium_ticks', 0))
        if match.get('lobby_ready'):
            self._center('Host can start a rematch or reopen the lobby', self.fonts.sm,
                         C['white'], ARENA_W // 2, 556)

    def _draw_steps(self, standings: list[dict], ticks: int) -> None:
        base, width = 462, 214
        pygame.draw.line(self.screen, C['dim'], (42, base), (ARENA_W - 42, base), 2)
        if ticks >= 54:
            colors = (C['gold'], C['p_green'], C['p_red'], C['p_blue'])
            elapsed = ticks - 54
            for i in range(52):
                y = elapsed * (2 + i % 3) - i * 4
                if 0 < y < base:
                    x = (i * 197 + elapsed * (1 if i % 2 else -1)) % ARENA_W
                    pygame.draw.rect(self.screen, colors[i % 4], (x, y, 4, 8))
        for rank, x, height, delay, accent in self._STEPS:
            group = [player for player in standings if player['rank'] == rank]
            if not group or ticks <= delay:
                continue
            fraction = min((ticks - delay) / 26.0, 1.0)
            progress = 1 - (1 - fraction) ** 3
            top = base - round(height * progress)
            face = tuple(channel // 4 for channel in accent)
            pygame.draw.rect(self.screen, face, (x - width // 2, top, width, base - top), border_radius=8)
            pygame.draw.rect(self.screen, accent, (x - width // 2, top, width, base - top), 2, border_radius=8)
            if fraction > 0.3:
                self._center(str(rank), self.fonts.xl, accent, x, top + (base - top) // 2 - 3)
                self._center(f'{group[0]["points"]} pt', self.fonts.sm, C['white'], x, base - 16)
            for i, player in enumerate(group):
                dx = round((1 - progress) * (48 if rank == 3 else -48))
                y = top - 19 - (len(group) - i - 1) * 29
                color = PLAYER_RGB.get(player['color'], C['white'])
                toy_head(self.screen, x + dx - 98, y, color, player.get('id'), 9, player.get('face'))
                self._center(player['name'], self.fonts.md, C['white'], x + dx, y, width=180)

        remaining = [player for player in standings if player['rank'] > 3]
        if remaining and ticks >= 80:
            label = '   '.join(f'{p["rank"]}. {p["name"]}  {p["points"]} pt' for p in remaining)
            self._center(label, self.fonts.sm, C['white'], ARENA_W // 2, 505, width=680)
