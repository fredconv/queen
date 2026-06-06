from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass, field

from core.game_state import RunSessionResult
from core.run_session import play_run_session
from simulations.build_ecology import compute_archetype_build_ecology
from simulations.pressure_metrics import compute_archetype_pressure_metrics
from simulations.run_archetypes import (
    RunArchetype,
    make_archetype_run_factory,
    make_archetype_shop_chooser,
)
from simulations.run_metrics import (
    SHORT_RUN_THRESHOLD,
    compute_power_curve,
    has_comeback,
    late_collapse_rate,
    penalty_std,
)

DEFAULT_ARCHETYPE_RUN_COUNT = 100
BALANCE_ARCHETYPE_RUN_COUNT = 200

@dataclass
class ArchetypeProfileMetrics:
    archetype: RunArchetype
    runs: int = 0
    crashed_runs: int = 0
    avg_rounds_survived: float = 0.0
    max_rounds_survived: int = 0
    avg_gold: float = 0.0
    avg_relics: float = 0.0
    avg_penalties_per_round: float = 0.0
    avg_penalty_std: float = 0.0
    late_collapse_rate: float = 0.0
    short_run_rate: float = 0.0
    comeback_rate: float = 0.0
    avg_final_resilience: float = 0.0
    avg_gold_per_round: float = 0.0
    power_index: float = 0.0
    avg_chelem_alerts: float = 0.0
    avg_chelem_success: float = 0.0
    avg_crimson_contract_heat: float = 0.0
    avg_black_crown_heat: float = 0.0
    avg_resilience_limit: float = 0.0
    avg_synergy_rate: float = 0.0
    runaway_rate: float = 0.0
    hopeless_rate: float = 0.0
    avg_table_talks: float = 0.0
    avg_cold_eyes: float = 0.0
    avg_hunger_triggers: float = 0.0
    pressure_round_rate: float = 0.0
    social_death_rate: float = 0.0


@dataclass
class ArchetypeComparisonResult:
    run_count: int
    base_seed: int
    profiles: dict[RunArchetype, ArchetypeProfileMetrics] = field(default_factory=dict)
    runs_by_archetype: dict[RunArchetype, list[RunSessionResult]] = field(default_factory=dict)


def _penalty_std(samples: list[int]) -> float:
    return penalty_std(samples)


def _late_collapse_rate(run: RunSessionResult) -> float:
    return late_collapse_rate(run)


def _has_comeback(run: RunSessionResult) -> bool:
    return has_comeback(run)


def aggregate_archetype_metrics(
    archetype: RunArchetype,
    runs: list[RunSessionResult],
) -> ArchetypeProfileMetrics:
    completed = [run for run in runs if run.completed]
    metrics = ArchetypeProfileMetrics(
        archetype=archetype,
        runs=len(runs),
        crashed_runs=len(runs) - len(completed),
    )

    if not completed:
        return metrics

    metrics.avg_rounds_survived = sum(run.rounds_survived for run in completed) / len(completed)
    metrics.max_rounds_survived = max(run.rounds_survived for run in completed)
    metrics.avg_gold = sum(run.total_gold for run in completed) / len(completed)
    metrics.avg_relics = sum(run.relic_count for run in completed) / len(completed)
    metrics.avg_penalties_per_round = sum(
        run.avg_penalties_per_round for run in completed
    ) / len(completed)
    metrics.avg_penalty_std = sum(_penalty_std(run.penalty_samples) for run in completed) / len(
        completed
    )
    metrics.late_collapse_rate = sum(_late_collapse_rate(run) for run in completed) / len(completed)
    metrics.short_run_rate = sum(
        1 for run in completed if run.rounds_survived <= SHORT_RUN_THRESHOLD
    ) / len(completed)
    metrics.comeback_rate = sum(1 for run in completed if _has_comeback(run)) / len(completed)
    metrics.avg_final_resilience = sum(run.final_resilience for run in completed) / len(completed)
    metrics.avg_chelem_alerts = sum(run.chelem_alerts for run in completed) / len(completed)
    metrics.avg_chelem_success = sum(run.chelem_success for run in completed) / len(completed)
    metrics.avg_crimson_contract_heat = sum(run.crimson_contract_heat for run in completed) / len(
        completed
    )
    metrics.avg_black_crown_heat = sum(run.black_crown_heat for run in completed) / len(completed)
    metrics.avg_resilience_limit = sum(
        run.resilience_limit for run in completed if run.resilience_limit > 0
    ) / len(completed)

    ecology = compute_archetype_build_ecology(archetype, runs)
    metrics.avg_synergy_rate = ecology.synergy_rate
    metrics.runaway_rate = ecology.runaway_rate
    metrics.hopeless_rate = ecology.hopeless_rate

    pressure = compute_archetype_pressure_metrics(archetype, runs)
    metrics.avg_table_talks = pressure.avg_table_talks
    metrics.avg_cold_eyes = pressure.avg_cold_eyes
    metrics.avg_hunger_triggers = pressure.avg_hunger
    metrics.pressure_round_rate = pressure.pressure_round_rate
    metrics.social_death_rate = pressure.social_death_rate

    curve = compute_power_curve(
        metrics.avg_gold,
        metrics.avg_rounds_survived,
        metrics.avg_relics,
    )
    metrics.avg_gold_per_round = curve.avg_gold_per_round
    metrics.power_index = curve.power_index

    return metrics


def run_archetype_comparison(
    run_count: int,
    base_seed: int = 42,
    progress_callback: Callable[[RunArchetype, int, int], None] | None = None,
    progress_every: int = 50,
) -> ArchetypeComparisonResult:
    """Simule les 3 archétypes avec les mêmes seeds pour comparaison équitable."""
    result = ArchetypeComparisonResult(run_count=run_count, base_seed=base_seed)

    for archetype in RunArchetype:
        result.runs_by_archetype[archetype] = []

    for index in range(run_count):
        seed = base_seed + index
        for archetype in RunArchetype:
            run_result = play_run_session(
                base_seed=seed,
                build_round_choosers=make_archetype_run_factory(archetype),
                shop_chooser=make_archetype_shop_chooser(archetype),
            )
            result.runs_by_archetype[archetype].append(run_result)

        if progress_callback is not None and (index + 1) % progress_every == 0:
            for archetype in RunArchetype:
                progress_callback(archetype, index + 1, run_count)

    for archetype in RunArchetype:
        result.profiles[archetype] = aggregate_archetype_metrics(
            archetype,
            result.runs_by_archetype[archetype],
        )

    return result
