from __future__ import annotations

from core.card import Card, Rank, Suit
from core.game_state import RoundResult
from core.metrics import (
    LATE_GAME_COLLAPSE_THRESHOLD,
    PlayerRoundMetrics,
    RoundMetricsCollector,
    aggregate_player_metrics,
)
from core.player import Player


def test_round_metrics_collector_tracks_trick_win():
    players = [
        Player("Winner"),
        Player("Other"),
    ]
    collector = RoundMetricsCollector.for_players(players)
    trick = [
        Card(Suit.HEARTS, Rank.SIX),
        Card(Suit.SPADES, Rank.QUEEN),
    ]

    collector.record_trick_win("Winner", trick, 14, trick_number=8)

    stats = collector.metrics["Winner"]
    assert stats.tricks_won == 1
    assert stats.penalties == 14
    assert stats.hearts_taken == 1
    assert stats.queen_of_spades_taken == 1
    assert stats.penalties_late == 14
    assert stats.late_game_collapse is True


def test_late_game_collapse_threshold():
    stats = PlayerRoundMetrics(penalties_late=LATE_GAME_COLLAPSE_THRESHOLD)
    assert stats.late_game_collapse is True


def test_aggregate_computes_variance():
    rounds = [
        RoundResult(
            seed=1,
            completed=True,
            winner_name="Accountant",
            player_metrics={
                "Accountant": PlayerRoundMetrics(penalties=0),
                "Butcher": PlayerRoundMetrics(penalties=10),
            },
        ),
        RoundResult(
            seed=2,
            completed=True,
            winner_name="Accountant",
            player_metrics={
                "Accountant": PlayerRoundMetrics(penalties=4),
                "Butcher": PlayerRoundMetrics(penalties=2),
            },
        ),
    ]

    batch = aggregate_player_metrics(rounds, ["Accountant", "Butcher"])
    assert batch["Accountant"].avg_penalties == 2.0
    assert batch["Accountant"].penalty_variance == 4.0
    assert batch["Accountant"].wins == 2
