from __future__ import annotations

import json
from io import StringIO

from core.ai import Personality
from core.card import Card, Rank, Suit
from core.game_state import RoundStarted
from core.personality_profiles import get_personality_profile
from core.player import Player
from core.run import play_trick
from interfaces.event_serialization import serialize_opponent_detail
from interfaces.godot_bridge import BRIDGE_CAPABILITIES, GodotBridge

PROFILE_KEYS = {
    "style_label",
    "subtitle",
    "description",
    "style_description",
    "quote",
    "victory_quote",
    "behavior",
    "observations",
    "intention",
    "intention_probability",
}
BEHAVIOR_KEYS = {"aggression", "patience", "prevision", "ruse"}


def test_get_personality_profile_has_expected_shape():
    for personality in Personality:
        profile = get_personality_profile(personality)
        assert PROFILE_KEYS <= set(profile)
        assert set(profile["behavior"]) == BEHAVIOR_KEYS
        for value in profile["behavior"].values():
            assert isinstance(value, int)
            assert 0 <= value <= 8
        assert isinstance(profile["observations"], list)
        assert profile["observations"]
        assert isinstance(profile["intention_probability"], int)


def test_widow_profile_values():
    profile = get_personality_profile(Personality.WIDOW)
    assert profile["style_label"] == "Prédatrice"
    assert profile["subtitle"] == "La Veuve"
    assert profile["intention_probability"] == 67
    assert profile["behavior"]["patience"] == 8
    assert profile["behavior"]["ruse"] == 8


def test_accountant_and_butcher_labels():
    accountant = get_personality_profile(Personality.ACCOUNTANT)
    butcher = get_personality_profile(Personality.BUTCHER)
    assert accountant["style_label"] == "Calculateur"
    assert accountant["subtitle"] == "Le Comptable"
    assert accountant["behavior"]["aggression"] <= 2
    assert butcher["style_label"] == "Boucher"
    assert butcher["behavior"]["aggression"] == 8


def test_get_personality_profile_returns_independent_copy():
    first = get_personality_profile(Personality.WIDOW)
    first["behavior"]["patience"] = 0
    first["observations"].append("mutated")
    second = get_personality_profile(Personality.WIDOW)
    assert second["behavior"]["patience"] == 8
    assert "mutated" not in second["observations"]


def test_serialize_opponent_detail_ai_merges_profile_and_stats():
    widow = Player("Widow", personality=Personality.WIDOW)
    widow.receive_hand([Card(Suit.HEARTS, Rank.KING), Card(Suit.CLUBS, Rank.SIX)])
    widow.penalty_points = 12
    widow.tricks_won = 3

    detail = serialize_opponent_detail(widow)

    assert detail["name"] == "Widow"
    assert detail["personality_id"] == "widow"
    assert detail["is_human"] is False
    assert detail["score"] == 12
    assert detail["penalties"] == 12
    assert detail["tricks_won"] == 3
    assert detail["cards_remaining"] == 2
    assert "heat_suffered" in detail
    assert detail["style_label"] == "Prédatrice"
    assert PROFILE_KEYS <= set(detail)
    assert json.dumps(detail, ensure_ascii=False)


def test_serialize_opponent_detail_human_has_no_static_profile():
    human = Player("RunPlayer", is_human=True)
    human.receive_hand([Card(Suit.CLUBS, Rank.SIX)])

    detail = serialize_opponent_detail(human)

    assert detail["personality_id"] is None
    assert detail["is_human"] is True
    assert detail["cards_remaining"] == 1
    assert "style_label" not in detail
    assert "tricks_won" in detail


def test_tricks_won_increments_for_trick_winner():
    players = [
        Player("Lead"),
        Player("Winner"),
        Player("P3"),
        Player("P4"),
    ]
    hands = [
        [Card(Suit.HEARTS, Rank.SIX)],
        [Card(Suit.HEARTS, Rank.KING)],
        [Card(Suit.HEARTS, Rank.SEVEN)],
        [Card(Suit.HEARTS, Rank.EIGHT)],
    ]
    for player, hand in zip(players, hands):
        player.receive_hand(hand)

    choosers = [
        lambda _p, _s: Card(Suit.HEARTS, Rank.SIX),
        lambda _p, _s: Card(Suit.HEARTS, Rank.KING),
        lambda _p, _s: Card(Suit.HEARTS, Rank.SEVEN),
        lambda _p, _s: Card(Suit.HEARTS, Rank.EIGHT),
    ]

    play_trick(players, leader_index=0, trick_number=1, choosers=choosers)

    assert players[1].tricks_won == 1
    assert players[0].tricks_won == 0
    assert serialize_opponent_detail(players[1])["tricks_won"] == 1
    assert serialize_opponent_detail(players[1])["cards_remaining"] == 0


def test_capabilities_advertise_opponent_details():
    assert "opponent_details" in BRIDGE_CAPABILITIES


def test_hud_snapshot_includes_players_detail():
    output = StringIO()
    bridge = GodotBridge(output_stream=output)
    bridge._players = [
        Player("RunPlayer", is_human=True),
        Player("Accountant", personality=Personality.ACCOUNTANT),
        Player("Butcher", personality=Personality.BUTCHER),
        Player("Widow", personality=Personality.WIDOW),
    ]

    bridge.emit_game_event(
        RoundStarted(
            round_index=1,
            resilience_total=0,
            resilience_limit=50,
            gold=0,
            relic_names=(),
            active_table_events=(),
        )
    )

    lines = [json.loads(line) for line in output.getvalue().splitlines() if line.strip()]
    hud = next(line for line in lines if line["type"] == "HudSnapshot")
    details = hud["players_detail"]
    assert len(details) == 4
    names = {entry["name"] for entry in details}
    assert names == {"RunPlayer", "Accountant", "Butcher", "Widow"}
    widow = next(entry for entry in details if entry["name"] == "Widow")
    assert widow["personality_id"] == "widow"
    assert widow["style_label"] == "Prédatrice"
    assert widow["tricks_won"] == 0
