from __future__ import annotations

import random

from content.modifier_registry import get_modifier_registry
from core.augments import (
    BONUS_GOLD_ON_CLEAN_ROUND,
    BONUS_GOLD_ON_FIRST_PLACE,
    FLAT_GOLD_PER_ROUND,
    GOLD_PER_RELIC_OWNED,
    MAX_AUGMENT_SLOTS,
    SHOP_GOLD_DISCOUNT,
    add_augment,
    apply_augment_round_end_effects,
    augment_slots_available,
    has_augment_effect,
)
from core.heat import CLEAN_PENALTY_THRESHOLD
from core.relics import RelicId, RunState
from core.shop import (
    SHOP_RELIC_COST,
    ShopOfferItem,
    compute_shop_cost,
    execute_shop_choice,
    generate_shop_offer,
)


def _augment_id_for_effect(effect_id: str) -> str:
    entry = get_modifier_registry().get_augment_by_effect_id(effect_id)
    assert entry is not None
    return str(entry["id"])


def test_add_augment_respects_slot_limit():
    run = RunState()
    ids = [str(entry["id"]) for entry in get_modifier_registry().augments[: MAX_AUGMENT_SLOTS + 1]]
    for augment_id in ids[:MAX_AUGMENT_SLOTS]:
        assert add_augment(run, augment_id)
    assert not augment_slots_available(run)
    assert not add_augment(run, ids[MAX_AUGMENT_SLOTS])


def test_has_augment_effect_by_effect_id():
    run = RunState()
    augment_id = _augment_id_for_effect("flat_gold_per_round")
    add_augment(run, augment_id)
    assert has_augment_effect(run, "flat_gold_per_round")
    assert not has_augment_effect(run, "shop_gold_discount")


def test_gold_per_relic_owned_at_round_end():
    run = RunState(relics=(RelicId.BLOOD_PACT, RelicId.THICK_SKIN))
    add_augment(run, _augment_id_for_effect("gold_per_relic_owned"))
    penalties = {"RunPlayer": 5, "A": 8, "B": 10, "C": 12}

    results = apply_augment_round_end_effects(run, 5, penalties, "RunPlayer")

    assert len(results) == 1
    assert results[0].gold_gained == 2 * GOLD_PER_RELIC_OWNED
    assert run.gold == 2 * GOLD_PER_RELIC_OWNED


def test_bonus_gold_on_clean_round():
    run = RunState()
    add_augment(run, _augment_id_for_effect("bonus_gold_on_clean_round"))
    penalties = {"RunPlayer": CLEAN_PENALTY_THRESHOLD, "A": 8, "B": 10, "C": 12}

    results = apply_augment_round_end_effects(
        run, CLEAN_PENALTY_THRESHOLD, penalties, "RunPlayer"
    )

    assert results[0].gold_gained == BONUS_GOLD_ON_CLEAN_ROUND
    assert run.gold == BONUS_GOLD_ON_CLEAN_ROUND


def test_bonus_gold_on_first_place():
    run = RunState()
    add_augment(run, _augment_id_for_effect("bonus_gold_on_first_place"))
    penalties = {"RunPlayer": 1, "A": 8, "B": 10, "C": 12}

    results = apply_augment_round_end_effects(run, 1, penalties, "RunPlayer")

    assert results[0].gold_gained == BONUS_GOLD_ON_FIRST_PLACE


def test_flat_gold_per_round():
    run = RunState()
    add_augment(run, _augment_id_for_effect("flat_gold_per_round"))
    penalties = {"RunPlayer": 20, "A": 0, "B": 5, "C": 10}

    results = apply_augment_round_end_effects(run, 20, penalties, "RunPlayer")

    assert results[0].gold_gained == FLAT_GOLD_PER_ROUND


def test_shop_gold_discount_reduces_cost():
    run = RunState()
    add_augment(run, _augment_id_for_effect("shop_gold_discount"))
    assert compute_shop_cost(run, SHOP_RELIC_COST) == SHOP_RELIC_COST - SHOP_GOLD_DISCOUNT


def test_generate_shop_offer_includes_augment_when_slot_available():
    run = RunState()
    offer = generate_shop_offer(random.Random(42), (), run)
    augment_options = [item for item in offer.options if item.item_type == "augment"]
    assert len(augment_options) == 1
    assert len(offer.options) <= 3


def test_execute_shop_choice_purchases_augment():
    run = RunState(gold=20)
    augment_id = _augment_id_for_effect("flat_gold_per_round")
    from core.shop import ShopOffer

    offer = ShopOffer(
        options=(ShopOfferItem(item_type="augment", item_id=augment_id),),
        cost=SHOP_RELIC_COST,
    )
    purchased = execute_shop_choice(run, offer, 1)
    assert purchased is not None
    assert purchased.item_type == "augment"
    assert augment_id in run.augments


def test_shop_offer_skips_augment_when_slots_full():
    run = RunState()
    for entry in get_modifier_registry().augments[:MAX_AUGMENT_SLOTS]:
        add_augment(run, str(entry["id"]))
    offer = generate_shop_offer(random.Random(7), (), run)
    assert all(item.item_type == "relic" for item in offer.options)


def test_manual_augment_purchase():
    run = RunState(gold=20)
    augment_id = _augment_id_for_effect("shop_gold_discount")
    from core.shop import ShopOffer

    offer = ShopOffer(
        options=(ShopOfferItem(item_type="augment", item_id=augment_id),),
        cost=SHOP_RELIC_COST,
    )
    purchased = execute_shop_choice(run, offer, 1)
    assert purchased is not None
    assert purchased.item_id == augment_id
    assert augment_id in run.augments
