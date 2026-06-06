from __future__ import annotations

from enum import Enum

from core.ai.accountant import choose_accountant
from core.ai.butcher import choose_butcher
from core.ai.fool import choose_fool
from core.ai.tracker import HeatActionTracker
from core.ai.widow import choose_widow
from core.card import Card
from core.player import Player
from core.trick import TrickState


class Personality(str, Enum):
    ACCOUNTANT = "accountant"
    BUTCHER = "butcher"
    WIDOW = "widow"
    FOOL = "fool"


def choose_card(
    player: Player,
    state: TrickState,
    personality: Personality,
    predator_mode: bool = False,
    players: list[Player] | None = None,
    heat_tracker: HeatActionTracker | None = None,
) -> Card:
    """Choisit une carte légale selon la personnalité."""
    choosers = {
        Personality.ACCOUNTANT: lambda: choose_accountant(player.hand, state),
        Personality.WIDOW: lambda: choose_widow(
            player.hand, state, predator_mode, players, heat_tracker
        ),
        Personality.FOOL: lambda: choose_fool(player.hand, state),
        Personality.BUTCHER: lambda: choose_butcher(
            player.hand, state, players, heat_tracker
        ),
    }
    return choosers[personality]()
