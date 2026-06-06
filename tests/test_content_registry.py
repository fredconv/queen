from __future__ import annotations

from core.ai import Personality
from content.loader import load_all_opponents, load_all_relics
from content.localization import has_key, tr
from content.registry import get_content_registry


def test_opponent_json_files_load_without_error():
    opponents = load_all_opponents()
    assert len(opponents) >= 3


def test_relic_json_files_load_without_error():
    relics = load_all_relics()
    assert len(relics) >= 2


def test_no_duplicate_opponent_ids():
    registry = get_content_registry()
    ids = [opponent["id"] for opponent in registry.opponents]
    assert len(ids) == len(set(ids))


def test_no_duplicate_relic_ids():
    registry = get_content_registry()
    ids = [relic["id"] for relic in registry.relics]
    assert len(ids) == len(set(ids))


def test_pilot_opponent_ai_profiles_match_personality_enum():
    registry = get_content_registry()
    for personality in (Personality.ACCOUNTANT, Personality.BUTCHER, Personality.WIDOW):
        opponent = registry.get_opponent_by_ai_profile(personality.value)
        assert opponent is not None
        assert opponent["ai_profile"] == personality.value


def test_widow_profile_values_from_json():
    from core.personality_profiles import get_personality_profile

    profile = get_personality_profile(Personality.WIDOW)
    assert profile["style_label"] == "Prédatrice"
    assert profile["subtitle"] == "La Veuve"
    assert profile["intention_probability"] == 67
    assert profile["behavior"]["patience"] == 8
    assert profile["behavior"]["ruse"] == 8


def test_fr_json_contains_opponent_referenced_keys():
    registry = get_content_registry()
    missing: list[str] = []
    for opponent in registry.opponents:
        for field in (
            "name_key",
            "subtitle_key",
            "style_key",
            "description_key",
            "style_description_key",
            "quote_key",
            "victory_quote_key",
            "table_gaze_key",
            "intention_key",
        ):
            key = str(opponent[field])
            if not has_key(key):
                missing.append(key)
        for key in opponent.get("observation_keys", []):
            if not has_key(str(key)):
                missing.append(str(key))
        for key in opponent.get("knowledge_entry_keys", []):
            if not has_key(str(key)):
                missing.append(str(key))
    for relic in registry.relics:
        for field in ("name_key", "description_key", "flavor_key"):
            key = str(relic[field])
            if not has_key(key):
                missing.append(key)
    assert not missing, f"Missing fr.json keys: {missing}"


def test_fr_json_resolves_widow_style_label():
    assert tr("opponent.widow.style") == "Prédatrice"
