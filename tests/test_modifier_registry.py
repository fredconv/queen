from __future__ import annotations

from content.loader import load_all_augments, load_all_run_modifiers
from content.localization import has_key
from content.modifier_registry import get_modifier_registry


def test_augment_json_files_load_without_error():
    augments = load_all_augments()
    assert len(augments) >= 5


def test_run_modifier_json_files_load_without_error():
    modifiers = load_all_run_modifiers()
    assert len(modifiers) == 3


def test_no_duplicate_augment_ids():
    registry = get_modifier_registry()
    ids = [augment["id"] for augment in registry.augments]
    assert len(ids) == len(set(ids))


def test_no_duplicate_augment_effect_ids():
    registry = get_modifier_registry()
    effect_ids = [augment["effect_id"] for augment in registry.augments]
    assert len(effect_ids) == len(set(effect_ids))


def test_augment_required_fields_present():
    required = {
        "id",
        "effect_id",
        "rarity",
        "slot_cost",
        "cost_hint",
        "tags",
        "name_key",
        "description_key",
        "sprite_key",
    }
    registry = get_modifier_registry()
    for augment in registry.augments:
        missing = required - set(augment.keys())
        assert not missing, f"Missing fields in {augment.get('id')}: {missing}"


def test_fr_json_contains_augment_referenced_keys():
    registry = get_modifier_registry()
    missing: list[str] = []
    for augment in registry.augments:
        for field in ("name_key", "description_key"):
            key = str(augment[field])
            if not has_key(key):
                missing.append(key)
    assert not missing, f"Missing fr.json keys: {missing}"


def test_event_json_files_load_without_error():
    from content.loader import load_all_events

    events = load_all_events()
    assert len(events) == 3


def test_no_duplicate_event_ids():
    registry = get_modifier_registry()
    ids = [event["id"] for event in registry.events]
    assert len(ids) == len(set(ids))
