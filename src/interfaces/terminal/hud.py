from __future__ import annotations

from dataclasses import dataclass, field

from core.heat import calculate_heat
from core.player import Player
from core.relics import RunState
from core.resilience import RESILIENCE_LIMIT
from core.run_session import RUN_PLAYER_NAME
from core.table_events import TABLE_EVENT_NAMES, TableEventId


@dataclass
class TerminalHudState:
    """État affiché par le HUD terminal — synchronisé via les GameEvent."""

    run_state: RunState
    players: list[Player] = field(default_factory=list)
    round_index: int = 0
    resilience: int = 0
    resilience_limit: int = RESILIENCE_LIMIT
    active_table_events: set[str] = field(default_factory=set)
    chelem_alert_active: bool = False
    hook_shown: bool = False

    def run_player(self) -> Player | None:
        for player in self.players:
            if player.name == RUN_PLAYER_NAME or player.is_human:
                return player
        return None

    def heat(self) -> int:
        player = self.run_player()
        if player is None:
            return 0
        return calculate_heat(player)

    def relic_labels(self) -> str:
        from core.relics import RELIC_NAMES

        if not self.run_state.relics:
            return "(none)"
        return ", ".join(RELIC_NAMES[relic] for relic in self.run_state.relics)

    def pressure_labels(self) -> list[str]:
        labels: list[str] = []
        player = self.run_player()

        for event_id in self.active_table_events:
            try:
                labels.append(TABLE_EVENT_NAMES[TableEventId(event_id)].upper())
            except ValueError:
                labels.append(event_id.upper())

        if player is not None and player.queen_marked:
            labels.append("QUEEN MARKED")

        if player is not None and player.targeting_pressure > 0:
            labels.append(f"HUNGER x{player.targeting_pressure}")

        if self.chelem_alert_active:
            labels.append("CHELEM ALERT")

        return labels


def render_run_hook() -> str:
    return 'The table learns to hate you.'


def render_hud(state: TerminalHudState, *, compact: bool = False) -> str:
    """Construit le HUD ASCII — dramatic mais lisible."""
    heat = state.heat()
    pressure = state.pressure_labels()
    pressure_text = " | ".join(pressure) if pressure else "none"

    if compact:
        return (
            f"[R {state.resilience}/{state.resilience_limit} | "
            f"Gold {state.run_state.gold} | Heat {heat} | {pressure_text}]"
        )

    lines = [
        "+" + "-" * 58 + "+",
        f"| {'RUN STATUS':<56} |",
        f"| Resilience: {state.resilience}/{state.resilience_limit}  "
        f"Gold: {state.run_state.gold:<8} |",
        f"| Heat: {heat:<6} Relics: {state.relic_labels():<33} |",
        f"| Round: {state.round_index:<4} Pressure: {pressure_text:<33} |",
        "+" + "-" * 58 + "+",
    ]
    return "\n".join(lines)


def render_pressure_banner(event_id: str, message: str) -> str:
    try:
        title = TABLE_EVENT_NAMES[TableEventId(event_id)]
    except ValueError:
        title = event_id

    border = "!" * 60
    return f"\n{border}\n  TABLE EVENT: {title}\n  {message}\n{border}\n"


def render_chelem_banner(message: str) -> str:
    return f"\n{'*' * 60}\n  CHELEM ALERT\n  {message}\n{'*' * 60}\n"


def render_queen_marked_banner() -> str:
    return (
        "\n>>> COLD EYES: The Queen of Spades is suspected in your hand <<<\n"
        ">>> Paranoia rises. The table watches. <<<\n"
    )
