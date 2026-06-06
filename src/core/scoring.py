from __future__ import annotations

from core.card import Card
from core.relics import RED_FEAST_HEART_PENALTY_BONUS, RelicId, RunState, has_relic


def score_card(card: Card, run_state: RunState | None = None) -> int:
    """Retourne les points de pénalité d'une carte."""
    if card.is_queen_of_spades:
        return 13
    if card.is_heart:
        penalty = 1
        if run_state is not None and has_relic(run_state, RelicId.RED_FEAST):
            penalty += RED_FEAST_HEART_PENALTY_BONUS
        return penalty
    return 0


def score_trick(cards: list[Card], run_state: RunState | None = None) -> int:
    """Somme les pénalités des cartes du pli."""
    return sum(score_card(card, run_state) for card in cards)
