from __future__ import annotations

from core.events import GameEvent
from core.game_state import CardChooser
from core.player import Player
from core.run import build_ai_choosers
from core.ai.tracker import HeatActionTracker
from interfaces.terminal.input_helpers import prompt_human_card
from interfaces.terminal.render_helpers import render_event


def build_terminal_choosers(
    players: list[Player],
    heat_tracker: HeatActionTracker,
) -> list[CardChooser]:
    """Assemble les choosers terminal : humain + IA."""
    ai_choosers = build_ai_choosers(players, heat_tracker)

    return [
        prompt_human_card if player.is_human else ai_choosers[index]
        for index, player in enumerate(players)
    ]


def terminal_event_sink(event: GameEvent) -> None:
    render_event(event)
