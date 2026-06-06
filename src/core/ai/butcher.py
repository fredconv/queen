from __future__ import annotations

from core.ai.tracker import HeatActionTracker
from core.card import Card
from core.heat import calculate_heat, highest_heat_player
from core.player import Player
from core.trick import TrickState, current_trick_winner, get_legal_plays


def _dump_penalty_cards(legal: list[Card]) -> Card | None:
    queen = next((card for card in legal if card.is_queen_of_spades), None)
    if queen is not None:
        return queen

    hearts = [card for card in legal if card.is_heart]
    if hearts:
        return max(hearts, key=lambda card: card.value)

    return None


def choose_butcher(
    hand: list[Card],
    state: TrickState,
    players: list[Player] | None = None,
    heat_tracker: HeatActionTracker | None = None,
) -> Card:
    legal = get_legal_plays(hand, state.led_suit)
    led_suit = state.led_suit

    if led_suit is not None and not any(card.suit == led_suit for card in hand):
        dumped = _dump_penalty_cards(legal)
        if dumped is not None:
            heat_target = highest_heat_player(players or [])
            trick_winner = current_trick_winner(state)
            can_target = (
                heat_target is not None
                and calculate_heat(heat_target) > 0
                and trick_winner is not None
                and trick_winner.player.name == heat_target.name
            )

            if can_target:
                if heat_tracker is not None:
                    heat_tracker.butcher_heat_dumps += 1
                return dumped

        return min(legal, key=lambda card: card.value)

    return min(legal, key=lambda card: card.value)
