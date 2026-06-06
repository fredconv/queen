from __future__ import annotations

from dataclasses import dataclass, field
from typing import TYPE_CHECKING

from core.card import Card, sort_cards

if TYPE_CHECKING:
    from core.ai import Personality


@dataclass
class Player:
    name: str
    hand: list[Card] = field(default_factory=list)
    penalty_points: int = 0
    tricks_won: int = 0
    hearts_captured: int = 0
    chelem_alert_shown: bool = False
    predator_mode: bool = False
    gold: int = 0
    blood_pact_triggers: int = 0
    permanent_heat: int = 0
    round_heat_bonus: int = 0
    queen_marked: bool = False
    targeting_pressure: int = 0
    personality: Personality | None = None
    is_human: bool = False
    hidden_cards: set[Card] = field(default_factory=set)

    def receive_hand(self, cards: list[Card]) -> None:
        self.hand = cards.copy()
        self.hidden_cards = set()

    def is_hidden(self, card: Card) -> bool:
        return card in self.hidden_cards

    def play_card(self, card: Card) -> Card:
        self.hand.remove(card)
        return card

    def add_penalty_points(self, points: int) -> None:
        self.penalty_points += points

    def sorted_hand(self) -> list[Card]:
        return sort_cards(self.hand)

    def __str__(self) -> str:
        hand_text = ", ".join(str(card) for card in self.sorted_hand())
        return f"{self.name}: [{hand_text}]"
