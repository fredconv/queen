from __future__ import annotations

from dataclasses import dataclass

from core.card import Card, Suit
from core.player import Player


@dataclass(frozen=True)
class TrickPlay:
    player: Player
    card: Card


@dataclass
class TrickState:
    plays: list[TrickPlay]

    @property
    def led_suit(self) -> Suit | None:
        if not self.plays:
            return None
        return self.plays[0].card.suit

    @property
    def is_empty(self) -> bool:
        return not self.plays


def get_legal_plays(hand: list[Card], led_suit: Suit | None) -> list[Card]:
    """Doit suivre la couleur demandée si possible."""
    if led_suit is None:
        return hand.copy()
    matching = [card for card in hand if card.suit == led_suit]
    return matching if matching else hand.copy()


def current_trick_winner(state: TrickState) -> TrickPlay | None:
    """Retourne la carte gagnante actuelle du pli (couleur demandée la plus haute)."""
    if state.is_empty:
        return None

    led_suit = state.led_suit
    assert led_suit is not None

    winner = state.plays[0]
    for play in state.plays[1:]:
        if play.card.suit != led_suit:
            continue
        if winner.card.suit != led_suit or play.card.value > winner.card.value:
            winner = play
    return winner


def card_wins_trick(card: Card, state: TrickState) -> bool:
    """Indique si la carte gagnerait le pli dans l'état actuel."""
    if state.is_empty:
        return True

    led_suit = state.led_suit
    assert led_suit is not None

    if card.suit != led_suit:
        return False

    winner = current_trick_winner(state)
    assert winner is not None

    if winner.card.suit != led_suit:
        return True
    return card.value > winner.card.value


def resolve_trick(plays: list[TrickPlay]) -> Player:
    """Le plus haut atout de la couleur demandée remporte le pli."""
    if not plays:
        raise ValueError("Cannot resolve an empty trick")

    state = TrickState(plays=plays.copy())
    winner = current_trick_winner(state)
    assert winner is not None
    return winner.player
