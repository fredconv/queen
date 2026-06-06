from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import TYPE_CHECKING

from core.player import Player
from core.relics import RunState

if TYPE_CHECKING:
    from core.game_state import RoundResult

TABLE_TALKS_GOLD_THRESHOLD = 70
TABLE_TALKS_HEAT_BONUS = 3
HUNGER_TARGETING_BONUS = 1


class TableEventId(str, Enum):
    TABLE_TALKS = "table_talks"
    COLD_EYES = "cold_eyes"
    HUNGER_AT_TABLE = "hunger_at_table"


TABLE_EVENT_NAMES: dict[TableEventId, str] = {
    TableEventId.TABLE_TALKS: "The Table Talks",
    TableEventId.COLD_EYES: "Cold Eyes",
    TableEventId.HUNGER_AT_TABLE: "Hunger at the Table",
}

TABLE_EVENT_MESSAGES: dict[TableEventId, str] = {
    TableEventId.TABLE_TALKS: "The table whispers about your gold (+3 Heat this round).",
    TableEventId.COLD_EYES: "Cold eyes mark you — the Queen of Spades is suspected in your hand.",
    TableEventId.HUNGER_AT_TABLE: "Hunger at the table — the hunt intensifies (+1 targeting).",
}


def table_event_content_id(event_id: TableEventId | str) -> str:
    """Map legacy bridge id or enum to canonical content id ``event.*``."""
    if isinstance(event_id, TableEventId):
        return f"event.{event_id.value}"
    return f"event.{event_id}"


@dataclass(frozen=True)
class TableEventTrigger:
    event_id: TableEventId
    target_player: str
    message: str


def reset_round_pressure(players: list[Player]) -> None:
    """Réinitialise la pression sociale de manche sur tous les joueurs."""
    for player in players:
        player.round_heat_bonus = 0
        player.queen_marked = False
        player.targeting_pressure = 0


def apply_pending_round_pressure(run_player: Player, run_state: RunState) -> list[TableEventId]:
    """Applique les effets anti-build préparés en fin de boutique."""
    active: list[TableEventId] = []

    if run_state.pending_round_heat_bonus > 0:
        run_player.round_heat_bonus = run_state.pending_round_heat_bonus
        active.append(TableEventId.TABLE_TALKS)

    if run_state.pending_queen_marked:
        run_player.queen_marked = True
        active.append(TableEventId.COLD_EYES)

    run_state.pending_round_heat_bonus = 0
    run_state.pending_queen_marked = False
    return active


def evaluate_between_round_events(
    run_state: RunState,
    last_round: RoundResult,
    run_player_name: str,
) -> list[TableEventTrigger]:
    """
    Évalue les pressions anti-build entre deux manches (après boutique).
    Cible le RunPlayer — seul porteur d'or persistant en run headless.
    """
    triggers: list[TableEventTrigger] = []

    if run_state.gold >= TABLE_TALKS_GOLD_THRESHOLD:
        run_state.pending_round_heat_bonus = TABLE_TALKS_HEAT_BONUS
        run_state.table_talks_triggers += 1
        triggers.append(
            TableEventTrigger(
                event_id=TableEventId.TABLE_TALKS,
                target_player=run_player_name,
                message=TABLE_EVENT_MESSAGES[TableEventId.TABLE_TALKS],
            )
        )

    if _was_cleanest_player(last_round, run_player_name):
        run_state.pending_queen_marked = True
        run_state.cold_eyes_triggers += 1
        triggers.append(
            TableEventTrigger(
                event_id=TableEventId.COLD_EYES,
                target_player=run_player_name,
                message=TABLE_EVENT_MESSAGES[TableEventId.COLD_EYES],
            )
        )

    return triggers


def apply_hunger_at_table(run_player: Player, run_state: RunState) -> TableEventTrigger:
    """Réaction immédiate après une alerte Chelem du RunPlayer."""
    run_player.targeting_pressure += HUNGER_TARGETING_BONUS
    run_state.hunger_triggers += 1
    return TableEventTrigger(
        event_id=TableEventId.HUNGER_AT_TABLE,
        target_player=run_player.name,
        message=TABLE_EVENT_MESSAGES[TableEventId.HUNGER_AT_TABLE],
    )


def _was_cleanest_player(last_round: RoundResult, run_player_name: str) -> bool:
    if not last_round.penalties:
        return False

    run_penalties = last_round.penalties.get(run_player_name)
    if run_penalties is None:
        return False

    min_penalties = min(last_round.penalties.values())
    return run_penalties == min_penalties
