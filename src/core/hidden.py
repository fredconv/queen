from __future__ import annotations

import random

from core.player import Player

HIDDEN_CARD_COUNT = 3


def assign_hidden_cards(
    player: Player,
    rng: random.Random,
    count: int = HIDDEN_CARD_COUNT,
) -> None:
    """Marque aléatoirement des cartes de la main comme face cachée pour la manche.

    Purement visuel : la carte garde sa vraie couleur, son rang et ses propriétés.
    Déterministe pour un même `rng`. Si la main a moins de `count` cartes,
    on en cache min(count, taille de la main).
    """
    player.hidden_cards = set()
    if not player.hand or count <= 0:
        return
    sample_size = min(count, len(player.hand))
    player.hidden_cards = set(rng.sample(player.hand, sample_size))
