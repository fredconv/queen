from __future__ import annotations

import random
import sys
from pathlib import Path

SRC_DIR = Path(__file__).resolve().parents[2]
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from core.game_state import CardChooser
from core.player import Player
from core.relics import RunState
from core.run import build_ai_choosers
from core.run_session import play_run_session
from core.shop import ShopOffer, compute_shop_cost
from interfaces.terminal.hud import TerminalHudState, render_hud, render_run_hook
from interfaces.terminal.input_helpers import prompt_human_card
from interfaces.terminal.render_helpers import render_event


def prompt_shop_choice(offer: ShopOffer, run_state: RunState, round_index: int) -> int:
    """Choix boutique interactif."""
    cost = compute_shop_cost(run_state, offer.cost)
    if not offer.options or run_state.gold < cost:
        print("Not enough gold — skipping shop.")
        return 0

    while True:
        raw = input("Shop choice (0=skip): ").strip()
        if raw.isdigit():
            choice = int(raw)
            if 0 <= choice <= len(offer.options):
                return choice
        print(f"Enter 0-{len(offer.options)}.")


def make_terminal_run_factory(hud: TerminalHudState) -> callable:
    """Fabrique les choosers terminal pour une run complète."""

    def build_round_choosers(
        players: list[Player],
        round_index: int,
        _rng: random.Random,
    ) -> list[CardChooser]:
        from core.metrics import RoundMetricsCollector

        hud.players = players
        metrics = RoundMetricsCollector.for_players(players)
        ai_choosers = build_ai_choosers(players, metrics.heat_tracker)
        return [
            prompt_human_card if player.is_human else ai_choosers[index]
            for index, player in enumerate(players)
        ]

    return build_round_choosers


def make_terminal_event_sink(hud: TerminalHudState) -> callable:
    def sink(event) -> None:
        render_event(event, hud)

    return sink


def main() -> None:
    seed = random.randint(0, 999_999)
    run_state = RunState()
    hud = TerminalHudState(run_state=run_state)

    print("=" * 60)
    print("  QUEEN OF SPADES — Terminal Run")
    print(f"  Seed: {seed}")
    print(f"  {render_run_hook()}")
    print("=" * 60)
    print(render_hud(hud))
    print("\nFollow suit. Hearts = 1, Queen of Spades = 13.\n")

    result = play_run_session(
        base_seed=seed,
        build_round_choosers=make_terminal_run_factory(hud),
        shop_chooser=prompt_shop_choice,
        event_sink=make_terminal_event_sink(hud),
    )

    if not result.completed:
        print(f"Run crashed: {result.crash_error}")


if __name__ == "__main__":
    main()
