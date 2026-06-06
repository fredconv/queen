from __future__ import annotations

import random
from itertools import product

from core.card import Card, EXPRESS_RANKS, Suit


PLAYERS_COUNT = 4
CARDS_PER_PLAYER = 9


def build_express_deck() -> list[Card]:
    """Construit le jeu express : 36 cartes, rangs 6 à As."""
    return [Card(suit=suit, rank=rank) for suit, rank in product(Suit, EXPRESS_RANKS)]


def shuffle_deck(deck: list[Card], rng: random.Random | None = None) -> list[Card]:
    shuffled = deck.copy()
    (rng or random.Random()).shuffle(shuffled)
    return shuffled


def deal(deck: list[Card], player_count: int = PLAYERS_COUNT) -> list[list[Card]]:
    """Distribue 9 cartes à chaque joueur."""
    if len(deck) != player_count * CARDS_PER_PLAYER:
        raise ValueError(
            f"Expected {player_count * CARDS_PER_PLAYER} cards, got {len(deck)}"
        )
    hands: list[list[Card]] = []
    for index in range(player_count):
        start = index * CARDS_PER_PLAYER
        end = start + CARDS_PER_PLAYER
        hands.append(deck[start:end])
    return hands
