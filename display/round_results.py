import pygame

from display.constants import ARENA_H, ARENA_W, C, PLAYER_RGB
from display.fonts import Fonts
from display.renderers import toy_head


class RoundStandingsRenderer:
    START_TICK = 100

    def __init__(self, screen: pygame.Surface, fonts: Fonts) -> None:
        self.screen = screen
        self.fonts = fonts

    def draw(self, match: dict, ticks: int) -> None:
        standings = match.get('standings', [])
        before = sorted(standings, key=lambda p: (p.get('gained', 0) - p['points'], p['id']))
        age = ticks - self.START_TICK
        slide = min(1.0, max(0.0, (age - 66) / 38))
        slide = slide * slide * (3 - 2 * slide)
        reveal = age >= 28
        offset = round(24 * (1 - min(1.0, age / 20)) ** 3)

        pygame.draw.rect(self.screen, C['arena'], (0, 0, ARENA_W, ARENA_H))
        pygame.draw.rect(self.screen, C['panel'], (36, 36 + offset, 728, 526), border_radius=24)
        self._text(f"ROUND {match.get('round', 0)} / {match.get('total', 0)}",
                   self.fonts.sm, C['gold'], 70, 65 + offset)
        self._text('Match standings', self.fonts.xl, C['white'], 68, 89 + offset)
        self._text('POINTS', self.fonts.sm, C['dim'], 644, 155 + offset)

        previous_rows = {}
        previous_score, rank = None, 0
        for i, player in enumerate(before):
            score = player['points'] - player.get('gained', 0)
            if score != previous_score:
                rank, previous_score = i + 1, score
            previous_rows[player['id']] = (i, rank)

        # Draw rows on the rise above rows they are overtaking.
        finals = list(enumerate(standings))
        finals.sort(key=lambda item: previous_rows[item[1]['id']][0] > item[0])
        for position, player in finals:
            pid = player['id']
            old_y, old_rank = previous_rows[pid]
            row_y = 183 + offset + round(82 * (old_y + (position - old_y) * slide))
            gained = player.get('gained', 0)
            scorer = reveal and gained > 0
            pygame.draw.rect(self.screen, C['row_hi'] if scorer else C['row_lo'],
                             (68, row_y, 664, 66), border_radius=13)
            color = PLAYER_RGB.get(player.get('color'), C['white'])
            pygame.draw.rect(self.screen, color, (68, row_y + 9, 5, 48), border_radius=2)
            rank = player['rank'] if slide >= .5 else old_rank
            self._text(str(rank), self.fonts.md, C['dim'], 90, row_y + 18)
            toy_head(self.screen, 148, row_y + 33, color, pid, 21, player.get('face'))
            self._text(player['name'], self.fonts.md, C['white'], 185, row_y + 18, width=336)
            points = player['points'] if reveal else player['points'] - gained
            self._text(str(points), self.fonts.lg, C['gold'] if scorer else C['white'], 663, row_y + 10)
            if scorer:
                self._text(f'+{gained}', self.fonts.md, C['gold'], 573, row_y + 17)

    def _text(self, value, font, color, x, y, width=None):
        image = font.render(value, True, color)
        if width and image.get_width() > width:
            image = pygame.transform.smoothscale(image, (width, image.get_height()))
        self.screen.blit(image, (x, y))
