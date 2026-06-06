from __future__ import annotations

import random
import sys
from pathlib import Path

SRC_DIR = Path(__file__).resolve().parents[2]
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from core.deck import build_express_deck, deal, shuffle_deck
from core.metrics import RoundMetricsCollector
from core.relics import STARTING_RELICS, RunState
from core.run import build_default_players, play_round
from interfaces.terminal.render_helpers import format_starting_relics
from interfaces.terminal.terminal_ui import build_terminal_choosers, terminal_event_sink


def main() -> None:
    rng = random.Random()
    seed = rng.randint(0, 999_999)
    rng.seed(seed)

    deck = shuffle_deck(build_express_deck(), rng)
    hands = deal(deck)
    players = build_default_players()
    run_state = RunState(relics=STARTING_RELICS)
    metrics = RoundMetricsCollector.for_players(players)

    for player, hand in zip(players, hands):
        player.receive_hand(hand)

    print("Queen of Spades - one round (9 tricks)")
    print(f"Seed: {seed}")
    print("Follow suit when possible. Hearts = 1, Queen of Spades = 13.")
    print(f"Relics: {format_starting_relics(run_state)}")
    print(f"Starting gold: {run_state.gold}\n")

    for player in players:
        if player.is_human:
            print(player)
            break

    choosers = build_terminal_choosers(players, metrics.heat_tracker)
    play_round(
        players,
        choosers=choosers,
        run_state=run_state,
        metrics_collector=metrics,
        event_sink=terminal_event_sink,
    )


if __name__ == "__main__":
    main()
