from __future__ import annotations

import random

from core.economy import BASE_ROUND_GOLD, award_round_gold
from core.relics import RelicId, RunState
from core.resilience import (
    RESILIENCE_LIMIT,
    THICK_SKIN_IGNORE,
    apply_resilience,
    compute_resilience_gain,
    is_run_over,
)
from core.shop import SHOP_RELIC_COST, execute_shop_choice, generate_shop_offer


def test_perfect_resilience_gain_equals_penalties():
    run = RunState()
    assert compute_resilience_gain(8, run) == 8


def test_thick_skin_reduces_resilience_gain():
    run = RunState(relics=(RelicId.THICK_SKIN,))
    assert compute_resilience_gain(8, run) == 8 - THICK_SKIN_IGNORE


def test_resilience_limit_ends_run():
    assert is_run_over(RESILIENCE_LIMIT)
    assert not is_run_over(RESILIENCE_LIMIT - 1)


def test_apply_resilience_accumulates():
    run = RunState()
    total = apply_resilience(0, 10, run)
    total = apply_resilience(total, 15, run)
    assert total == 25


def test_round_gold_from_penalties():
    run = RunState()
    penalties = {"RunPlayer": 7, "A": 2, "B": 10, "C": 15}
    award = award_round_gold(run, 7, penalties, "RunPlayer")
    assert award.amount == BASE_ROUND_GOLD + 2 + 2
    assert run.gold == award.amount


def test_shop_purchase_costs_gold():
    run = RunState(gold=20)
    offer = generate_shop_offer(random.Random(1), (), run)
    purchased = execute_shop_choice(run, offer, 1)
    assert purchased is not None
    assert run.gold == 20 - SHOP_RELIC_COST
    assert purchased.item_type == "relic"
    assert RelicId(purchased.item_id) in run.relics


def test_shop_skip_costs_nothing():
    run = RunState(gold=5)
    offer = generate_shop_offer(random.Random(2), ())
    assert execute_shop_choice(run, offer, 0) is None
    assert run.gold == 5


def test_shop_insufficient_gold_does_not_purchase():
    run = RunState(gold=5)
    offer = generate_shop_offer(random.Random(4), ())
    assert execute_shop_choice(run, offer, 1) is None
    assert run.gold == 5


def test_shop_offer_excludes_owned_relics():
    offer = generate_shop_offer(random.Random(3), (RelicId.BLOOD_PACT,), RunState())
    relic_ids = {
        item.item_id for item in offer.options if item.item_type == "relic"
    }
    assert RelicId.BLOOD_PACT.value not in relic_ids


def test_debug_starting_gold_applied_at_run_start():
    from core.run_session import play_run_session
    from simulations.debug_avatar import DebugAvatar
    from simulations.run_sim import make_debug_run_factory, skip_shop_chooser

    avatar = DebugAvatar(random.Random(99))
    result = play_run_session(
        base_seed=10,
        build_round_choosers=make_debug_run_factory(avatar),
        shop_chooser=skip_shop_chooser,
        max_rounds=1,
        debug_starting_gold=15,
    )

    assert result.total_gold >= 15


def test_play_run_session_completes_headless():
    from core.run_session import play_run_session
    from simulations.debug_avatar import DebugAvatar
    from simulations.run_sim import make_debug_run_factory, skip_shop_chooser

    avatar = DebugAvatar(random.Random(99))
    result = play_run_session(
        base_seed=10,
        build_round_choosers=make_debug_run_factory(avatar),
        shop_chooser=skip_shop_chooser,
        max_rounds=30,
    )

    assert result.completed
    assert result.rounds_survived > 0
    assert result.final_resilience > 0
    assert len(result.penalty_samples) == result.rounds_survived


def test_play_run_session_forwards_trick_events():
    from core.run_session import play_run_session
    from simulations.debug_avatar import DebugAvatar
    from simulations.run_sim import make_debug_run_factory, skip_shop_chooser

    collected: list = []

    def sink(event) -> None:
        collected.append(event)

    avatar = DebugAvatar(random.Random(42))
    play_run_session(
        base_seed=42,
        build_round_choosers=make_debug_run_factory(avatar),
        shop_chooser=skip_shop_chooser,
        max_rounds=1,
        event_sink=sink,
    )

    event_types = {type(event).__name__ for event in collected}
    assert "TrickStarted" in event_types
    assert "CardPlayed" in event_types
    assert "TrickResolved" in event_types
