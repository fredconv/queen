"""In-memory index of shared JSON content."""

from __future__ import annotations

from typing import Any

from content.loader import load_all_opponents, load_all_relics


class ContentRegistry:
    """Indexes opponents and relics from canonical JSON under content/."""

    def __init__(self) -> None:
        self._opponents_by_id: dict[str, dict[str, Any]] = {}
        self._opponents_by_ai_profile: dict[str, dict[str, Any]] = {}
        self._relics_by_id: dict[str, dict[str, Any]] = {}
        self._relics_by_effect_id: dict[str, dict[str, Any]] = {}
        self._relics_by_bridge_name: dict[str, dict[str, Any]] = {}
        self._load_all()

    def _load_all(self) -> None:
        for opponent in load_all_opponents():
            opponent_id = str(opponent["id"])
            if opponent_id in self._opponents_by_id:
                raise ValueError(f"Duplicate opponent id: {opponent_id}")
            self._opponents_by_id[opponent_id] = opponent
            ai_profile = str(opponent["ai_profile"])
            if ai_profile in self._opponents_by_ai_profile:
                raise ValueError(f"Duplicate opponent ai_profile: {ai_profile}")
            self._opponents_by_ai_profile[ai_profile] = opponent

        for relic in load_all_relics():
            relic_id = str(relic["id"])
            if relic_id in self._relics_by_id:
                raise ValueError(f"Duplicate relic id: {relic_id}")
            self._relics_by_id[relic_id] = relic
            effect_id = str(relic["effect_id"])
            if effect_id in self._relics_by_effect_id:
                raise ValueError(f"Duplicate relic effect_id: {effect_id}")
            self._relics_by_effect_id[effect_id] = relic
            bridge_name = str(relic["bridge_name"])
            if bridge_name in self._relics_by_bridge_name:
                raise ValueError(f"Duplicate relic bridge_name: {bridge_name}")
            self._relics_by_bridge_name[bridge_name] = relic

    def get_opponent_by_id(self, opponent_id: str) -> dict[str, Any] | None:
        return self._opponents_by_id.get(opponent_id)

    def get_opponent_by_ai_profile(self, ai_profile: str) -> dict[str, Any] | None:
        return self._opponents_by_ai_profile.get(ai_profile)

    def get_relic_by_id(self, relic_id: str) -> dict[str, Any] | None:
        return self._relics_by_id.get(relic_id)

    def get_relic_by_effect_id(self, effect_id: str) -> dict[str, Any] | None:
        return self._relics_by_effect_id.get(effect_id)

    def get_relic_by_bridge_name(self, bridge_name: str) -> dict[str, Any] | None:
        return self._relics_by_bridge_name.get(bridge_name)

    @property
    def opponents(self) -> tuple[dict[str, Any], ...]:
        return tuple(self._opponents_by_id.values())

    @property
    def relics(self) -> tuple[dict[str, Any], ...]:
        return tuple(self._relics_by_id.values())


_REGISTRY: ContentRegistry | None = None


def get_content_registry() -> ContentRegistry:
    global _REGISTRY
    if _REGISTRY is None:
        _REGISTRY = ContentRegistry()
    return _REGISTRY
