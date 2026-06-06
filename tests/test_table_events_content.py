from __future__ import annotations

from content.loader import load_all_events
from content.localization import has_key, tr
from content.modifier_registry import get_modifier_registry
from core.table_events import TableEventId, table_event_content_id
from interfaces.event_serialization import serialize_game_event
from core.game_state import TableEventTriggered


def test_event_json_files_load_without_error():
    events = load_all_events()
    assert len(events) == 3


def test_no_duplicate_event_ids():
    registry = get_modifier_registry()
    ids = [event["id"] for event in registry.events]
    assert len(ids) == len(set(ids))


def test_event_legacy_id_lookup():
    registry = get_modifier_registry()
    for legacy in ("table_talks", "cold_eyes", "hunger_at_table"):
        entry = registry.get_event_by_legacy_id(legacy)
        assert entry is not None
        assert entry["id"] == table_event_content_id(legacy)


def test_fr_json_contains_event_referenced_keys():
    registry = get_modifier_registry()
    missing: list[str] = []
    for event in registry.events:
        for field in ("name_key", "description_key"):
            key = str(event[field])
            if not has_key(key):
                missing.append(key)
    assert not missing, f"Missing fr.json keys: {missing}"


def test_table_event_triggered_serialization_includes_content_fields():
    payload = serialize_game_event(
        TableEventTriggered(
            event_id=TableEventId.COLD_EYES.value,
            target_player="RunPlayer",
            message="Cold eyes mark you.",
        )
    )
    assert payload["type"] == "TableEventTriggered"
    assert payload["content_id"] == "event.cold_eyes"
    assert payload["event_id"] == "cold_eyes"
    assert payload["title"] == tr("event.cold_eyes.name")
    assert payload["name_key"] == "event.cold_eyes.name"
    assert payload["art_key"] == "event.cold_eyes.art"
