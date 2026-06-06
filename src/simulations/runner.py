from __future__ import annotations

import random
from collections.abc import Callable
from dataclasses import dataclass, field

from core.deck import build_express_deck, deal, shuffle_deck
from core.game_state import RoundResult
from core.metrics import RoundMetricsCollector
from core.relics import RunState
from core.run import build_ai_choosers, build_default_players, play_round
from simulations.debug_avatar import DebugAvatar, DebugAvatarStats, make_debug_chooser


@dataclass
class BatchSimulationResult:
    game_count: int
    base_seed: int
    rounds: list[RoundResult] = field(default_factory=list)
    avatar_stats: DebugAvatarStats = field(default_factory=DebugAvatarStats)
    crashed_games: list[RoundResult] = field(default_factory=list)


def run_single_round(seed: int, avatar: DebugAvatar) -> RoundResult:
    """Joue une manche silencieuse avec l'avatar de debug."""
    rng = random.Random(seed)
    deck = shuffle_deck(build_express_deck(), rng)
    hands = deal(deck)

    players = build_default_players()
    players[0].name = "DebugAvatar"
    run_state = RunState()

    for player, hand in zip(players, hands):
        player.receive_hand(hand)

    metrics = RoundMetricsCollector.for_players(players)
    ai_choosers = build_ai_choosers(players, metrics.heat_tracker)
    choosers = [make_debug_chooser(avatar), ai_choosers[1], ai_choosers[2], ai_choosers[3]]

    return play_round(
        players,
        choosers=choosers,
        run_state=run_state,
        seed=seed,
        metrics_collector=metrics,
    )


def run_batch_simulation(
    game_count: int,
    base_seed: int = 42,
    progress_every: int = 100,
    progress_callback: Callable[[int, int], None] | None = None,
) -> BatchSimulationResult:
    """Lance plusieurs manches automatiques (headless)."""
    batch = BatchSimulationResult(game_count=game_count, base_seed=base_seed)
    avatar = DebugAvatar(random.Random(base_seed + 999))

    for index in range(game_count):
        avatar.stats.games_played += 1
        seed = base_seed + index
        try:
            result = run_single_round(seed, avatar)
            batch.rounds.append(result)
            if not result.completed:
                batch.crashed_games.append(result)
        except Exception as error:
            batch.rounds.append(
                RoundResult(
                    seed=seed,
                    completed=False,
                    crash_error=str(error),
                )
            )
            batch.crashed_games.append(batch.rounds[-1])

        if progress_callback is not None and (index + 1) % progress_every == 0:
            progress_callback(index + 1, game_count)

    batch.avatar_stats = avatar.stats
    return batch
