from __future__ import annotations

from dataclasses import dataclass, field

from core.relics import ARCHETYPE_SIGNATURE_RELICS, RelicId
from simulations.run_archetypes import RunArchetype
from simulations.run_metrics import compute_power_curve

RUNAWAY_POWER_THRESHOLD = 220
HOPELESS_POWER_THRESHOLD = 70
HOPELESS_MAX_ROUNDS = 4


@dataclass(frozen=True)
class BuildEcologyMetrics:
    build_diversity: float = 0.0
    relic_pick_rates: dict[str, float] = field(default_factory=dict)
    synergy_rate: float = 0.0
    runaway_rate: float = 0.0
    hopeless_rate: float = 0.0
    dead_relics: tuple[str, ...] = ()


@dataclass(frozen=True)
class ArchetypeBuildEcology:
    archetype: RunArchetype
    build_diversity: float = 0.0
    synergy_rate: float = 0.0
    runaway_rate: float = 0.0
    hopeless_rate: float = 0.0
    relic_pick_rates: dict[str, float] = field(default_factory=dict)


def _has_full_build(run_relics: tuple[RelicId, ...], archetype: RunArchetype) -> bool:
    tier1, tier2 = ARCHETYPE_SIGNATURE_RELICS[archetype.value]
    return tier1 in run_relics and tier2 in run_relics


def _power_index_for_run(run) -> float:
    curve = compute_power_curve(run.total_gold, run.rounds_survived, run.relic_count)
    return curve.power_index


def _is_runaway(run) -> bool:
    return _power_index_for_run(run) >= RUNAWAY_POWER_THRESHOLD


def _is_hopeless(run) -> bool:
    return run.rounds_survived <= HOPELESS_MAX_ROUNDS and _power_index_for_run(run) <= HOPELESS_POWER_THRESHOLD


def compute_archetype_build_ecology(
    archetype: RunArchetype,
    runs: list,
) -> ArchetypeBuildEcology:
    """Mesure la diversité combinatoire et les extrêmes de run pour un archétype."""
    completed = [run for run in runs if run.completed]
    if not completed:
        return ArchetypeBuildEcology(archetype=archetype)

    unique_builds = {run.relics for run in completed}
    synergy_hits = sum(1 for run in completed if _has_full_build(run.relics, archetype))
    runaway_hits = sum(1 for run in completed if _is_runaway(run))
    hopeless_hits = sum(1 for run in completed if _is_hopeless(run))

    pick_counts: dict[str, int] = {relic.value: 0 for relic in RelicId}
    for run in completed:
        for relic in run.relics:
            pick_counts[relic.value] += 1

    total_runs = len(completed)
    relic_pick_rates = {
        relic_id: count / total_runs for relic_id, count in pick_counts.items() if count > 0
    }

    return ArchetypeBuildEcology(
        archetype=archetype,
        build_diversity=len(unique_builds) / total_runs,
        synergy_rate=synergy_hits / total_runs,
        runaway_rate=runaway_hits / total_runs,
        hopeless_rate=hopeless_hits / total_runs,
        relic_pick_rates=relic_pick_rates,
    )


def compute_global_build_ecology(comparison) -> BuildEcologyMetrics:
    """Agrège l'écologie de build sur tous les archétypes simulés."""
    all_runs = []
    for runs in comparison.runs_by_archetype.values():
        all_runs.extend(run for run in runs if run.completed)

    if not all_runs:
        return BuildEcologyMetrics()

    unique_builds = {run.relics for run in all_runs}
    synergy_hits = sum(
        1
        for archetype, runs in comparison.runs_by_archetype.items()
        for run in runs
        if run.completed and _has_full_build(run.relics, archetype)
    )
    runaway_hits = sum(1 for run in all_runs if _is_runaway(run))
    hopeless_hits = sum(1 for run in all_runs if _is_hopeless(run))

    pick_counts: dict[str, int] = {relic.value: 0 for relic in RelicId}
    for run in all_runs:
        for relic in run.relics:
            pick_counts[relic.value] += 1

    total_runs = len(all_runs)
    relic_pick_rates = {
        relic_id: count / total_runs for relic_id, count in pick_counts.items() if count > 0
    }

    seen_relics = {relic for run in all_runs for relic in run.relics}
    dead_relics = tuple(
        sorted(relic.value for relic in RelicId if relic not in seen_relics)
    )

    return BuildEcologyMetrics(
        build_diversity=len(unique_builds) / total_runs,
        relic_pick_rates=relic_pick_rates,
        synergy_rate=synergy_hits / total_runs,
        runaway_rate=runaway_hits / total_runs,
        hopeless_rate=hopeless_hits / total_runs,
        dead_relics=dead_relics,
    )
