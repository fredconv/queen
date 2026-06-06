from __future__ import annotations

from core.economy import (
    BASE_ROUND_GOLD,
    RoundGoldAward,
    award_round_gold,
    compute_mastery_bonus,
    compute_placement_bonus,
    compute_placement_rank,
    compute_round_gold,
)
from core.relics import RunState


def test_mastery_bonus_tiers():
    assert compute_mastery_bonus(0) == 3
    assert compute_mastery_bonus(3) == 3
    assert compute_mastery_bonus(4) == 2
    assert compute_mastery_bonus(8) == 2
    assert compute_mastery_bonus(9) == 1
    assert compute_mastery_bonus(15) == 1
    assert compute_mastery_bonus(16) == 0
    assert compute_mastery_bonus(30) == 0


def test_placement_bonus_by_rank():
    penalties = {
        "Winner": 2,
        "Second": 6,
        "Third": 12,
        "Last": 18,
    }
    assert compute_placement_rank(penalties, "Winner") == 1
    assert compute_placement_rank(penalties, "Second") == 2
    assert compute_placement_rank(penalties, "Third") == 3
    assert compute_placement_rank(penalties, "Last") == 4

    assert compute_placement_bonus(penalties, "Winner") == 3
    assert compute_placement_bonus(penalties, "Second") == 2
    assert compute_placement_bonus(penalties, "Third") == 1
    assert compute_placement_bonus(penalties, "Last") == 0


def test_placement_bonus_ties_share_best_rank():
    penalties = {
        "A": 2,
        "B": 2,
        "C": 10,
        "D": 15,
    }
    assert compute_placement_rank(penalties, "A") == 1
    assert compute_placement_rank(penalties, "B") == 1
    assert compute_placement_bonus(penalties, "A") == 3
    assert compute_placement_bonus(penalties, "B") == 3
    assert compute_placement_bonus(penalties, "C") == 1
    assert compute_placement_bonus(penalties, "D") == 0


def test_first_with_low_penalties_beats_last_with_high_penalties():
    penalties = {
        "RunPlayer": 2,
        "Opp1": 6,
        "Opp2": 12,
        "Opp3": 18,
    }
    winner_total, _, _, _ = compute_round_gold(2, penalties, "RunPlayer")
    loser_total, _, _, _ = compute_round_gold(18, penalties, "Opp3")

    assert winner_total == 11
    assert loser_total == 5
    assert winner_total - loser_total >= 6


def test_spec_examples():
    penalties = {
        "Winner": 2,
        "Opp1": 8,
        "Opp2": 12,
        "Opp3": 18,
    }
    assert compute_round_gold(2, penalties, "Winner") == (11, 5, 3, 3)
    assert compute_round_gold(18, penalties, "Opp3") == (5, 5, 0, 0)


def test_award_round_gold_updates_run_state():
    run = RunState(gold=10)
    penalties = {"RunPlayer": 2, "A": 8, "B": 12, "C": 18}

    award = award_round_gold(run, 2, penalties, "RunPlayer")

    assert award == RoundGoldAward(amount=11, base=BASE_ROUND_GOLD, placement_bonus=3, mastery_bonus=3)
    assert run.gold == 21


def test_award_round_gold_always_includes_base():
    run = RunState()
    penalties = {"RunPlayer": 20, "A": 0, "B": 5, "C": 10}

    award = award_round_gold(run, 20, penalties, "RunPlayer")

    assert award.amount == BASE_ROUND_GOLD
    assert run.gold == BASE_ROUND_GOLD
