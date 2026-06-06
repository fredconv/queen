"""Load and validate shared JSON content files."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from content.paths import (
    AUGMENTS_DIR,
    EVENTS_DIR,
    OPPONENTS_DIR,
    RELICS_DIR,
    RUN_MODIFIERS_DIR,
)

OPPONENT_REQUIRED_FIELDS = (
    "id",
    "player_name",
    "ai_profile",
    "name_key",
    "subtitle_key",
    "style_key",
    "description_key",
    "style_description_key",
    "quote_key",
    "victory_quote_key",
    "table_gaze_key",
    "intention_key",
    "intention_probability",
    "behavior",
    "observation_keys",
    "knowledge_entry_keys",
    "knowledge_unlock_thresholds",
    "portrait_path",
)

RELIC_REQUIRED_FIELDS = (
    "id",
    "bridge_name",
    "effect_id",
    "name_key",
    "description_key",
    "flavor_key",
    "sprite_path",
    "rarity",
    "cost_hint",
)

AUGMENT_REQUIRED_FIELDS = (
    "id",
    "effect_id",
    "rarity",
    "slot_cost",
    "cost_hint",
    "tags",
    "name_key",
    "description_key",
    "sprite_key",
)

RUN_MODIFIER_REQUIRED_FIELDS = (
    "id",
    "effect_id",
    "name_key",
    "description_key",
)

EVENT_REQUIRED_FIELDS = (
    "id",
    "effect_id",
    "name_key",
    "description_key",
    "art_key",
)


class ContentLoadError(ValueError):
    """Raised when a content JSON file is missing or invalid."""


def load_json_file(path: Path) -> dict[str, Any]:
    if not path.is_file():
        raise ContentLoadError(f"Content file not found: {path}")
    try:
        raw = path.read_text(encoding="utf-8")
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise ContentLoadError(f"Invalid JSON in {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise ContentLoadError(f"Expected JSON object in {path}")
    return data


def _validate_required_fields(
    data: dict[str, Any],
    required: tuple[str, ...],
    path: Path,
) -> None:
    missing = [field for field in required if field not in data]
    if missing:
        raise ContentLoadError(
            f"Missing required fields in {path}: {', '.join(missing)}"
        )


def load_opponent_file(path: Path) -> dict[str, Any]:
    data = load_json_file(path)
    _validate_required_fields(data, OPPONENT_REQUIRED_FIELDS, path)
    if not isinstance(data["behavior"], dict):
        raise ContentLoadError(f"behavior must be an object in {path}")
    if not isinstance(data["observation_keys"], list):
        raise ContentLoadError(f"observation_keys must be an array in {path}")
    if not isinstance(data["knowledge_entry_keys"], list):
        raise ContentLoadError(f"knowledge_entry_keys must be an array in {path}")
    if not isinstance(data["knowledge_unlock_thresholds"], list):
        raise ContentLoadError(
            f"knowledge_unlock_thresholds must be an array in {path}"
        )
    return data


def load_relic_file(path: Path) -> dict[str, Any]:
    data = load_json_file(path)
    _validate_required_fields(data, RELIC_REQUIRED_FIELDS, path)
    return data


def load_augment_file(path: Path) -> dict[str, Any]:
    data = load_json_file(path)
    _validate_required_fields(data, AUGMENT_REQUIRED_FIELDS, path)
    if not isinstance(data["tags"], list):
        raise ContentLoadError(f"tags must be an array in {path}")
    return data


def load_all_opponents(directory: Path = OPPONENTS_DIR) -> list[dict[str, Any]]:
    if not directory.is_dir():
        raise ContentLoadError(f"Opponents directory not found: {directory}")
    opponents: list[dict[str, Any]] = []
    for path in sorted(directory.glob("*.json")):
        opponents.append(load_opponent_file(path))
    return opponents


def load_all_relics(directory: Path = RELICS_DIR) -> list[dict[str, Any]]:
    if not directory.is_dir():
        raise ContentLoadError(f"Relics directory not found: {directory}")
    relics: list[dict[str, Any]] = []
    for path in sorted(directory.glob("*.json")):
        relics.append(load_relic_file(path))
    return relics


def load_all_augments(directory: Path = AUGMENTS_DIR) -> list[dict[str, Any]]:
    if not directory.is_dir():
        raise ContentLoadError(f"Augments directory not found: {directory}")
    augments: list[dict[str, Any]] = []
    for path in sorted(directory.glob("*.json")):
        augments.append(load_augment_file(path))
    return augments


def load_run_modifier_file(path: Path) -> dict[str, Any]:
    data = load_json_file(path)
    _validate_required_fields(data, RUN_MODIFIER_REQUIRED_FIELDS, path)
    return data


def load_all_run_modifiers(
    directory: Path = RUN_MODIFIERS_DIR,
) -> list[dict[str, Any]]:
    if not directory.is_dir():
        raise ContentLoadError(f"Run modifiers directory not found: {directory}")
    modifiers: list[dict[str, Any]] = []
    for path in sorted(directory.glob("*.json")):
        modifiers.append(load_run_modifier_file(path))
    return modifiers


def load_event_file(path: Path) -> dict[str, Any]:
    data = load_json_file(path)
    _validate_required_fields(data, EVENT_REQUIRED_FIELDS, path)
    return data


def load_all_events(directory: Path = EVENTS_DIR) -> list[dict[str, Any]]:
    if not directory.is_dir():
        raise ContentLoadError(f"Events directory not found: {directory}")
    events: list[dict[str, Any]] = []
    for path in sorted(directory.glob("*.json")):
        events.append(load_event_file(path))
    return events
