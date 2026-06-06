from __future__ import annotations

from core.card import Card
from core.trick import TrickState, card_wins_trick, get_legal_plays


def choose_accountant(hand: list[Card], state: TrickState) -> Card:
    legal = get_legal_plays(hand, state.led_suit)
    safe = [card for card in legal if not card_wins_trick(card, state)]
    if safe:
        return max(safe, key=lambda card: card.value)
    return min(legal, key=lambda card: card.value)
