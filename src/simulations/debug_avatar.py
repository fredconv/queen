from __future__ import annotations

import random
from collections.abc import Callable
from dataclasses import dataclass, field

from core.card import sort_cards
from core.game_state import CardChooser
from core.player import Player
from core.trick import TrickState, get_legal_plays


@dataclass
class DebugAvatarStats:
    """Statistiques cumulées sur plusieurs manches."""

    games_played: int = 0
    out_of_range_attempts: int = 0
    illegal_card_attempts: int = 0
    illegal_card_blocked: int = 0
    suboptimal_plays: int = 0
    strict_validation_failures: int = 0


@dataclass
class DebugAvatar:
    """
    Avatar de debug : joue automatiquement et simule parfois
    des entrées ou des cartes invalides pour tester la robustesse.
    """

    rng: random.Random
    stats: DebugAvatarStats = field(default_factory=DebugAvatarStats)
    strict_validation: bool = False

    def choose_card(self, player: Player, state: TrickState):
        from core.card import Card

        legal = sort_cards(get_legal_plays(player.hand, state.led_suit))
        if not legal:
            raise ValueError(f"{player.name} has no legal plays")

        roll = self.rng.random()

        if roll < 0.12:
            self.stats.out_of_range_attempts += 1

        if roll < 0.18:
            illegal_cards = [card for card in player.hand if card not in legal]
            if illegal_cards:
                self.stats.illegal_card_attempts += 1
                return illegal_cards[0]

        if roll < 0.35:
            self.stats.suboptimal_plays += 1
            penalty_cards = [card for card in legal if card.is_penalty]
            if penalty_cards:
                return max(penalty_cards, key=lambda card: card.value)

        return self.rng.choice(legal)


def make_debug_chooser(avatar: DebugAvatar) -> CardChooser:
    """Retourne un chooser qui bloque les cartes illégales sauf en mode strict."""

    def choose(player: Player, state: TrickState):
        card = avatar.choose_card(player, state)
        legal = get_legal_plays(player.hand, state.led_suit)
        if card in legal:
            return card

        avatar.stats.illegal_card_blocked += 1
        if avatar.strict_validation:
            avatar.stats.strict_validation_failures += 1
            raise ValueError(f"Illegal card blocked in strict mode: {card}")

        return sort_cards(legal)[0]

    return choose
