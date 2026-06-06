import pytest

from core.card import Card, Rank, Suit
from core.player import Player
from core.relics import RelicId, RunState
from core.shop import ShopOffer, ShopOfferItem
from core.trick import TrickPlay, TrickState
from simulations.archetype_simulation import run_archetype_comparison
from simulations.run_archetypes import (
    RunArchetype,
    choose_greed,
    choose_passive,
    choose_predator,
    make_archetype_chooser,
    passive_shop_chooser,
)


def test_passive_avoids_winning_trick():
    hand = [
        Card(Suit.HEARTS, Rank.NINE),
        Card(Suit.HEARTS, Rank.KING),
    ]
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.HEARTS, Rank.TEN))]
    )

    chosen = choose_passive(hand, state)
    assert chosen == Card(Suit.HEARTS, Rank.NINE)


def test_greed_dumps_penalty_when_void():
    hand = [Card(Suit.SPADES, Rank.QUEEN), Card(Suit.CLUBS, Rank.SIX)]
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.HEARTS, Rank.SIX))]
    )

    chosen = choose_greed(hand, state)
    assert chosen == Card(Suit.SPADES, Rank.QUEEN)


def test_predator_wins_trick_when_possible():
    hand = [Card(Suit.CLUBS, Rank.NINE), Card(Suit.CLUBS, Rank.KING)]
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.CLUBS, Rank.SEVEN))]
    )

    chosen = choose_predator(hand, state)
    assert chosen == Card(Suit.CLUBS, Rank.NINE)


def test_passive_shop_prefers_ivory_clock():
    offer = ShopOffer(
        options=(
            ShopOfferItem("relic", RelicId.VELVET_LEDGER.value),
            ShopOfferItem("relic", RelicId.IVORY_CLOCK.value),
        )
    )
    choice = passive_shop_chooser(offer, RunState(gold=20), 1)
    assert choice == 2


def test_passive_shop_falls_back_to_velvet_ledger():
    offer = ShopOffer(
        options=(
            ShopOfferItem("relic", RelicId.BLOOD_PACT.value),
            ShopOfferItem("relic", RelicId.VELVET_LEDGER.value),
        )
    )
    choice = passive_shop_chooser(offer, RunState(gold=20), 1)
    assert choice == 2


def test_greed_shop_prefers_golden_teeth():
    offer = ShopOffer(
        options=(
            ShopOfferItem("relic", RelicId.CRIMSON_CONTRACT.value),
            ShopOfferItem("relic", RelicId.GOLDEN_TEETH.value),
        )
    )
    from simulations.run_archetypes import greed_shop_chooser

    choice = greed_shop_chooser(offer, RunState(gold=20), 1)
    assert choice == 2


def test_predator_shop_prefers_red_feast():
    offer = ShopOffer(
        options=(
            ShopOfferItem("relic", RelicId.BLACK_CROWN.value),
            ShopOfferItem("relic", RelicId.RED_FEAST.value),
        )
    )
    from simulations.run_archetypes import predator_shop_chooser

    choice = predator_shop_chooser(offer, RunState(gold=20), 1)
    assert choice == 2


def test_archetype_comparison_produces_three_profiles():
    comparison = run_archetype_comparison(run_count=3, base_seed=100)

    assert len(comparison.profiles) == 3
    for archetype in RunArchetype:
        assert archetype in comparison.profiles
        assert comparison.profiles[archetype].runs == 3


def test_classify_passive_marathon_story():
    from core.game_state import RunSessionResult
    from simulations.trajectory_highlights import STORY_PASSIVE_MARATHON, _classify_seed_story

    passive = RunSessionResult(seed=77, rounds_survived=21, gold=80, completed=True)
    greed = RunSessionResult(seed=77, rounds_survived=8, gold=125, completed=True)
    predator = RunSessionResult(seed=77, rounds_survived=10, gold=120, completed=True)

    story, _score = _classify_seed_story(passive, greed, predator)
    assert story == STORY_PASSIVE_MARATHON


def test_select_highlights_diversifies_stories():
    from simulations.trajectory_highlights import SeedTrajectory, select_trajectory_highlights

    trajectories = [
        SeedTrajectory(77, 21, 8, 10, 80, 150, 120, "Marathon passif stérile", 10.0),
        SeedTrajectory(78, 5, 11, 5, 50, 200, 90, "Greed spike réussi", 9.0),
        SeedTrajectory(79, 15, 7, 12, 70, 130, 110, "Predator comeback", 8.0),
    ]
    highlights = select_trajectory_highlights(trajectories, limit=3)
    assert len(highlights) == 3
    assert {item.seed for item in highlights} == {77, 78, 79}


def test_power_curve_metrics():
    from simulations.run_metrics import compute_power_curve

    curve = compute_power_curve(avg_gold=147.0, avg_rounds=7.88, avg_relics=2.0)
    assert curve.avg_gold_per_round == pytest.approx(147.0 / 7.88, rel=0.01)
    assert curve.power_index == pytest.approx(147.0 + 40.0)


def test_archetype_choosers_are_wired():
    chooser = make_archetype_chooser(RunArchetype.PASSIVE)
    player = Player("RunPlayer")
    player.receive_hand([Card(Suit.CLUBS, Rank.ACE)])
    card = chooser(player, TrickState(plays=[]))
    assert card == Card(Suit.CLUBS, Rank.ACE)
