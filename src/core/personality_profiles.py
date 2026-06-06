from __future__ import annotations

import copy

from core.ai import Personality
from core.player import Player
from content.localization import tr
from content.registry import get_content_registry

HUMAN_VICTORY_QUOTE = "La Reine règne. Encore."

_FOOL_PROFILE: dict = {
    "style_label": "Insouciant",
    "subtitle": "Le Fou",
    "description": (
        "Imprévisible et léger. Il suit ses lubies, privilégiant les carreaux "
        "sans se soucier du danger."
    ),
    "style_description": (
        "Se défausse de ses carreaux les plus bas, sinon joue la plus petite carte."
    ),
    "quote": "Pourquoi réfléchir quand on peut jouer ?",
    "victory_quote": "J'ai gagné ? Cool. Vous, vous aviez l'air sérieux.",
    "behavior": {"aggression": 3, "patience": 3, "prevision": 1, "ruse": 2},
    "observations": [
        "Privilégie les carreaux",
        "Joue de manière imprévisible",
        "Se soucie peu du danger",
        "Joue souvent petit",
    ],
    "intention": "Se débarrasse de ses carreaux.",
    "intention_probability": 60,
}


def _profile_from_opponent_json(opponent: dict) -> dict:
    observation_keys = opponent.get("observation_keys", [])
    return {
        "style_label": tr(str(opponent["style_key"])),
        "subtitle": tr(str(opponent["subtitle_key"])),
        "description": tr(str(opponent["description_key"])),
        "style_description": tr(str(opponent["style_description_key"])),
        "quote": tr(str(opponent["quote_key"])),
        "victory_quote": tr(str(opponent["victory_quote_key"])),
        "behavior": dict(opponent["behavior"]),
        "observations": [tr(str(key)) for key in observation_keys],
        "intention": tr(str(opponent["intention_key"])),
        "intention_probability": int(opponent["intention_probability"]),
    }


def _build_profiles() -> dict[Personality, dict]:
    registry = get_content_registry()
    profiles: dict[Personality, dict] = {}
    for personality in Personality:
        if personality is Personality.FOOL:
            profiles[personality] = copy.deepcopy(_FOOL_PROFILE)
            continue
        opponent = registry.get_opponent_by_ai_profile(personality.value)
        if opponent is None:
            raise KeyError(f"No JSON opponent for personality {personality!r}")
        profiles[personality] = _profile_from_opponent_json(opponent)
    return profiles


_PROFILES: dict[Personality, dict] = _build_profiles()


def get_personality_profile(personality: Personality) -> dict:
    """Retourne une copie du profil statique pour une personnalité (pur, déterministe)."""
    if personality not in _PROFILES:
        raise KeyError(f"No personality profile for {personality!r}")
    return copy.deepcopy(_PROFILES[personality])


def get_victory_quote_for_player(player: Player) -> str:
    """Citation de victoire (taunt) pour l'écran de fin de manche."""
    if player.is_human or player.personality is None:
        return HUMAN_VICTORY_QUOTE
    profile = get_personality_profile(player.personality)
    return str(profile.get("victory_quote", HUMAN_VICTORY_QUOTE))
