from __future__ import annotations

from core.card import Card, Suit
from core.trick import TrickState, get_legal_plays


def choose_fool(hand: list[Card], state: TrickState) -> Card:
    legal = get_legal_plays(hand, state.led_suit)
    diamonds = [card for card in legal if card.suit == Suit.DIAMONDS]
    if diamonds:
        return min(diamonds, key=lambda card: card.value)
    return min(legal, key=lambda card: card.value)
