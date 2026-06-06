"""Canonical content root shared by Python engine and Godot ContentRegistry."""

from __future__ import annotations

from pathlib import Path

# src/content/paths.py -> repo root is two levels up from src/
_REPO_ROOT = Path(__file__).resolve().parents[2]
CONTENT_ROOT = _REPO_ROOT / "content"
CONTENT_BASE = CONTENT_ROOT / "base"
OPPONENTS_DIR = CONTENT_BASE / "opponents"
RELICS_DIR = CONTENT_BASE / "relics"
AUGMENTS_DIR = CONTENT_BASE / "augments"
RUN_MODIFIERS_DIR = CONTENT_BASE / "run_modifiers"
EVENTS_DIR = CONTENT_BASE / "events"
LOCALIZATION_DIR = CONTENT_ROOT / "localization"
DEFAULT_LOCALE_PATH = LOCALIZATION_DIR / "fr.json"
