from __future__ import annotations

from core.card import Card, Rank, Suit
from core.heat import calculate_heat
from core.personality_profiles import get_personality_profile
from core.player import Player
from core.game_state import (
    BloodPactTriggered,
    CardPlayed,
    ChelemAlertRaised,
    GameEvent,
    AugmentEffectTriggered,
    RelicEffectTriggered,
    ResilienceUpdated,
    RoundEnded,
    RoundGoldAwarded,
    RoundStarted,
    RunSessionEnded,
    RunSessionResult,
    ScoreboardUpdated,
    RunModifierChoiceMade,
    RunModifierPhaseStarted,
    ShopChoiceMade,
    ShopPhaseStarted,
    TableEventTriggered,
    TrickResolved,
    TrickStarted,
)
from content.localization import tr
from content.modifier_registry import get_modifier_registry
from core.table_events import TABLE_EVENT_NAMES, TableEventId, table_event_content_id


def serialize_card(card: Card) -> dict[str, str]:
    return {
        "suit": card.suit.value,
        "rank": card.rank.value,
        "label": str(card),
    }


def serialize_opponent_detail(player: Player) -> dict:
    """Sérialise le détail "carte de personnage" d'un joueur (profil + stats live).

    Le profil statique (style, description, jauges, etc.) n'est ajouté que pour
    les joueurs ayant une personnalité IA. Le joueur humain n'expose que ses
    stats dynamiques avec ``personality_id`` à ``None``.
    """
    detail: dict = {
        "name": player.name,
        "personality_id": player.personality.value if player.personality else None,
        "is_human": player.is_human,
        # Stats dynamiques calculées depuis l'état réel de la manche.
        "score": player.penalty_points,
        "penalties": player.penalty_points,
        "tricks_won": player.tricks_won,
        "cards_remaining": len(player.hand),
        "heat_suffered": calculate_heat(player),
    }
    if player.personality is not None:
        detail.update(get_personality_profile(player.personality))
    return detail


def card_from_index(cards: list[Card], index: int) -> Card:
    if index < 1 or index > len(cards):
        raise ValueError(f"Card index out of range: {index}")
    return cards[index - 1]


def serialize_game_event(event: GameEvent) -> dict:
    """Sérialise un GameEvent core en dictionnaire JSON-safe."""
    if isinstance(event, TrickStarted):
        return {"type": "TrickStarted", "trick_number": event.trick_number}

    if isinstance(event, CardPlayed):
        return {
            "type": "CardPlayed",
            "player_name": event.player_name,
            "card": serialize_card(event.card),
            "is_human": event.is_human,
        }

    if isinstance(event, BloodPactTriggered):
        return {
            "type": "BloodPactTriggered",
            "penalty_points": event.penalty_points,
            "gold_gained": event.gold_gained,
            "total_gold": event.total_gold,
        }

    if isinstance(event, RelicEffectTriggered):
        payload: dict = {
            "type": "RelicEffectTriggered",
            "relic_name": event.relic_name,
            "message": event.message,
            "gold_gained": event.gold_gained,
        }
        if event.total_gold is not None:
            payload["total_gold"] = event.total_gold
        return payload

    if isinstance(event, AugmentEffectTriggered):
        payload = {
            "type": "AugmentEffectTriggered",
            "augment_id": event.augment_id,
            "effect_id": event.effect_id,
            "gold_gained": event.gold_gained,
        }
        if event.total_gold is not None:
            payload["total_gold"] = event.total_gold
        return payload

    if isinstance(event, ChelemAlertRaised):
        return {"type": "ChelemAlertRaised", "message": event.message}

    if isinstance(event, TrickResolved):
        return {
            "type": "TrickResolved",
            "winner_name": event.winner_name,
            "penalty_points": event.penalty_points,
            "plays": [
                {
                    "player_name": play.player.name,
                    "card": serialize_card(play.card),
                }
                for play in event.plays
            ],
        }

    if isinstance(event, ScoreboardUpdated):
        payload: dict = {
            "type": "ScoreboardUpdated",
            "penalties": [
                {"player_name": name, "penalty_points": points}
                for name, points in event.penalties
            ],
        }
        if event.gold is not None:
            payload["gold"] = event.gold
        return payload

    if isinstance(event, RoundEnded):
        return {
            "type": "RoundEnded",
            "penalties": event.penalties,
            "penalty_entries": [
                {"player_name": name, "penalty_points": points}
                for name, points in event.penalties.items()
            ],
            "winner_name": event.winner_name,
            "winner_quote": event.winner_quote,
            "gold": event.gold,
        }

    if isinstance(event, ResilienceUpdated):
        return {
            "type": "ResilienceUpdated",
            "round_penalties": event.round_penalties,
            "resilience_gain": event.resilience_gain,
            "resilience_total": event.resilience_total,
        }

    if isinstance(event, RoundGoldAwarded):
        payload = {
            "type": "RoundGoldAwarded",
            "amount": event.amount,
            "total_gold": event.total_gold,
        }
        if event.base_gold or event.placement_bonus or event.mastery_bonus:
            payload["base_gold"] = event.base_gold
            payload["placement_bonus"] = event.placement_bonus
            payload["mastery_bonus"] = event.mastery_bonus
        return payload

    if isinstance(event, RoundStarted):
        payload = {
            "type": "RoundStarted",
            "round_index": event.round_index,
            "resilience_total": event.resilience_total,
            "resilience_limit": event.resilience_limit,
            "gold": event.gold,
            "relic_names": list(event.relic_names),
            "active_table_events": list(event.active_table_events),
        }
        if event.augment_ids:
            payload["augment_ids"] = list(event.augment_ids)
        return payload

    if isinstance(event, ShopPhaseStarted):
        return {
            "type": "ShopPhaseStarted",
            "round_index": event.round_index,
            "options": [
                {
                    "display_name": option.display_name,
                    "item_type": option.item_type,
                    "item_id": option.item_id,
                    "description": option.description,
                }
                for option in event.options
            ],
            "cost": event.cost,
        }

    if isinstance(event, ShopChoiceMade):
        payload = {
            "type": "ShopChoiceMade",
            "choice": event.choice,
            "relic_name": event.relic_name,
            "gold_remaining": event.gold_remaining,
        }
        if event.augment_id is not None:
            payload["augment_id"] = event.augment_id
        if event.augment_name is not None:
            payload["augment_name"] = event.augment_name
        return payload

    if isinstance(event, RunModifierPhaseStarted):
        return {
            "type": "RunModifierPhaseStarted",
            "round_index": event.round_index,
            "options": [
                {
                    "display_name": option.display_name,
                    "modifier_id": option.modifier_id,
                    "description": option.description,
                }
                for option in event.options
            ],
        }

    if isinstance(event, RunModifierChoiceMade):
        payload = {
            "type": "RunModifierChoiceMade",
            "choice": event.choice,
        }
        if event.modifier_id is not None:
            payload["modifier_id"] = event.modifier_id
        if event.modifier_name is not None:
            payload["modifier_name"] = event.modifier_name
        return payload

    if isinstance(event, TableEventTriggered):
        content_id = table_event_content_id(event.event_id)
        registry = get_modifier_registry()
        entry = registry.get_event_by_legacy_id(event.event_id)
        if entry is None:
            entry = registry.get_event_by_id(content_id)
        name_key = str(entry["name_key"]) if entry is not None else ""
        art_key = str(entry["art_key"]) if entry is not None else ""
        title = tr(name_key) if name_key else TABLE_EVENT_NAMES.get(
            TableEventId(event.event_id),
            event.event_id,
        )
        payload = {
            "type": "TableEventTriggered",
            "event_id": event.event_id,
            "content_id": content_id,
            "target_player": event.target_player,
            "message": event.message,
            "title": title,
        }
        if name_key:
            payload["name_key"] = name_key
        if art_key:
            payload["art_key"] = art_key
        return payload

    if isinstance(event, RunSessionEnded):
        return {
            "type": "RunSessionEnded",
            "rounds_survived": event.rounds_survived,
            "final_resilience": event.final_resilience,
            "total_gold": event.total_gold,
            "relic_count": event.relic_count,
            "end_reason": event.end_reason,
        }

    raise TypeError(f"Unsupported GameEvent type: {type(event)!r}")


def serialize_run_session_result(result: RunSessionResult) -> dict:
    return {
        "type": "RunSessionResult",
        "seed": result.seed,
        "completed": result.completed,
        "rounds_survived": result.rounds_survived,
        "gold": result.gold,
        "relics": [relic.value for relic in result.relics],
        "resilience": result.resilience,
        "resilience_limit": result.resilience_limit,
        "end_reason": result.end_reason,
        "crash_error": result.crash_error,
    }
