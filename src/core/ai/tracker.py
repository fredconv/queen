from __future__ import annotations

from dataclasses import dataclass


@dataclass
class HeatActionTracker:
    """Compte les actions IA influencées par le Heat pendant une manche."""

    butcher_heat_dumps: int = 0
    widow_heat_punish: int = 0
