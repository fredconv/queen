from __future__ import annotations

import math
from dataclasses import dataclass

from core.game_state import RunSessionResult
from core.run_session import RUN_PLAYER_NAME

SHORT_RUN_THRESHOLD = 4
COMEBACK_MIN_ROUNDS = 6
RELIC_POWER_WEIGHT = 20


@dataclass(frozen=True)
class PowerCurveMetrics:
    """Proxy de puissance de build — or par manche + scaling reliques."""

    avg_gold_per_round: float
    power_index: float


def compute_power_curve(avg_gold: float, avg_rounds: float, avg_relics: float) -> PowerCurveMetrics:
    rounds = max(avg_rounds, 0.1)
    return PowerCurveMetrics(
        avg_gold_per_round=avg_gold / rounds,
        power_index=avg_gold + avg_relics * RELIC_POWER_WEIGHT,
    )


def penalty_std(samples: list[int]) -> float:
    if len(samples) < 2:
        return 0.0
    mean = sum(samples) / len(samples)
    return math.sqrt(sum((value - mean) ** 2 for value in samples) / len(samples))


def late_collapse_rate(run: RunSessionResult) -> float:
    if not run.round_results:
        return 0.0

    collapsed = 0
    for round_result in run.round_results:
        metrics = round_result.player_metrics.get(RUN_PLAYER_NAME)
        if metrics is not None and metrics.late_game_collapse:
            collapsed += 1

    return collapsed / len(run.round_results)


def has_comeback(run: RunSessionResult) -> bool:
    samples = run.penalty_samples
    if len(samples) < COMEBACK_MIN_ROUNDS:
        return False

    third = max(1, len(samples) // 3)
    early = sum(samples[:third]) / third
    late = sum(samples[-third:]) / third
    return late < early
