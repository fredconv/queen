from __future__ import annotations

import random
from collections.abc import Callable
from dataclasses import dataclass, field

from core.game_state import RunSessionResult
from core.player import Player
from core.relics import RelicId, RunState
from core.run import CardChooser, build_ai_choosers
from core.run_session import RunModifierChooser, ShopChooser, play_run_session
from core.shop import ShopOffer
from simulations.debug_avatar import DebugAvatar, make_debug_chooser


def skip_shop_chooser(_offer: ShopOffer, _run_state: RunState, _round_index: int) -> int:
    return 0


def skip_run_modifier_chooser(
    _modifier_ids: tuple[str, ...], _run_state: RunState, _round_index: int
) -> int:
    return 0


def greedy_shop_chooser(offer: ShopOffer, run_state: RunState, _round_index: int) -> int:
    """Achète la première relique abordable, en priorisant Blood Pact."""
    if not offer.options or run_state.gold < offer.cost:
        return 0

    for index, item in enumerate(offer.options, start=1):
        if item.item_type == "relic" and item.item_id == RelicId.BLOOD_PACT.value:
            return index

    for index, item in enumerate(offer.options, start=1):
        if item.item_type == "relic":
            return index

    return 0


def make_debug_run_factory(avatar: DebugAvatar) -> Callable[[list[Player], int, random.Random], list[CardChooser]]:
    def build_round_choosers(players: list[Player], _round_index: int, _rng: random.Random) -> list[CardChooser]:
        from core.ai.tracker import HeatActionTracker
        from core.metrics import RoundMetricsCollector

        metrics = RoundMetricsCollector.for_players(players)
        ai_choosers = build_ai_choosers(players, metrics.heat_tracker)
        return [make_debug_chooser(avatar), ai_choosers[1], ai_choosers[2], ai_choosers[3]]

    return build_round_choosers


@dataclass
class BatchRunSimulationResult:
    run_count: int
    base_seed: int
    runs: list[RunSessionResult] = field(default_factory=list)
    crashed_runs: list[RunSessionResult] = field(default_factory=list)


def run_single_run(
    seed: int,
    avatar: DebugAvatar,
    shop_chooser: ShopChooser | None = None,
) -> RunSessionResult:
    return play_run_session(
        base_seed=seed,
        build_round_choosers=make_debug_run_factory(avatar),
        shop_chooser=shop_chooser or greedy_shop_chooser,
    )


def run_batch_run_simulation(
    run_count: int,
    base_seed: int = 42,
    shop_chooser: ShopChooser | None = None,
    progress_callback: Callable[[int, int], None] | None = None,
    progress_every: int = 50,
) -> BatchRunSimulationResult:
    batch = BatchRunSimulationResult(run_count=run_count, base_seed=base_seed)
    avatar = DebugAvatar(random.Random(base_seed + 999))

    for index in range(run_count):
        seed = base_seed + index
        try:
            result = run_single_run(seed, avatar, shop_chooser=shop_chooser)
            batch.runs.append(result)
            if not result.completed:
                batch.crashed_runs.append(result)
        except Exception as error:
            batch.crashed_runs.append(
                RunSessionResult(
                    seed=seed,
                    completed=False,
                    crash_error=str(error),
                )
            )
            batch.runs.append(batch.crashed_runs[-1])

        if progress_callback is not None and (index + 1) % progress_every == 0:
            progress_callback(index + 1, run_count)

    return batch
