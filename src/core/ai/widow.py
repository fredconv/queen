from __future__ import annotations

from core.ai.tracker import HeatActionTracker
from core.card import Card
from core.heat import calculate_heat, highest_heat_player
from core.player import Player
from core.trick import TrickState, card_wins_trick, current_trick_winner, get_legal_plays


def choose_widow(
    hand: list[Card],
    state: TrickState,
    predator_mode: bool,
    players: list[Player] | None = None,
    heat_tracker: HeatActionTracker | None = None,
) -> Card:
    legal = get_legal_plays(hand, state.led_suit)
    if not predator_mode:
        return min(legal, key=lambda card: card.value)

    winners = [card for card in legal if card_wins_trick(card, state)]
    if winners:
        return min(winners, key=lambda card: card.value)

    heat_target = highest_heat_player(players or [])
    trick_winner = current_trick_winner(state)
    if (
        heat_target is not None
        and calculate_heat(heat_target) > 0
        and trick_winner is not None
        and trick_winner.player.name == heat_target.name
    ):
        safe = [card for card in legal if not card_wins_trick(card, state)]
        if safe:
            if heat_tracker is not None:
                heat_tracker.widow_heat_punish += 1
            return max(safe, key=lambda card: card.value)

    return min(legal, key=lambda card: card.value)
