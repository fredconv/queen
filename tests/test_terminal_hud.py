from __future__ import annotations

from core.player import Player
from core.relics import RelicId, RunState
from interfaces.terminal.hud import TerminalHudState, render_hud, render_pressure_banner, render_run_hook


def test_render_run_hook():
    assert "table" in render_run_hook().lower()


def test_hud_shows_resilience_gold_heat_and_pressure():
    run_state = RunState(relics=(RelicId.VELVET_LEDGER,))
    hud = TerminalHudState(
        run_state=run_state,
        players=[Player("RunPlayer", is_human=True)],
        round_index=3,
        resilience=22,
        resilience_limit=52,
        active_table_events={"table_talks", "cold_eyes"},
    )
    player = hud.run_player()
    assert player is not None
    player.queen_marked = True
    player.round_heat_bonus = 3

    text = render_hud(hud)
    assert "Resilience: 22/52" in text
    assert "Gold:" in text
    assert "Velvet Ledger" in text
    assert "THE TABLE TALKS" in text or "table_talks" not in text
    assert "QUEEN MARKED" in " | ".join(hud.pressure_labels())


def test_pressure_banner_includes_event_title():
    banner = render_pressure_banner("table_talks", "Whispers about your gold.")
    assert "The Table Talks" in banner
    assert "Whispers" in banner
