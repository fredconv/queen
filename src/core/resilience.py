from __future__ import annotations

import math

from core.relics import RelicId, RunState, has_relic

RESILIENCE_LIMIT = 50
THICK_SKIN_IGNORE = 3


def compute_resilience_gain(round_penalties: int, run_state: RunState) -> int:
    """Calcule les points de Resilience gagnés après une manche."""
    if round_penalties <= 0:
        return 0

    effective = round_penalties
    if has_relic(run_state, RelicId.THICK_SKIN):
        effective = max(0, effective - THICK_SKIN_IGNORE)

    return effective


def apply_resilience(current: int, round_penalties: int, run_state: RunState) -> int:
    """Applique les pénalités de manche à la Resilience cumulée."""
    return current + compute_resilience_gain(round_penalties, run_state)


def get_resilience_limit(run_state: RunState) -> int:
    """Retourne la Resilience max effective (Ivory Clock peut l'augmenter)."""
    return run_state.resilience_limit


def is_run_over(resilience: int, limit: int = RESILIENCE_LIMIT) -> bool:
    return resilience >= limit
