from __future__ import annotations

from core.ai.butcher import choose_butcher
from core.ai.tracker import HeatActionTracker
from core.ai.widow import choose_widow
from core.card import Card, Rank, Suit
from core.heat import (
    BLOOD_PACT_HEAT_PER_TRIGGER,
    CHELEM_HEAT_BONUS,
    CLEAN_HEAT_BONUS,
    CLEAN_PENALTY_THRESHOLD,
    GOLD_HEAT_DIVISOR,
    PERFECT_CLEAN_HEAT_BONUS,
    calculate_heat,
    is_highest_heat_player,
)
from core.player import Player
from core.trick import TrickPlay, TrickState, card_wins_trick


def test_perfect_clean_player_gains_six_heat():
    player = Player("Spotless", penalty_points=0)
    assert calculate_heat(player) == PERFECT_CLEAN_HEAT_BONUS


def test_low_penalty_player_gains_three_heat():
    player = Player("Clean", penalty_points=1)
    assert calculate_heat(player) == CLEAN_HEAT_BONUS


def test_moderate_penalty_player_has_no_clean_bonus():
    player = Player("Normal", penalty_points=CLEAN_PENALTY_THRESHOLD + 1)
    assert calculate_heat(player) == 0


def test_clean_players_separate_from_dirty_players():
    spotless = Player("Spotless", penalty_points=0)
    dirty = Player("Dirty", penalty_points=10)
    assert calculate_heat(spotless) - calculate_heat(dirty) >= 6


def test_chelem_alert_player_gains_heat():
    player = Player("Hunter", chelem_alert_shown=True, penalty_points=10)
    assert calculate_heat(player) >= CHELEM_HEAT_BONUS


def test_gold_increases_heat():
    player = Player("Rich", penalty_points=10, gold=25)
    assert calculate_heat(player) == 25 // GOLD_HEAT_DIVISOR


def test_blood_pact_triggers_add_heat():
    player = Player("Greedy", penalty_points=10, blood_pact_triggers=3)
    assert calculate_heat(player) == 3 * BLOOD_PACT_HEAT_PER_TRIGGER


def test_heat_stacks_clean_chelem_gold_and_blood_pact():
    player = Player(
        "Target",
        penalty_points=0,
        chelem_alert_shown=True,
        gold=20,
        blood_pact_triggers=2,
    )
    expected = (
        PERFECT_CLEAN_HEAT_BONUS
        + CHELEM_HEAT_BONUS
        + (20 // GOLD_HEAT_DIVISOR)
        + 2 * BLOOD_PACT_HEAT_PER_TRIGGER
    )
    assert calculate_heat(player) == expected


def test_is_highest_heat_player():
    hot = Player("Hot", penalty_points=0)
    cold = Player("Cold", penalty_points=20)
    assert is_highest_heat_player(hot, [hot, cold])
    assert not is_highest_heat_player(cold, [hot, cold])


def test_butcher_dumps_only_on_highest_heat_trick_winner():
    hot = Player("Hot", penalty_points=0)
    other = Player("Other", penalty_points=10)
    butcher = Player("Butcher")
    butcher.receive_hand([Card(Suit.SPADES, Rank.QUEEN), Card(Suit.CLUBS, Rank.SIX)])

    state = TrickState(
        plays=[TrickPlay(hot, Card(Suit.HEARTS, Rank.SIX))]
    )
    tracker = HeatActionTracker()

    chosen = choose_butcher(butcher.hand, state, [hot, other, butcher], tracker)

    assert chosen == Card(Suit.SPADES, Rank.QUEEN)
    assert tracker.butcher_heat_dumps == 1


def test_butcher_does_not_dump_on_non_heat_winner():
    cold = Player("Cold", penalty_points=10)
    hot = Player("Hot", penalty_points=0)
    butcher = Player("Butcher")
    butcher.receive_hand([Card(Suit.SPADES, Rank.QUEEN), Card(Suit.CLUBS, Rank.SIX)])

    state = TrickState(
        plays=[TrickPlay(cold, Card(Suit.HEARTS, Rank.KING))]
    )
    tracker = HeatActionTracker()

    chosen = choose_butcher(butcher.hand, state, [hot, cold, butcher], tracker)

    assert chosen == Card(Suit.CLUBS, Rank.SIX)
    assert tracker.butcher_heat_dumps == 0


def test_widow_punishes_highest_heat_when_cannot_win_chelem():
    hot = Player("Hot", penalty_points=0)
    widow = Player("Widow")
    widow.receive_hand(
        [
            Card(Suit.HEARTS, Rank.SIX),
            Card(Suit.HEARTS, Rank.SEVEN),
        ]
    )

    state = TrickState(
        plays=[TrickPlay(hot, Card(Suit.HEARTS, Rank.KING))]
    )
    tracker = HeatActionTracker()

    chosen = choose_widow(widow.hand, state, True, [hot, widow], tracker)

    assert chosen == Card(Suit.HEARTS, Rank.SEVEN)
    assert not card_wins_trick(chosen, state)
    assert tracker.widow_heat_punish == 1


def test_widow_hunts_chelem_before_heat_punish():
    hot = Player("Hot", penalty_points=0)
    widow = Player("Widow")
    widow.receive_hand(
        [
            Card(Suit.CLUBS, Rank.NINE),
            Card(Suit.CLUBS, Rank.KING),
        ]
    )

    state = TrickState(
        plays=[TrickPlay(hot, Card(Suit.CLUBS, Rank.SEVEN))]
    )
    tracker = HeatActionTracker()

    chosen = choose_widow(widow.hand, state, True, [hot, widow], tracker)

    assert chosen == Card(Suit.CLUBS, Rank.NINE)
    assert tracker.widow_heat_punish == 0
