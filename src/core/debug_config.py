from __future__ import annotations

import os

# Or accordé au début d'une run (dev / tests boutique). 0 = comportement normal.
DEFAULT_DEBUG_STARTING_GOLD = 0


def resolve_debug_starting_gold(override: int | None = None) -> int:
    """Or de départ debug : priorité à l'override explicite, puis env QUEEN_DEBUG_STARTING_GOLD."""
    if override is not None and override > 0:
        return override
    env_value = os.environ.get("QUEEN_DEBUG_STARTING_GOLD", "").strip()
    if env_value.isdigit() and int(env_value) > 0:
        return int(env_value)
    return DEFAULT_DEBUG_STARTING_GOLD
