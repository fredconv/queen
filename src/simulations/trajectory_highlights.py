from __future__ import annotations

from dataclasses import dataclass

from core.game_state import RunSessionResult
from simulations.archetype_simulation import ArchetypeComparisonResult
from simulations.run_metrics import SHORT_RUN_THRESHOLD, has_comeback, late_collapse_rate
from simulations.run_archetypes import RunArchetype

HIGHLIGHT_LIMIT = 12

STORY_PASSIVE_MARATHON = "Marathon passif stérile"
STORY_GREED_SNOWBALL = "Snowball greed"
STORY_GREED_SPIKE = "Greed spike réussi"
STORY_GREED_FAST_DEATH = "Greed riche mais court"
STORY_PREDATOR_COMEBACK = "Predator comeback"
STORY_PREDATOR_COLLAPSE = "Predator all-in / collapse"
STORY_PASSIVE_WINS_SURVIVAL = "Passive domine la survie"


@dataclass(frozen=True)
class SeedTrajectory:
    seed: int
    passive_rounds: int
    greed_rounds: int
    predator_rounds: int
    passive_gold: int
    greed_gold: int
    predator_gold: int
    story: str
    story_score: float


def _run_at(runs: list[RunSessionResult], index: int) -> RunSessionResult:
    return runs[index]


def _classify_seed_story(
    passive: RunSessionResult,
    greed: RunSessionResult,
    predator: RunSessionResult,
) -> tuple[str, float]:
    """Retourne la narration dominante et un score de mise en avant."""
    p_r, g_r, pr_r = passive.rounds_survived, greed.rounds_survived, predator.rounds_survived
    p_g, g_g, pr_g = passive.total_gold, greed.total_gold, predator.total_gold

    candidates: list[tuple[str, float]] = []

    if p_r >= 12 and p_r >= g_r + 4 and p_r >= pr_r + 4 and p_g < g_g * 0.75:
        candidates.append((STORY_PASSIVE_MARATHON, float(p_r - max(g_r, pr_r)) + p_r * 0.05))

    if p_r >= max(g_r, pr_r) + 6 and p_r >= 10:
        candidates.append((STORY_PASSIVE_WINS_SURVIVAL, float(p_r - (g_r + pr_r) / 2)))

    if g_g >= 130 and g_r <= 10:
        candidates.append((STORY_GREED_SNOWBALL, g_g / max(g_r, 1)))

    if g_r >= 9 and g_g >= 160:
        candidates.append((STORY_GREED_SPIKE, g_g + g_r * 5))

    if g_r <= SHORT_RUN_THRESHOLD + 1 and g_g >= 70:
        candidates.append((STORY_GREED_FAST_DEATH, g_g - g_r * 8))

    if has_comeback(predator) and pr_r >= 6:
        candidates.append((STORY_PREDATOR_COMEBACK, float(pr_r) + pr_g * 0.1))

    if late_collapse_rate(predator) >= 0.25 and pr_r >= 5:
        candidates.append((STORY_PREDATOR_COLLAPSE, late_collapse_rate(predator) * 100 + pr_r))

    if not candidates:
        spread = abs(p_r - g_r) + abs(g_r - pr_r)
        return ("Trajectoire équilibrée", float(spread))

    return max(candidates, key=lambda item: item[1])


def build_seed_trajectories(comparison: ArchetypeComparisonResult) -> list[SeedTrajectory]:
    """Construit une trajectoire pair-à-pair par seed."""
    passive_runs = comparison.runs_by_archetype[RunArchetype.PASSIVE]
    greed_runs = comparison.runs_by_archetype[RunArchetype.GREED]
    predator_runs = comparison.runs_by_archetype[RunArchetype.PREDATOR]

    trajectories: list[SeedTrajectory] = []
    for index in range(comparison.run_count):
        passive = _run_at(passive_runs, index)
        greed = _run_at(greed_runs, index)
        predator = _run_at(predator_runs, index)

        if not (passive.completed and greed.completed and predator.completed):
            continue

        story, story_score = _classify_seed_story(passive, greed, predator)
        trajectories.append(
            SeedTrajectory(
                seed=passive.seed,
                passive_rounds=passive.rounds_survived,
                greed_rounds=greed.rounds_survived,
                predator_rounds=predator.rounds_survived,
                passive_gold=passive.total_gold,
                greed_gold=greed.total_gold,
                predator_gold=predator.total_gold,
                story=story,
                story_score=story_score,
            )
        )

    return trajectories


def select_trajectory_highlights(
    trajectories: list[SeedTrajectory],
    limit: int = HIGHLIGHT_LIMIT,
) -> list[SeedTrajectory]:
    """
    Sélectionne les seeds les plus narratifs — diversité de stories en priorité.
    """
    by_story: dict[str, list[SeedTrajectory]] = {}
    for trajectory in trajectories:
        by_story.setdefault(trajectory.story, []).append(trajectory)

    for story_trajectories in by_story.values():
        story_trajectories.sort(key=lambda item: item.story_score, reverse=True)

    priority_stories = [
        STORY_PASSIVE_MARATHON,
        STORY_GREED_SNOWBALL,
        STORY_GREED_SPIKE,
        STORY_GREED_FAST_DEATH,
        STORY_PREDATOR_COMEBACK,
        STORY_PREDATOR_COLLAPSE,
        STORY_PASSIVE_WINS_SURVIVAL,
    ]

    selected: list[SeedTrajectory] = []
    used_seeds: set[int] = set()

    for story in priority_stories:
        candidates = by_story.get(story, [])
        for trajectory in candidates:
            if trajectory.seed in used_seeds:
                continue
            selected.append(trajectory)
            used_seeds.add(trajectory.seed)
            break

    remaining = sorted(
        [t for t in trajectories if t.seed not in used_seeds],
        key=lambda item: item.story_score,
        reverse=True,
    )
    for trajectory in remaining:
        if len(selected) >= limit:
            break
        selected.append(trajectory)
        used_seeds.add(trajectory.seed)

    return selected[:limit]
