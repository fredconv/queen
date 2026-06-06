from __future__ import annotations

from dataclasses import dataclass

from core.run_session import RUN_PLAYER_NAME
from simulations.run_archetypes import RunArchetype
from simulations.run_metrics import compute_power_curve

RUNAWAY_POWER_THRESHOLD = 220


@dataclass(frozen=True)
class PressureMetrics:
    avg_table_talks: float = 0.0
    avg_cold_eyes: float = 0.0
    avg_hunger: float = 0.0
    pressure_round_rate: float = 0.0
    runaway_rate: float = 0.0
    social_death_rate: float = 0.0
    comeback_after_pressure_rate: float = 0.0


def _power_index(run) -> float:
    return compute_power_curve(run.total_gold, run.rounds_survived, run.relic_count).power_index


def _is_runaway(run) -> bool:
    return _power_index(run) >= RUNAWAY_POWER_THRESHOLD


def _had_pressure(run) -> bool:
    return run.pressure_rounds > 0


def _social_death(run) -> bool:
    """Effondrement après pression sociale directe (Table Talks / Hunger)."""
    if not run.round_results:
        return False

    for round_result in run.round_results[-4:]:
        social_pressure = (
            "table_talks" in round_result.active_table_events
            or round_result.hunger_triggers > 0
        )
        if not social_pressure:
            continue
        penalties = round_result.penalties.get(RUN_PLAYER_NAME, 0)
        if penalties >= 10:
            return True
    return False


def _comeback_after_pressure(run) -> bool:
    """Survie malgré au moins une manche sous pression."""
    if run.pressure_rounds <= 0:
        return False
    return run.rounds_survived >= 8


def compute_pressure_metrics(runs: list) -> PressureMetrics:
    completed = [run for run in runs if run.completed]
    if not completed:
        return PressureMetrics()

    total_rounds = sum(run.rounds_survived for run in completed)
    pressure_rounds = sum(run.pressure_rounds for run in completed)

    return PressureMetrics(
        avg_table_talks=sum(run.table_talks_triggers for run in completed) / len(completed),
        avg_cold_eyes=sum(run.cold_eyes_triggers for run in completed) / len(completed),
        avg_hunger=sum(run.hunger_triggers for run in completed) / len(completed),
        pressure_round_rate=pressure_rounds / total_rounds if total_rounds else 0.0,
        runaway_rate=sum(1 for run in completed if _is_runaway(run)) / len(completed),
        social_death_rate=sum(1 for run in completed if _social_death(run)) / len(completed),
        comeback_after_pressure_rate=sum(
            1 for run in completed if _comeback_after_pressure(run)
        )
        / len(completed),
    )


def compute_archetype_pressure_metrics(archetype: RunArchetype, runs: list) -> PressureMetrics:
    _ = archetype
    return compute_pressure_metrics(runs)
