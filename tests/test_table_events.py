from __future__ import annotations

from core.game_state import RoundResult
from core.heat import calculate_heat
from core.player import Player
from core.relics import RunState
from core.table_events import (
    TABLE_TALKS_GOLD_THRESHOLD,
    TABLE_TALKS_HEAT_BONUS,
    TableEventId,
    apply_hunger_at_table,
    apply_pending_round_pressure,
    evaluate_between_round_events,
)


def test_table_talks_triggers_when_gold_threshold_reached():
    run_state = RunState(gold=TABLE_TALKS_GOLD_THRESHOLD)
    last_round = RoundResult(penalties={"RunPlayer": 10, "A": 5})

    triggers = evaluate_between_round_events(run_state, last_round, "RunPlayer")

    assert any(trigger.event_id == TableEventId.TABLE_TALKS for trigger in triggers)
    assert run_state.pending_round_heat_bonus == TABLE_TALKS_HEAT_BONUS


def test_cold_eyes_triggers_for_cleanest_player():
    run_state = RunState(gold=10)
    last_round = RoundResult(
        penalties={"RunPlayer": 3, "Accountant": 8, "Butcher": 12, "Widow": 9}
    )

    triggers = evaluate_between_round_events(run_state, last_round, "RunPlayer")

    assert any(trigger.event_id == TableEventId.COLD_EYES for trigger in triggers)
    assert run_state.pending_queen_marked is True


def test_pending_pressure_applies_to_next_round():
    run_state = RunState()
    run_state.pending_round_heat_bonus = TABLE_TALKS_HEAT_BONUS
    run_state.pending_queen_marked = True
    run_player = Player("RunPlayer", is_human=True)

    active = apply_pending_round_pressure(run_player, run_state)

    assert TableEventId.TABLE_TALKS in active
    assert TableEventId.COLD_EYES in active
    assert run_player.round_heat_bonus == TABLE_TALKS_HEAT_BONUS
    assert run_player.queen_marked is True
    assert run_state.pending_round_heat_bonus == 0


def test_hunger_at_table_increases_targeting_pressure():
    run_state = RunState()
    run_player = Player("RunPlayer", is_human=True)

    trigger = apply_hunger_at_table(run_player, run_state)

    assert trigger.event_id == TableEventId.HUNGER_AT_TABLE
    assert run_player.targeting_pressure == 1
    assert run_state.hunger_triggers == 1
    assert calculate_heat(run_player) > 0


def test_table_talks_does_not_trigger_below_gold_threshold():
    run_state = RunState(gold=TABLE_TALKS_GOLD_THRESHOLD - 1)
    last_round = RoundResult(penalties={"RunPlayer": 0, "A": 5})

    triggers = evaluate_between_round_events(run_state, last_round, "RunPlayer")

    assert not any(trigger.event_id == TableEventId.TABLE_TALKS for trigger in triggers)
