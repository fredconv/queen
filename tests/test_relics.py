from __future__ import annotations

from core.card import Card, Rank, Suit
from core.player import Player
from core.relics import (
    BLOOD_PACT_GOLD_PER_PENALTY,
    BLACK_CROWN_ALERT_GOLD,
    BLACK_CROWN_HEAT_PER_ALERT,
    BLACK_CROWN_SUCCESS_GOLD,
    CRIMSON_CONTRACT_BLOOD_PACT_MULTIPLIER,
    CRIMSON_CONTRACT_HEAT_PER_TRIGGER,
    RELIC_DESCRIPTIONS,
    RELIC_DESCRIPTION_BY_NAME,
    RELIC_NAMES,
    RelicId,
    RunState,
    STARTING_RELICS,
    VELVET_LEDGER_CLEAN_GOLD,
    apply_black_crown_alert,
    apply_black_crown_success,
    apply_blood_pact,
    apply_velvet_ledger_bonus,
    get_relic_info,
    has_relic,
)
from core.run import play_trick
from interfaces.terminal.render_helpers import format_blood_pact_message


def test_starting_relics_include_blood_pact():
    assert STARTING_RELICS == (RelicId.BLOOD_PACT,)
    run = RunState(relics=STARTING_RELICS)
    assert has_relic(run, RelicId.BLOOD_PACT)


def test_run_starts_without_relics_by_default():
    run = RunState()
    assert run.relics == ()


def test_every_relic_has_name_and_description():
    for relic in RelicId:
        assert relic in RELIC_NAMES
        assert relic in RELIC_DESCRIPTIONS
        assert RELIC_DESCRIPTIONS[relic].strip()


def test_relic_description_by_name_matches():
    for relic in RelicId:
        name = RELIC_NAMES[relic]
        assert RELIC_DESCRIPTION_BY_NAME[name] == RELIC_DESCRIPTIONS[relic]


def test_get_relic_info_returns_name_and_description():
    name, description = get_relic_info(RelicId.BLOOD_PACT)
    assert name == RELIC_NAMES[RelicId.BLOOD_PACT]
    assert description == RELIC_DESCRIPTIONS[RelicId.BLOOD_PACT]


def test_blood_pact_grants_two_gold_per_penalty_point():
    run = RunState(relics=(RelicId.BLOOD_PACT,))

    result = apply_blood_pact(run, 5)

    assert result.gold_gained == 10
    assert run.gold == 10


def test_blood_pact_grants_nothing_without_penalty():
    run = RunState()

    result = apply_blood_pact(run, 0)
    assert result.gold_gained == 0
    assert run.gold == 0


def test_blood_pact_message_is_clear():
    message = format_blood_pact_message(4, 8, 8)
    assert "+8 gold" in message
    assert "4 penalty x 2" in message
    assert "Total gold: 8" in message


def test_blood_pact_not_applied_without_relic():
    run = RunState(relics=())

    result = apply_blood_pact(run, 13)
    assert result.gold_gained == 0
    assert run.gold == 0


def test_crimson_contract_doubles_blood_pact_and_adds_permanent_heat():
    run = RunState(relics=(RelicId.BLOOD_PACT, RelicId.CRIMSON_CONTRACT))

    result = apply_blood_pact(run, 4)

    expected_gold = 4 * BLOOD_PACT_GOLD_PER_PENALTY * CRIMSON_CONTRACT_BLOOD_PACT_MULTIPLIER
    assert result.gold_gained == expected_gold
    assert run.gold == expected_gold
    assert result.permanent_heat_added == CRIMSON_CONTRACT_HEAT_PER_TRIGGER
    assert run.permanent_heat == CRIMSON_CONTRACT_HEAT_PER_TRIGGER
    assert run.crimson_contract_heat_total == CRIMSON_CONTRACT_HEAT_PER_TRIGGER


def test_velvet_ledger_rewards_clean_round():
    run = RunState(relics=(RelicId.VELVET_LEDGER,))

    assert apply_velvet_ledger_bonus(run, 2) == VELVET_LEDGER_CLEAN_GOLD
    assert run.gold == VELVET_LEDGER_CLEAN_GOLD
    assert apply_velvet_ledger_bonus(run, 3) == 0


def test_black_crown_grants_alert_heat_and_success_gold():
    run = RunState(relics=(RelicId.BLACK_CROWN,))

    alert_result = apply_black_crown_alert(run)
    assert alert_result.gold_gained == BLACK_CROWN_ALERT_GOLD
    assert alert_result.permanent_heat_added == BLACK_CROWN_HEAT_PER_ALERT
    assert run.gold == BLACK_CROWN_ALERT_GOLD
    assert run.permanent_heat == BLACK_CROWN_HEAT_PER_ALERT
    assert run.black_crown_heat_total == BLACK_CROWN_HEAT_PER_ALERT

    assert apply_black_crown_success(run) == BLACK_CROWN_SUCCESS_GOLD
    assert run.gold == BLACK_CROWN_ALERT_GOLD + BLACK_CROWN_SUCCESS_GOLD


def test_human_penalties_grant_gold_in_trick():
    players = [
        Player("Human", is_human=True),
        Player("P2"),
        Player("P3"),
        Player("P4"),
    ]
    for player in players:
        player.receive_hand([Card(Suit.CLUBS, Rank.SIX)])

    players[0].hand = [Card(Suit.HEARTS, Rank.SIX)]
    players[1].hand = [Card(Suit.HEARTS, Rank.KING)]
    players[2].hand = [Card(Suit.HEARTS, Rank.SEVEN)]
    players[3].hand = [Card(Suit.SPADES, Rank.QUEEN)]

    choosers = [
        lambda _p, _s: Card(Suit.HEARTS, Rank.SIX),
        lambda _p, _s: Card(Suit.HEARTS, Rank.KING),
        lambda _p, _s: Card(Suit.HEARTS, Rank.SEVEN),
        lambda _p, _s: Card(Suit.SPADES, Rank.QUEEN),
    ]

    run = RunState(relics=(RelicId.BLOOD_PACT,))
    play_trick(players, leader_index=1, trick_number=1, choosers=choosers, run_state=run)

    assert players[1].penalty_points == 16
    assert run.gold == 0

    players[0].hand = [Card(Suit.HEARTS, Rank.ACE)]
    players[1].hand = [Card(Suit.CLUBS, Rank.SEVEN)]
    players[2].hand = [Card(Suit.CLUBS, Rank.EIGHT)]
    players[3].hand = [Card(Suit.CLUBS, Rank.NINE)]

    choosers = [
        lambda _p, _s: Card(Suit.HEARTS, Rank.ACE),
        lambda _p, _s: Card(Suit.CLUBS, Rank.SEVEN),
        lambda _p, _s: Card(Suit.CLUBS, Rank.EIGHT),
        lambda _p, _s: Card(Suit.CLUBS, Rank.NINE),
    ]

    run = RunState(relics=(RelicId.BLOOD_PACT,))
    play_trick(players, leader_index=0, trick_number=2, choosers=choosers, run_state=run)

    assert players[0].penalty_points == 1
    assert run.gold == 1 * BLOOD_PACT_GOLD_PER_PENALTY
