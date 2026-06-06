from __future__ import annotations

import math
import random
from dataclasses import dataclass

from content.localization import tr
from content.modifier_registry import get_modifier_registry
from core.augments import add_augment, augment_slots_available, has_augment, has_augment_effect
from core.relics import (
    GOLDEN_TEETH_COST_MULTIPLIER,
    RelicId,
    RunState,
    add_relic,
    apply_golden_teeth_purchase_bonus,
    has_relic,
)

SHOP_RELIC_COST = 10
SHOP_AUGMENT_COST = 10
MAX_SHOP_CHOICES = 3


@dataclass(frozen=True)
class ShopOfferItem:
    """Single purchasable shop entry."""

    item_type: str  # "relic" | "augment"
    item_id: str


@dataclass(frozen=True)
class ShopOffer:
    """Offre boutique : jusqu'à 3 choix (reliques + augment si slot libre)."""

    options: tuple[ShopOfferItem, ...]
    cost: int = SHOP_RELIC_COST


@dataclass(frozen=True)
class ShopPurchase:
    item_type: str
    item_id: str


def compute_shop_cost(run_state: RunState, base_cost: int = SHOP_RELIC_COST) -> int:
    """Calcule le coût effectif (Golden Teeth = +25%, Merchant's Pact = -flat)."""
    cost = base_cost
    if has_relic(run_state, RelicId.GOLDEN_TEETH):
        cost = math.ceil(cost * GOLDEN_TEETH_COST_MULTIPLIER)
    if has_augment_effect(run_state, "shop_gold_discount"):
        from core.augments import SHOP_GOLD_DISCOUNT

        cost = max(1, cost - SHOP_GOLD_DISCOUNT)
    return cost


def _item_base_cost(item: ShopOfferItem) -> int:
    if item.item_type == "augment":
        entry = get_modifier_registry().get_augment_by_id(item.item_id)
        if entry is not None:
            return int(entry.get("cost_hint", SHOP_AUGMENT_COST))
    return SHOP_RELIC_COST


def generate_shop_offer(
    rng: random.Random,
    owned_relics: tuple[RelicId, ...],
    run_state: RunState | None = None,
    cost: int = SHOP_RELIC_COST,
) -> ShopOffer:
    """Génère jusqu'à 2 reliques + 1 augment (si slot libre), max 3 choix."""
    available_relics = [relic for relic in SHOP_RELIC_POOL if relic not in owned_relics]
    rng.shuffle(available_relics)

    options: list[ShopOfferItem] = []
    for relic in available_relics[:2]:
        options.append(ShopOfferItem(item_type="relic", item_id=relic.value))

    if run_state is not None and augment_slots_available(run_state):
        registry = get_modifier_registry()
        available_augments = [
            entry
            for entry in registry.augments
            if not has_augment(run_state, str(entry["id"]))
        ]
        rng.shuffle(available_augments)
        if available_augments and len(options) < MAX_SHOP_CHOICES:
            augment_id = str(available_augments[0]["id"])
            options.append(ShopOfferItem(item_type="augment", item_id=augment_id))

    effective_cost = compute_shop_cost(run_state, cost) if run_state is not None else cost
    return ShopOffer(options=tuple(options), cost=effective_cost)


def execute_shop_choice(
    run_state: RunState,
    offer: ShopOffer,
    choice: int,
) -> ShopPurchase | None:
    """
    Applique un choix boutique headless.
    0 = passer, 1..N = option correspondante.
    """
    if choice == 0 or not offer.options:
        return None

    index = choice - 1
    if index < 0 or index >= len(offer.options):
        return None

    item = offer.options[index]
    base_cost = _item_base_cost(item)
    cost = compute_shop_cost(run_state, base_cost)
    if run_state.gold < cost:
        return None

    if item.item_type == "relic":
        relic = RelicId(item.item_id)
        if has_relic(run_state, relic):
            return None
        run_state.gold -= cost
        add_relic(run_state, relic)
        apply_golden_teeth_purchase_bonus(run_state)
        return ShopPurchase(item_type="relic", item_id=relic.value)

    if item.item_type == "augment":
        if has_augment(run_state, item.item_id):
            return None
        if not add_augment(run_state, item.item_id):
            return None
        run_state.gold -= cost
        apply_golden_teeth_purchase_bonus(run_state)
        return ShopPurchase(item_type="augment", item_id=item.item_id)

    return None


def shop_item_display(item: ShopOfferItem) -> tuple[str, str]:
    """Return (display_name, description) for bridge / terminal."""
    if item.item_type == "relic":
        relic = RelicId(item.item_id)
        from core.relics import RELIC_DESCRIPTIONS, RELIC_NAMES

        return RELIC_NAMES[relic], RELIC_DESCRIPTIONS[relic]

    entry = get_modifier_registry().get_augment_by_id(item.item_id)
    if entry is None:
        return item.item_id, ""
    return tr(str(entry["name_key"])), tr(str(entry["description_key"]))


SHOP_RELIC_POOL: tuple[RelicId, ...] = (
    RelicId.BLOOD_PACT,
    RelicId.THICK_SKIN,
    RelicId.VELVET_LEDGER,
    RelicId.CRIMSON_CONTRACT,
    RelicId.BLACK_CROWN,
    RelicId.IVORY_CLOCK,
    RelicId.GOLDEN_TEETH,
    RelicId.RED_FEAST,
)
