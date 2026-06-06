from __future__ import annotations

from core.card import Card, Rank, Suit
from core.relics import (
    GOLDEN_TEETH_PURCHASE_BONUS,
    IVORY_CLOCK_CLEAN_ROUNDS_REQUIRED,
    IVORY_CLOCK_RESILIENCE_BONUS,
    RED_FEAST_GOLD_PER_HEART,
    RED_FEAST_HEART_PENALTY_BONUS,
    RelicId,
    RunState,
    apply_golden_teeth_purchase_bonus,
    apply_ivory_clock_progress,
    apply_red_feast_capture,
)
from core.resilience import RESILIENCE_LIMIT, get_resilience_limit, is_run_over
from core.scoring import score_card, score_trick
from core.shop import SHOP_RELIC_COST, compute_shop_cost, execute_shop_choice, generate_shop_offer
import random


def test_ivory_clock_raises_resilience_limit_every_three_clean_rounds():
    run = RunState(relics=(RelicId.IVORY_CLOCK,))

    for _ in range(IVORY_CLOCK_CLEAN_ROUNDS_REQUIRED - 1):
        result = apply_ivory_clock_progress(run, 2)
        assert result.resilience_limit_bonus == 0
        assert run.resilience_limit == RESILIENCE_LIMIT

    result = apply_ivory_clock_progress(run, 1)
    assert result.resilience_limit_bonus == IVORY_CLOCK_RESILIENCE_BONUS
    assert run.resilience_limit == RESILIENCE_LIMIT + IVORY_CLOCK_RESILIENCE_BONUS
    assert run.ivory_clock_resilience_bonus_total == IVORY_CLOCK_RESILIENCE_BONUS


def test_ivory_clock_resets_progress_on_dirty_round():
    run = RunState(relics=(RelicId.IVORY_CLOCK,))
    apply_ivory_clock_progress(run, 2)
    apply_ivory_clock_progress(run, 2)
    apply_ivory_clock_progress(run, 5)
    assert run.ivory_clock_clean_progress == 0
    assert run.resilience_limit == RESILIENCE_LIMIT


def test_golden_teeth_increases_shop_cost_and_grants_bonus():
    run = RunState(relics=(RelicId.GOLDEN_TEETH,), gold=30)
    assert compute_shop_cost(run, SHOP_RELIC_COST) == 13

    offer = generate_shop_offer(random.Random(1), (), run)
    purchased = execute_shop_choice(run, offer, 1)
    assert purchased is not None
    assert run.gold == 30 - 13 + GOLDEN_TEETH_PURCHASE_BONUS
    assert run.golden_teeth_purchase_count == 1


def test_red_feast_inflates_heart_penalties_and_grants_capture_gold():
    run = RunState(relics=(RelicId.RED_FEAST,))
    heart = Card(Suit.HEARTS, Rank.SIX)

    assert score_card(heart) == 1
    assert score_card(heart, run) == 1 + RED_FEAST_HEART_PENALTY_BONUS
    assert score_trick([heart, heart], run) == 2 * (1 + RED_FEAST_HEART_PENALTY_BONUS)

    gained = apply_red_feast_capture(run, 3)
    assert gained == 3 * RED_FEAST_GOLD_PER_HEART
    assert run.red_feast_gold_total == gained


def test_dynamic_resilience_limit_extends_run():
    run = RunState()
    run.resilience_limit = RESILIENCE_LIMIT + 5
    assert not is_run_over(RESILIENCE_LIMIT + 4, get_resilience_limit(run))
    assert is_run_over(RESILIENCE_LIMIT + 5, get_resilience_limit(run))
