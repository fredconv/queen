from __future__ import annotations

import math
from dataclasses import dataclass, field

from core.ai.tracker import HeatActionTracker
from core.card import Card
from core.chelem import CHELEM_HEART_THRESHOLD, hearts_in_trick
from core.heat import calculate_heat
from core.player import Player

EXPRESS_HEART_COUNT = 9
LATE_GAME_FIRST_TRICK = 7
LATE_GAME_COLLAPSE_THRESHOLD = 5


@dataclass
class PlayerRoundMetrics:
    penalties: int = 0
    tricks_won: int = 0
    hearts_taken: int = 0
    queen_of_spades_taken: int = 0
    chelem_alerts: int = 0
    chelem_success: bool = False
    penalties_early: int = 0
    penalties_late: int = 0
    heat_sum: float = 0.0
    heat_readings: int = 0

    @property
    def avg_heat(self) -> float:
        if self.heat_readings == 0:
            return 0.0
        return self.heat_sum / self.heat_readings

    @property
    def chelem_attempts(self) -> int:
        """Tentative = alerte Chelem déclenchée (5+ Cœurs capturés)."""
        return self.chelem_alerts

    @property
    def late_game_collapse(self) -> bool:
        return self.penalties_late >= LATE_GAME_COLLAPSE_THRESHOLD


@dataclass
class RoundMetricsCollector:
    """Collecte les métriques par joueur pendant une manche."""

    metrics: dict[str, PlayerRoundMetrics] = field(default_factory=dict)
    heat_tracker: HeatActionTracker = field(default_factory=HeatActionTracker)
    _heat_sum: dict[str, int] = field(default_factory=dict)
    _heat_readings: dict[str, int] = field(default_factory=dict)

    @classmethod
    def for_players(cls, players: list[Player]) -> RoundMetricsCollector:
        return cls(metrics={player.name: PlayerRoundMetrics() for player in players})

    def record_trick_win(
        self,
        winner_name: str,
        trick_cards: list[Card],
        trick_points: int,
        trick_number: int,
    ) -> None:
        stats = self.metrics[winner_name]
        stats.tricks_won += 1
        stats.penalties += trick_points
        stats.hearts_taken += hearts_in_trick(trick_cards)
        if any(card.is_queen_of_spades for card in trick_cards):
            stats.queen_of_spades_taken += 1

        if trick_number < LATE_GAME_FIRST_TRICK:
            stats.penalties_early += trick_points
        else:
            stats.penalties_late += trick_points

    def record_chelem_alert(self, player_name: str) -> None:
        self.metrics[player_name].chelem_alerts += 1

    def record_trick_heat(self, players: list[Player]) -> None:
        for player in players:
            heat = calculate_heat(player)
            self._heat_sum[player.name] = self._heat_sum.get(player.name, 0) + heat
            self._heat_readings[player.name] = self._heat_readings.get(player.name, 0) + 1

    def finalize(self, players: list[Player]) -> dict[str, PlayerRoundMetrics]:
        for player in players:
            if player.hearts_captured >= EXPRESS_HEART_COUNT:
                self.metrics[player.name].chelem_success = True
            readings = self._heat_readings.get(player.name, 0)
            if readings:
                self.metrics[player.name].heat_sum = float(self._heat_sum[player.name])
                self.metrics[player.name].heat_readings = readings
        return self.metrics


@dataclass
class PlayerBatchMetrics:
    rounds: int = 0
    wins: int = 0
    penalty_samples: list[float] = field(default_factory=list)
    tricks_won_total: int = 0
    hearts_taken_total: int = 0
    queen_taken_total: int = 0
    chelem_alerts_total: int = 0
    chelem_success_total: int = 0
    late_collapses_total: int = 0
    heat_sum_total: float = 0.0
    heat_readings_total: int = 0

    @property
    def avg_heat(self) -> float:
        if self.heat_readings_total == 0:
            return 0.0
        return self.heat_sum_total / self.heat_readings_total

    @property
    def win_rate(self) -> float:
        return self.wins / self.rounds if self.rounds else 0.0

    @property
    def avg_penalties(self) -> float:
        if not self.penalty_samples:
            return 0.0
        return sum(self.penalty_samples) / len(self.penalty_samples)

    @property
    def penalty_variance(self) -> float:
        if len(self.penalty_samples) < 2:
            return 0.0
        mean = self.avg_penalties
        return sum((value - mean) ** 2 for value in self.penalty_samples) / len(
            self.penalty_samples
        )

    @property
    def penalty_std(self) -> float:
        return math.sqrt(self.penalty_variance)

    @property
    def avg_tricks_won(self) -> float:
        return self.tricks_won_total / self.rounds if self.rounds else 0.0

    @property
    def avg_hearts_taken(self) -> float:
        return self.hearts_taken_total / self.rounds if self.rounds else 0.0

    @property
    def avg_queen_taken(self) -> float:
        return self.queen_taken_total / self.rounds if self.rounds else 0.0

    @property
    def chelem_alert_rate(self) -> float:
        return self.chelem_alerts_total / self.rounds if self.rounds else 0.0

    @property
    def chelem_success_rate(self) -> float:
        return self.chelem_success_total / self.rounds if self.rounds else 0.0

    @property
    def late_collapse_rate(self) -> float:
        return self.late_collapses_total / self.rounds if self.rounds else 0.0


def aggregate_player_metrics(
    rounds: list,
    player_names: list[str],
) -> dict[str, PlayerBatchMetrics]:
    """Agrège les métriques sur plusieurs manches."""
    batch: dict[str, PlayerBatchMetrics] = {
        name: PlayerBatchMetrics() for name in player_names
    }

    for round_result in rounds:
        if not round_result.completed:
            continue

        for name in player_names:
            stats = batch[name]
            stats.rounds += 1

            if round_result.winner_name == name:
                stats.wins += 1

            player_stats = round_result.player_metrics.get(name)
            if player_stats is None:
                stats.penalty_samples.append(float(round_result.penalties.get(name, 0)))
                continue

            stats.penalty_samples.append(float(player_stats.penalties))
            stats.tricks_won_total += player_stats.tricks_won
            stats.hearts_taken_total += player_stats.hearts_taken
            stats.queen_taken_total += player_stats.queen_of_spades_taken
            stats.chelem_alerts_total += player_stats.chelem_alerts
            if player_stats.chelem_success:
                stats.chelem_success_total += 1
            if player_stats.late_game_collapse:
                stats.late_collapses_total += 1
            stats.heat_sum_total += player_stats.heat_sum
            stats.heat_readings_total += player_stats.heat_readings

    return batch
