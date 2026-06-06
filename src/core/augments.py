"""Run-wide augment effects (distinct from relic inventory).

RunState.augments stores content ids (e.g. ``augment.hoarders_instinct``).
Engine hooks use abstract ``effect_id`` strings from JSON.
"""

from __future__ import annotations

from dataclasses import dataclass

from content.modifier_registry import get_modifier_registry
from core.economy import compute_placement_rank
from core.heat import CLEAN_PENALTY_THRESHOLD
from core.relics import RunState

MAX_AUGMENT_SLOTS = 3

GOLD_PER_RELIC_OWNED = 2
BONUS_GOLD_ON_CLEAN_ROUND = 3
SHOP_GOLD_DISCOUNT = 2
BONUS_GOLD_ON_FIRST_PLACE = 2
FLAT_GOLD_PER_ROUND = 1


@dataclass(frozen=True)
class AugmentEffectResult:
    augment_id: str
    effect_id: str
    gold_gained: int


def augment_slots_used(run_state: RunState) -> int:
    registry = get_modifier_registry()
    total = 0
    for augment_id in run_state.augments:
        entry = registry.get_augment_by_id(augment_id)
        if entry is not None:
            total += int(entry.get("slot_cost", 1))
    return total


def augment_slots_available(run_state: RunState) -> bool:
    return augment_slots_used(run_state) < MAX_AUGMENT_SLOTS


def has_augment(run_state: RunState, augment_id: str) -> bool:
    return augment_id in run_state.augments


def has_augment_effect(run_state: RunState, effect_id: str) -> bool:
    registry = get_modifier_registry()
    for augment_id in run_state.augments:
        entry = registry.get_augment_by_id(augment_id)
        if entry is not None and str(entry["effect_id"]) == effect_id:
            return True
    return False


def add_augment(run_state: RunState, augment_id: str) -> bool:
    """Add an augment if slots allow. Returns True when added."""
    if has_augment(run_state, augment_id):
        return False

    registry = get_modifier_registry()
    entry = registry.get_augment_by_id(augment_id)
    if entry is None:
        return False

    slot_cost = int(entry.get("slot_cost", 1))
    if augment_slots_used(run_state) + slot_cost > MAX_AUGMENT_SLOTS:
        return False

    run_state.augments = run_state.augments + (augment_id,)
    return True


def apply_augment_round_end_effects(
    run_state: RunState,
    round_penalties: int,
    all_penalties: dict[str, int],
    player_name: str,
) -> list[AugmentEffectResult]:
    """Apply augment gold hooks at round end. Mutates run_state.gold."""
    results: list[AugmentEffectResult] = []

    if has_augment_effect(run_state, "gold_per_relic_owned"):
        bonus = len(run_state.relics) * GOLD_PER_RELIC_OWNED
        if bonus > 0:
            run_state.gold += bonus
            results.append(
                _effect_result("gold_per_relic_owned", bonus)
            )

    if (
        has_augment_effect(run_state, "bonus_gold_on_clean_round")
        and round_penalties <= CLEAN_PENALTY_THRESHOLD
    ):
        run_state.gold += BONUS_GOLD_ON_CLEAN_ROUND
        results.append(
            _effect_result("bonus_gold_on_clean_round", BONUS_GOLD_ON_CLEAN_ROUND)
        )

    if (
        has_augment_effect(run_state, "bonus_gold_on_first_place")
        and compute_placement_rank(all_penalties, player_name) == 1
    ):
        run_state.gold += BONUS_GOLD_ON_FIRST_PLACE
        results.append(
            _effect_result("bonus_gold_on_first_place", BONUS_GOLD_ON_FIRST_PLACE)
        )

    if has_augment_effect(run_state, "flat_gold_per_round"):
        run_state.gold += FLAT_GOLD_PER_ROUND
        results.append(_effect_result("flat_gold_per_round", FLAT_GOLD_PER_ROUND))

    return results


def _effect_result(effect_id: str, gold_gained: int) -> AugmentEffectResult:
    registry = get_modifier_registry()
    entry = registry.get_augment_by_effect_id(effect_id)
    augment_id = str(entry["id"]) if entry is not None else effect_id
    return AugmentEffectResult(
        augment_id=augment_id,
        effect_id=effect_id,
        gold_gained=gold_gained,
    )
