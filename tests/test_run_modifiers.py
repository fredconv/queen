from __future__ import annotations

import random

from content.modifier_registry import get_modifier_registry
from core.economy import award_round_gold, compute_round_gold
from core.heat import calculate_heat
from core.player import Player
from core.relics import RunState
from core.resilience import compute_resilience_gain
from core.run_modifiers import (
    apply_double_penalty_points,
    apply_heat_gain_on_trick_win,
    apply_reduced_round_gold_multiplier,
    apply_run_modifier_choice,
    generate_run_modifier_offer,
    has_round_modifier_effect,
)
from core.run_session import play_run_session
from simulations.debug_avatar import DebugAvatar
from simulations.run_sim import make_debug_run_factory, skip_run_modifier_chooser, skip_shop_chooser


def test_registry_loads_three_run_modifiers():
    registry = get_modifier_registry()
    assert len(registry.run_modifiers) == 3


def test_choice_applies_active_round_modifier_id():
    run = RunState()
    modifier_id = str(get_modifier_registry().run_modifiers[0]["id"])
    assert apply_run_modifier_choice(run, modifier_id)
    assert run.active_round_modifier_id == modifier_id


def test_double_penalty_points_doubles_penalties():
    run = RunState()
    apply_run_modifier_choice(run, "run_modifier.penalty_doubled")
    assert apply_double_penalty_points(run, 5) == 10
    assert compute_resilience_gain(apply_double_penalty_points(run, 5), run) == 10


def test_reduced_round_gold_halves_award():
    run = RunState()
    apply_run_modifier_choice(run, "run_modifier.reduced_rewards")
    total, _, _, _ = compute_round_gold(5, {"RunPlayer": 5, "A": 8, "B": 10, "C": 12}, "RunPlayer")
    assert apply_reduced_round_gold_multiplier(run, total) == total // 2

    run2 = RunState()
    apply_run_modifier_choice(run2, "run_modifier.reduced_rewards")
    award = award_round_gold(run2, 5, {"RunPlayer": 5, "A": 8, "B": 10, "C": 12}, "RunPlayer")
    from core.run_session import _apply_round_modifier_gold

    adjusted = _apply_round_modifier_gold(run2, award)
    assert adjusted.amount == award.amount // 2
    assert run2.gold == adjusted.amount


def test_heat_gain_on_trick_win_adds_heat():
    run = RunState()
    apply_run_modifier_choice(run, "run_modifier.heat_on_trick_win")
    player = Player("RunPlayer", is_human=True)
    assert apply_heat_gain_on_trick_win(run, player) == 1
    assert player.round_heat_bonus == 1
    assert calculate_heat(player) >= 1


def test_headless_skip_run_modifier_chooser_in_run_session():
    result = play_run_session(
        base_seed=99,
        build_round_choosers=make_debug_run_factory(DebugAvatar(random.Random(99))),
        shop_chooser=skip_shop_chooser,
        run_modifier_chooser=skip_run_modifier_chooser,
        max_rounds=3,
    )
    assert result.completed
    assert result.rounds_survived >= 1


def test_generate_run_modifier_offer_returns_three_distinct():
    offer = generate_run_modifier_offer(random.Random(42))
    assert len(offer) == 3
    assert len(set(offer)) == 3


def test_has_round_modifier_effect_by_effect_id():
    run = RunState()
    apply_run_modifier_choice(run, "run_modifier.penalty_doubled")
    assert has_round_modifier_effect(run, "double_penalty_points")
    assert not has_round_modifier_effect(run, "reduced_round_gold")
