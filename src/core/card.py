from __future__ import annotations

from dataclasses import dataclass
from enum import Enum


class Suit(str, Enum):
    SPADES = "S"
    HEARTS = "H"
    DIAMONDS = "D"
    CLUBS = "C"


class Rank(str, Enum):
    SIX = "6"
    SEVEN = "7"
    EIGHT = "8"
    NINE = "9"
    TEN = "10"
    JACK = "J"
    QUEEN = "Q"
    KING = "K"
    ACE = "A"


RANK_VALUES: dict[Rank, int] = {
    Rank.SIX: 6,
    Rank.SEVEN: 7,
    Rank.EIGHT: 8,
    Rank.NINE: 9,
    Rank.TEN: 10,
    Rank.JACK: 11,
    Rank.QUEEN: 12,
    Rank.KING: 13,
    Rank.ACE: 14,
}

EXPRESS_RANKS: tuple[Rank, ...] = (
    Rank.SIX,
    Rank.SEVEN,
    Rank.EIGHT,
    Rank.NINE,
    Rank.TEN,
    Rank.JACK,
    Rank.QUEEN,
    Rank.KING,
    Rank.ACE,
)

SUIT_ORDER: dict[Suit, int] = {
    Suit.CLUBS: 0,
    Suit.DIAMONDS: 1,
    Suit.HEARTS: 2,
    Suit.SPADES: 3,
}


def sort_cards(cards: list[Card]) -> list[Card]:
    """Trie par couleur puis par rang."""
    return sorted(cards, key=lambda card: (SUIT_ORDER[card.suit], card.value))


@dataclass(frozen=True, order=True)
class Card:
    suit: Suit
    rank: Rank

    @property
    def value(self) -> int:
        return RANK_VALUES[self.rank]

    def __str__(self) -> str:
        return f"{self.rank.value}{self.suit.value}"

    @property
    def is_heart(self) -> bool:
        return self.suit == Suit.HEARTS

    @property
    def is_queen_of_spades(self) -> bool:
        return self.suit == Suit.SPADES and self.rank == Rank.QUEEN

    @property
    def is_penalty(self) -> bool:
        return self.is_heart or self.is_queen_of_spades
