"""In-memory index of gameplay modifiers (augments, future run_modifiers/events)."""

from __future__ import annotations

from typing import Any

from content.loader import load_all_augments, load_all_events, load_all_run_modifiers


class ModifierRegistry:
    """Indexes augments and run_modifiers from canonical JSON under content/base/."""

    def __init__(self) -> None:
        self._augments_by_id: dict[str, dict[str, Any]] = {}
        self._augments_by_effect_id: dict[str, dict[str, Any]] = {}
        self._run_modifiers_by_id: dict[str, dict[str, Any]] = {}
        self._run_modifiers_by_effect_id: dict[str, dict[str, Any]] = {}
        self._events_by_id: dict[str, dict[str, Any]] = {}
        self._events_by_legacy_id: dict[str, dict[str, Any]] = {}
        self._events_by_effect_id: dict[str, dict[str, Any]] = {}
        self._load_augments()
        self._load_run_modifiers()
        self._load_events()

    def _load_augments(self) -> None:
        for augment in load_all_augments():
            augment_id = str(augment["id"])
            if augment_id in self._augments_by_id:
                raise ValueError(f"Duplicate augment id: {augment_id}")
            self._augments_by_id[augment_id] = augment
            effect_id = str(augment["effect_id"])
            if effect_id in self._augments_by_effect_id:
                raise ValueError(f"Duplicate augment effect_id: {effect_id}")
            self._augments_by_effect_id[effect_id] = augment

    def get_augment_by_id(self, augment_id: str) -> dict[str, Any] | None:
        return self._augments_by_id.get(augment_id)

    def get_augment_by_effect_id(self, effect_id: str) -> dict[str, Any] | None:
        return self._augments_by_effect_id.get(effect_id)

    def _load_run_modifiers(self) -> None:
        for modifier in load_all_run_modifiers():
            modifier_id = str(modifier["id"])
            if modifier_id in self._run_modifiers_by_id:
                raise ValueError(f"Duplicate run modifier id: {modifier_id}")
            self._run_modifiers_by_id[modifier_id] = modifier
            effect_id = str(modifier["effect_id"])
            if effect_id in self._run_modifiers_by_effect_id:
                raise ValueError(f"Duplicate run modifier effect_id: {effect_id}")
            self._run_modifiers_by_effect_id[effect_id] = modifier

    def get_run_modifier_by_id(self, modifier_id: str) -> dict[str, Any] | None:
        return self._run_modifiers_by_id.get(modifier_id)

    def get_run_modifier_by_effect_id(self, effect_id: str) -> dict[str, Any] | None:
        return self._run_modifiers_by_effect_id.get(effect_id)

    def _load_events(self) -> None:
        for event in load_all_events():
            event_id = str(event["id"])
            if event_id in self._events_by_id:
                raise ValueError(f"Duplicate event id: {event_id}")
            self._events_by_id[event_id] = event
            effect_id = str(event["effect_id"])
            if effect_id in self._events_by_effect_id:
                raise ValueError(f"Duplicate event effect_id: {effect_id}")
            self._events_by_effect_id[effect_id] = event
            if event_id.startswith("event."):
                legacy_id = event_id.removeprefix("event.")
                if legacy_id in self._events_by_legacy_id:
                    raise ValueError(f"Duplicate event legacy id: {legacy_id}")
                self._events_by_legacy_id[legacy_id] = event

    def get_event_by_id(self, event_id: str) -> dict[str, Any] | None:
        return self._events_by_id.get(event_id)

    def get_event_by_legacy_id(self, legacy_id: str) -> dict[str, Any] | None:
        return self._events_by_legacy_id.get(legacy_id)

    def get_event_by_effect_id(self, effect_id: str) -> dict[str, Any] | None:
        return self._events_by_effect_id.get(effect_id)

    @property
    def events(self) -> tuple[dict[str, Any], ...]:
        return tuple(self._events_by_id.values())

    @property
    def augments(self) -> tuple[dict[str, Any], ...]:
        return tuple(self._augments_by_id.values())

    @property
    def run_modifiers(self) -> tuple[dict[str, Any], ...]:
        return tuple(self._run_modifiers_by_id.values())


_REGISTRY: ModifierRegistry | None = None


def get_modifier_registry() -> ModifierRegistry:
    global _REGISTRY
    if _REGISTRY is None:
        _REGISTRY = ModifierRegistry()
    return _REGISTRY
