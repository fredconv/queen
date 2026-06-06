"""Pre-round run modifier offers (1 of 3) — applies to the next round only."""

from __future__ import annotations

import random
from content.localization import tr
from content.modifier_registry import get_modifier_registry
from core.relics import RunState

REDUCED_ROUND_GOLD_MULTIPLIER = 0.5
HEAT_GAIN_ON_TRICK_WIN = 1


def should_offer_run_modifier(round_index: int) -> bool:
    """Offer after shop between rounds: every round after the first (round_index >= 1)."""
    return round_index >= 1


def generate_run_modifier_offer(rng: random.Random) -> tuple[str, ...]:
    """Return 3 distinct run_modifier content ids."""
    registry = get_modifier_registry()
    pool = [str(entry["id"]) for entry in registry.run_modifiers]
    if len(pool) < 3:
        raise ValueError("Need at least 3 run modifiers in content.")
    return tuple(rng.sample(pool, 3))


def apply_run_modifier_choice(run_state: RunState, modifier_id: str) -> bool:
    """Set active modifier for the upcoming round. Returns False if unknown id."""
    if get_modifier_registry().get_run_modifier_by_id(modifier_id) is None:
        return False
    run_state.active_round_modifier_id = modifier_id
    return True


def clear_active_round_modifier(run_state: RunState) -> None:
    run_state.active_round_modifier_id = None


def has_round_modifier_effect(run_state: RunState, effect_id: str) -> bool:
    modifier_id = run_state.active_round_modifier_id
    if modifier_id is None:
        return False
    entry = get_modifier_registry().get_run_modifier_by_id(modifier_id)
    return entry is not None and str(entry["effect_id"]) == effect_id


def run_modifier_display(modifier_id: str) -> tuple[str, str]:
    entry = get_modifier_registry().get_run_modifier_by_id(modifier_id)
    if entry is None:
        return modifier_id, ""
    return tr(str(entry["name_key"])), tr(str(entry["description_key"]))


def apply_double_penalty_points(run_state: RunState, round_penalties: int) -> int:
    if has_round_modifier_effect(run_state, "double_penalty_points"):
        return round_penalties * 2
    return round_penalties


def apply_reduced_round_gold_multiplier(run_state: RunState, amount: int) -> int:
    if not has_round_modifier_effect(run_state, "reduced_round_gold"):
        return amount
    entry = get_modifier_registry().get_run_modifier_by_effect_id("reduced_round_gold")
    multiplier = REDUCED_ROUND_GOLD_MULTIPLIER
    if entry is not None:
        params = entry.get("params")
        if isinstance(params, dict) and "gold_multiplier" in params:
            multiplier = float(params["gold_multiplier"])
    return max(0, int(amount * multiplier))


def apply_heat_gain_on_trick_win(run_state: RunState, run_player) -> int:
    """Add round heat bonus when run player wins a trick. Returns heat added."""
    if not has_round_modifier_effect(run_state, "heat_gain_on_trick_win"):
        return 0
    entry = get_modifier_registry().get_run_modifier_by_effect_id("heat_gain_on_trick_win")
    gain = HEAT_GAIN_ON_TRICK_WIN
    if entry is not None:
        params = entry.get("params")
        if isinstance(params, dict) and "heat_gain" in params:
            gain = int(params["heat_gain"])
    run_player.round_heat_bonus += gain
    return gain
