from __future__ import annotations

from core.ai import Personality
from core.card import Card
from core.player import Player

CHELEM_HEART_THRESHOLD = 5
CHELEM_ALERT_TEMPLATE = "CHELEM ALERT: {name} is hunting the table."


def hearts_in_trick(cards: list[Card]) -> int:
    """Compte les Cœurs capturés dans un pli."""
    return sum(1 for card in cards if card.is_heart)


def reset_chelem_tracking(players: list[Player]) -> None:
    """Réinitialise le suivi Chelem pour une nouvelle manche."""
    for player in players:
        player.hearts_captured = 0
        player.chelem_alert_shown = False
        player.predator_mode = False
        player.blood_pact_triggers = 0


def maybe_trigger_chelem_alert(winner: Player) -> str | None:
    """
    Déclenche l'alerte Chelem une seule fois par joueur et par manche.
    Active le mode prédateur pour la Veuve uniquement.
    """
    if winner.hearts_captured < CHELEM_HEART_THRESHOLD:
        return None
    if winner.chelem_alert_shown:
        return None

    winner.chelem_alert_shown = True
    if winner.personality == Personality.WIDOW:
        winner.predator_mode = True

    return CHELEM_ALERT_TEMPLATE.format(name=winner.name)


def record_trick_capture(winner: Player, trick_cards: list[Card]) -> str | None:
    """Enregistre les Cœurs capturés et retourne le message d'alerte si déclenché."""
    winner.hearts_captured += hearts_in_trick(trick_cards)
    return maybe_trigger_chelem_alert(winner)
