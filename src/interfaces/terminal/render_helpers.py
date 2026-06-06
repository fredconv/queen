from __future__ import annotations

from core.events import GameEvent
from core.game_state import (
    BloodPactTriggered,
    CardPlayed,
    ChelemAlertRaised,
    ResilienceUpdated,
    RoundEnded,
    RoundGoldAwarded,
    RoundStarted,
    RunModifierChoiceMade,
    RunModifierPhaseStarted,
    RunSessionEnded,
    ScoreboardUpdated,
    ShopChoiceMade,
    ShopPhaseStarted,
    TableEventTriggered,
    TrickResolved,
    TrickStarted,
)
from core.relics import RELIC_NAMES, RunState
from core.shop import compute_shop_cost
from interfaces.terminal.hud import (
    TerminalHudState,
    render_chelem_banner,
    render_hud,
    render_pressure_banner,
    render_queen_marked_banner,
    render_run_hook,
)


def format_starting_relics(run: RunState) -> str:
    if not run.relics:
        return "(none)"
    return ", ".join(RELIC_NAMES[relic_id] for relic_id in run.relics)


def format_blood_pact_message(penalty_points: int, gold_gained: int, total_gold: int) -> str:
    from core.relics import BLOOD_PACT_GOLD_PER_PENALTY

    return (
        f"Blood Pact: +{gold_gained} gold "
        f"({penalty_points} penalty x {BLOOD_PACT_GOLD_PER_PENALTY}) "
        f"| Total gold: {total_gold}"
    )


def format_trick_line(plays) -> str:
    return ", ".join(f"{play.player.name} {play.card}" for play in plays)


def render_event(event: GameEvent, hud: TerminalHudState | None = None) -> None:
    """Affiche un événement structuré du moteur en sortie terminal."""
    if isinstance(event, RoundStarted):
        if hud is not None:
            hud.round_index = event.round_index
            hud.resilience = event.resilience_total
            hud.resilience_limit = event.resilience_limit
            hud.active_table_events = set(event.active_table_events)
            hud.chelem_alert_active = False
        print(f"\n{'=' * 60}")
        print(f"  ROUND {event.round_index}")
        print(f"{'=' * 60}")
        if hud is not None:
            print(render_hud(hud))
        return

    if isinstance(event, TableEventTriggered):
        if hud is not None:
            hud.active_table_events.add(event.event_id)
            if event.event_id == "cold_eyes":
                player = hud.run_player()
                if player is not None:
                    player.queen_marked = True
        print(render_pressure_banner(event.event_id, event.message))
        if event.event_id == "cold_eyes":
            print(render_queen_marked_banner())
        if hud is not None:
            print(render_hud(hud, compact=True))
        return

    if isinstance(event, TrickStarted):
        print(f"\n--- Trick {event.trick_number} ---")
        return

    if isinstance(event, CardPlayed):
        if event.is_human:
            print(f"You played {event.card}")
        else:
            print(f"{event.player_name} played {event.card}")
        return

    if isinstance(event, BloodPactTriggered):
        print(
            format_blood_pact_message(
                event.penalty_points,
                event.gold_gained,
                event.total_gold,
            )
        )
        return

    if isinstance(event, ChelemAlertRaised):
        if hud is not None:
            hud.chelem_alert_active = True
        print(render_chelem_banner(event.message))
        if hud is not None:
            print(render_hud(hud, compact=True))
        return

    if isinstance(event, TrickResolved):
        print(f"Winner: {event.winner_name} (+{event.penalty_points} penalty)")
        print(format_trick_line(event.plays))
        return

    if isinstance(event, ScoreboardUpdated):
        parts = [f"{name} {points}" for name, points in event.penalties]
        if event.gold is not None:
            parts.append(f"Gold {event.gold}")
        print("Scores:", ", ".join(parts))
        if hud is not None:
            player = hud.run_player()
            if player is not None:
                from core.heat import calculate_heat

                print(f"Your Heat: {calculate_heat(player)}")
        return

    if isinstance(event, ResilienceUpdated):
        if hud is not None:
            hud.resilience = event.resilience_total
        print(
            f"\nResilience +{event.resilience_gain} "
            f"(round penalties: {event.round_penalties}) "
            f"-> {event.resilience_total}"
        )
        if hud is not None:
            print(render_hud(hud, compact=True))
        return

    if isinstance(event, RoundGoldAwarded):
        print(f"Round gold +{event.amount} (total {event.total_gold})")
        return

    if isinstance(event, ShopPhaseStarted):
        print(f"\n--- Shop (round {event.round_index}) ---")
        for index, name in enumerate(event.options, start=1):
            print(f"  {index}. {name} — {event.cost} gold")
        print("  0. Skip")
        return

    if isinstance(event, ShopChoiceMade):
        if event.relic_name:
            print(f"Purchased: {event.relic_name} | Gold left: {event.gold_remaining}")
        else:
            print("Skipped shop.")
        return

    if isinstance(event, RunModifierPhaseStarted):
        print(f"\n--- Run modifier (round {event.round_index}) ---")
        for index, option in enumerate(event.options, start=1):
            print(f"  {index}. {option.display_name} — {option.description}")
        print("  0. Skip")
        return

    if isinstance(event, RunModifierChoiceMade):
        if event.modifier_name:
            print(f"Chosen modifier: {event.modifier_name}")
        else:
            print("Skipped run modifier.")
        return

    if isinstance(event, RoundEnded):
        print("\n=== Round summary ===")
        for name, points in event.penalties.items():
            print(f"  {name}: {points} penalty points")
        if event.gold:
            print(f"  Gold: {event.gold}")
        winner_points = event.penalties[event.winner_name]
        print(f"\nLowest penalties: {event.winner_name} ({winner_points} points)")
        return

    if isinstance(event, RunSessionEnded):
        print(f"\n{'#' * 60}")
        print("  RUN OVER")
        print(f"  Rounds: {event.rounds_survived} | Gold: {event.total_gold}")
        print(f"  Relics: {event.relic_count} | Reason: {event.end_reason}")
        print(f"{'#' * 60}")
        print(f"\n  {render_run_hook()}\n")
        return
