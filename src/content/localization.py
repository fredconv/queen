"""French localization for shared content keys."""

from __future__ import annotations

import json
from pathlib import Path

from content.paths import DEFAULT_LOCALE_PATH

_STRINGS: dict[str, str] | None = None


def _load_strings(path: Path = DEFAULT_LOCALE_PATH) -> dict[str, str]:
    if not path.is_file():
        raise FileNotFoundError(f"Localization file not found: {path}")
    raw = path.read_text(encoding="utf-8")
    data = json.loads(raw)
    if not isinstance(data, dict):
        raise ValueError(f"Expected JSON object in {path}")
    return {str(key): str(value) for key, value in data.items()}


def _get_strings() -> dict[str, str]:
    global _STRINGS
    if _STRINGS is None:
        _STRINGS = _load_strings()
    return _STRINGS


def tr(key: str) -> str:
    """Resolve a content localization key to French text."""
    if not key:
        return ""
    return _get_strings().get(key, key)


def has_key(key: str) -> bool:
    return key in _get_strings()
