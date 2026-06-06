from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

import pytest

from core.card import Card, Rank, Suit
from core.game_state import (
    BloodPactTriggered,
    CardPlayed,
    ChelemAlertRaised,
    RelicEffectTriggered,
    ResilienceUpdated,
    RoundEnded,
    RoundGoldAwarded,
    RoundStarted,
    RunSessionEnded,
    ScoreboardUpdated,
    ShopChoiceMade,
    ShopPhaseOption,
    ShopPhaseStarted,
    TableEventTriggered,
    TrickResolved,
    TrickStarted,
)
from core.trick import TrickPlay
from core.player import Player
from interfaces.event_serialization import serialize_card, serialize_game_event
from interfaces.godot_bridge import GodotBridge

PROJECT_SRC = Path(__file__).resolve().parents[1] / "src"
GODOT_DIR = Path(__file__).resolve().parents[1] / "godot"
CREATE_NO_WINDOW = 0x08000000


def pick_python_executable(lines: list[str]) -> str:
    """Mirrors godot/scripts/main.gd _resolve_python_executable (Windows PATH)."""
    for line in lines:
        trimmed = line.strip()
        if not trimmed:
            continue
        if "WindowsApps" in trimmed:
            continue
        return trimmed
    return ""


def test_launch_bridge_scripts_exist():
    assert (GODOT_DIR / "launch_bridge.ps1").is_file()
    assert (GODOT_DIR / "launch_bridge.bat").is_file()


def test_pick_python_executable_skips_windows_apps_shim():
    lines = [
        r"C:\Users\dev\AppData\Local\Microsoft\WindowsApps\python.exe",
        r"C:\Python312\python.exe",
    ]
    assert pick_python_executable(lines) == r"C:\Python312\python.exe"


def test_launch_bridge_bat_starts_tcp_server():
    import os
    import socket
    import time

    bat = GODOT_DIR / "launch_bridge.bat"
    comspec = os.environ.get("ComSpec", r"C:\Windows\System32\cmd.exe")
    proc = subprocess.Popen(
        [comspec, "/d", "/c", str(bat)],
        creationflags=CREATE_NO_WINDOW,
    )
    try:
        deadline = time.time() + 8
        ready = False
        while time.time() < deadline:
            if proc.poll() is not None:
                break
            try:
                sock = socket.create_connection(("127.0.0.1", 8765), timeout=0.2)
                sock.close()
                ready = True
                break
            except OSError:
                time.sleep(0.1)
        assert ready, "bridge did not listen on 8765 after launch_bridge.bat"
    finally:
        proc.terminate()
        proc.communicate(timeout=5)


def test_serialize_card_shape():
    card = Card(Suit.HEARTS, Rank.ACE)
    payload = serialize_card(card)
    assert payload == {"suit": "H", "rank": "A", "label": "AH"}


def test_serialize_round_ended_includes_winner_quote():
    from core.ai import Personality
    from core.player import Player
    from core.personality_profiles import get_victory_quote_for_player

    winner = Player("Accountant", personality=Personality.ACCOUNTANT)
    payload = serialize_game_event(
        RoundEnded(
            penalties={"Accountant": 0, "RunPlayer": 8},
            winner_name=winner.name,
            gold=5,
            winner_quote=get_victory_quote_for_player(winner),
        )
    )
    assert payload["type"] == "RoundEnded"
    assert payload["winner_name"] == "Accountant"
    assert payload["winner_quote"] == "Les chiffres ne mentent pas. Vous autres, vous payez."
    assert payload["penalty_entries"] == [
        {"player_name": "Accountant", "penalty_points": 0},
        {"player_name": "RunPlayer", "penalty_points": 8},
    ]


@pytest.mark.parametrize(
    ("event", "expected_type", "required_keys"),
    [
        (TrickStarted(trick_number=1), "TrickStarted", {"trick_number"}),
        (
            CardPlayed("RunPlayer", Card(Suit.CLUBS, Rank.SIX), True),
            "CardPlayed",
            {"player_name", "card", "is_human"},
        ),
        (
            BloodPactTriggered(2, 4, 10),
            "BloodPactTriggered",
            {"penalty_points", "gold_gained", "total_gold"},
        ),
        (
            ChelemAlertRaised("CHELEM ALERT: RunPlayer is hunting the table."),
            "ChelemAlertRaised",
            {"message"},
        ),
        (
            TrickResolved(
                "RunPlayer",
                3,
                (TrickPlay(Player("RunPlayer"), Card(Suit.HEARTS, Rank.SIX)),),
            ),
            "TrickResolved",
            {"winner_name", "penalty_points", "plays"},
        ),
        (
            ScoreboardUpdated((("RunPlayer", 2),), 15),
            "ScoreboardUpdated",
            {"penalties", "gold"},
        ),
        (
            ResilienceUpdated(5, 5, 20),
            "ResilienceUpdated",
            {"round_penalties", "resilience_gain", "resilience_total"},
        ),
        (
            RoundGoldAwarded(3, 18),
            "RoundGoldAwarded",
            {"amount", "total_gold"},
        ),
        (
            RelicEffectTriggered("Velvet Ledger", "+2 Or (manche propre)", 2, 20),
            "RelicEffectTriggered",
            {"relic_name", "message", "gold_gained", "total_gold"},
        ),
        (
            RoundStarted(1, 0, 50, 0, (), ()),
            "RoundStarted",
            {"round_index", "resilience_total", "resilience_limit", "gold", "relic_names"},
        ),
        (
            ShopPhaseStarted(
                1,
                (
                    ShopPhaseOption(
                        display_name="Blood Pact",
                        item_type="relic",
                        item_id="blood_pact",
                    ),
                ),
                10,
            ),
            "ShopPhaseStarted",
            {"round_index", "options", "cost"},
        ),
        (
            TableEventTriggered("cold_eyes", "RunPlayer", "Cold eyes mark you."),
            "TableEventTriggered",
            {
                "event_id",
                "content_id",
                "target_player",
                "message",
                "title",
                "name_key",
                "art_key",
            },
        ),
        (
            RunSessionEnded(5, 40, 80, 2, "resilience_limit"),
            "RunSessionEnded",
            {"rounds_survived", "final_resilience", "total_gold", "end_reason"},
        ),
        (
            RoundEnded(
                penalties={"RunPlayer": 2, "Accountant": 5},
                winner_name="RunPlayer",
                gold=12,
                winner_quote="La Reine règne. Encore.",
            ),
            "RoundEnded",
            {"penalties", "penalty_entries", "winner_name", "winner_quote", "gold"},
        ),
    ],
)
def test_serialize_game_event_shapes(event, expected_type, required_keys):
    payload = serialize_game_event(event)
    assert payload["type"] == expected_type
    for key in required_keys:
        assert key in payload
    assert json.dumps(payload)


def test_bridge_emits_hud_snapshot_after_round_started():
    import json
    from io import StringIO

    from interfaces.godot_bridge import GodotBridge

    output = StringIO()
    bridge = GodotBridge(output_stream=output)

    players = [
        Player("RunPlayer", is_human=True),
        Player("Accountant"),
        Player("Butcher"),
        Player("Widow"),
    ]
    bridge._players = players

    from core.game_state import RoundStarted

    bridge.emit_game_event(
        RoundStarted(
            round_index=1,
            resilience_total=0,
            resilience_limit=50,
            gold=3,
            relic_names=(),
            active_table_events=(),
        )
    )

    lines = [json.loads(line) for line in output.getvalue().splitlines() if line.strip()]
    types = [line["type"] for line in lines]
    assert "RoundStarted" in types
    assert "HudSnapshot" in types
    hud = next(line for line in lines if line["type"] == "HudSnapshot")
    assert hud["resilience"] == 0
    assert hud["gold"] == 3


def test_bridge_emits_hud_snapshot_after_shop_purchase():
    from io import StringIO

    from core.game_state import RoundStarted, ShopChoiceMade
    from core.player import Player
    from interfaces.godot_bridge import GodotBridge

    output = StringIO()
    bridge = GodotBridge(output_stream=output)
    bridge._players = [
        Player("RunPlayer", is_human=True),
        Player("Accountant"),
        Player("Butcher"),
        Player("Widow"),
    ]

    bridge.emit_game_event(
        RoundStarted(
            round_index=1,
            resilience_total=0,
            resilience_limit=50,
            gold=10,
            relic_names=(),
            active_table_events=(),
        )
    )
    bridge.emit_game_event(
        ShopChoiceMade(choice=1, relic_name="Blood Pact", gold_remaining=5)
    )

    lines = [json.loads(line) for line in output.getvalue().splitlines() if line.strip()]
    hud_snapshots = [line for line in lines if line["type"] == "HudSnapshot"]
    assert len(hud_snapshots) >= 2
    hud = hud_snapshots[-1]
    assert hud["gold"] == 5
    assert "Blood Pact" in hud["relics"]
    assert any(detail["name"] == "Blood Pact" for detail in hud["relic_details"])
    assert any(detail["description"] for detail in hud["relic_details"])


def test_bridge_shop_chooser_rejects_insufficient_gold():
    from io import StringIO

    from core.relics import RelicId, RunState
    from core.shop import ShopOffer, ShopOfferItem

    output = StringIO()
    bridge = GodotBridge(output_stream=output)
    bridge._players = [Player("RunPlayer", is_human=True)]
    offer = ShopOffer(
        options=(
            ShopOfferItem("relic", RelicId.BLOOD_PACT.value),
            ShopOfferItem("relic", RelicId.THICK_SKIN.value),
        ),
        cost=10,
    )
    run_state = RunState(gold=5)

    bridge._action_queue.put({"type": "choose_shop_option", "option": 1})
    bridge._action_queue.put({"type": "skip_shop"})

    choice = bridge.shop_chooser(offer, run_state, 1)
    assert choice == 0

    lines = [json.loads(line) for line in output.getvalue().splitlines() if line.strip()]
    types = [line["type"] for line in lines]
    assert types[0] == "InputRequired"
    assert "ShopRejected" in types
    rejected = next(line for line in lines if line["type"] == "ShopRejected")
    assert rejected["gold"] == 5
    assert rejected["cost"] == 10


def test_bridge_shop_skip_does_not_add_relic():
    from io import StringIO

    from core.game_state import ShopChoiceMade
    from core.player import Player
    from interfaces.godot_bridge import GodotBridge

    output = StringIO()
    bridge = GodotBridge(output_stream=output)
    bridge._players = [Player("RunPlayer", is_human=True)]
    bridge._gold = 10

    bridge.emit_game_event(ShopChoiceMade(choice=0, relic_name=None, gold_remaining=10))

    lines = [json.loads(line) for line in output.getvalue().splitlines() if line.strip()]
    hud = next(line for line in lines if line["type"] == "HudSnapshot")
    assert hud["relics"] == []
    assert hud["gold"] == 10


def test_bridge_emits_ready_on_startup():
    process = subprocess.Popen(
        [sys.executable, "-m", "interfaces.godot_bridge"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        cwd=str(PROJECT_SRC),
    )
    try:
        first_line = process.stdout.readline().strip()
        payload = json.loads(first_line)
        assert payload["type"] == "BridgeReady"
        assert payload["version"] == 2
        assert "trick_table" in payload.get("capabilities", [])
        assert "start_run" in payload["actions"]

        process.stdin.write(json.dumps({"type": "quit"}) + "\n")
        process.stdin.flush()
        quit_line = process.stdout.readline().strip()
        quit_payload = json.loads(quit_line)
        assert quit_payload["type"] == "BridgeQuit"
    finally:
        process.communicate(timeout=5)


def test_bridge_exits_when_stdin_closes():
    process = subprocess.Popen(
        [sys.executable, "-m", "interfaces.godot_bridge"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        cwd=str(PROJECT_SRC),
    )
    try:
        first_line = process.stdout.readline().strip()
        payload = json.loads(first_line)
        assert payload["type"] == "BridgeReady"

        process.stdin.close()
        quit_line = process.stdout.readline().strip()
        quit_payload = json.loads(quit_line)
        assert quit_payload["type"] == "BridgeQuit"
    finally:
        process.communicate(timeout=5)


class _BrokenOutput:
    def write(self, _data: str) -> None:
        raise BrokenPipeError("broken pipe")

    def flush(self) -> None:
        raise BrokenPipeError("broken pipe")


def test_write_event_survives_broken_pipe():
    bridge = GodotBridge(output_stream=_BrokenOutput())
    assert bridge.write_event({"type": "Test"}) is False
    assert bridge._connection_lost is True
    assert bridge.write_event({"type": "Test"}) is False


def test_wait_for_action_discards_stale_actions():
    bridge = GodotBridge()
    bridge._action_queue.put({"type": "play_card", "index": 1})
    bridge._action_queue.put({"type": "skip_shop"})

    action = bridge.wait_for_action({"choose_shop_option", "skip_shop"})
    assert action["type"] == "skip_shop"


def test_tcp_idle_connection_stays_open():
    import socket
    import subprocess
    import time

    port = 8773
    server = subprocess.Popen(
        [sys.executable, "-m", "interfaces.godot_bridge_tcp", "--port", str(port)],
        cwd=str(PROJECT_SRC),
        stderr=subprocess.PIPE,
    )
    try:
        time.sleep(0.5)
        sock = socket.create_connection(("127.0.0.1", port), timeout=5)
        file = sock.makefile("r", encoding="utf-8", newline="\n")
        payload = json.loads(file.readline())
        assert payload["type"] == "BridgeReady"

        time.sleep(12)
        assert server.poll() is None, "bridge process exited during idle connection"
        sock.sendall(b'{"type":"quit"}\n')
        quit_payload = json.loads(file.readline())
        assert quit_payload["type"] == "BridgeQuit"
        sock.close()
        time.sleep(0.3)
        assert server.poll() is None, "bridge process crashed after idle quit"
    finally:
        server.terminate()
        server.communicate(timeout=5)


def test_tcp_start_run_emits_trick_and_hud_events():
    import socket
    import subprocess
    import threading
    import time

    port = 8772
    server = subprocess.Popen(
        [sys.executable, "-m", "interfaces.godot_bridge_tcp", "--port", str(port)],
        cwd=str(PROJECT_SRC),
        stderr=subprocess.PIPE,
    )
    try:
        time.sleep(0.5)
        sock = socket.create_connection(("127.0.0.1", port), timeout=5)
        events: list[dict] = []

        def reader() -> None:
            file = sock.makefile("r", encoding="utf-8", newline="\n")
            try:
                for line in file:
                    events.append(json.loads(line))
            except OSError:
                pass

        threading.Thread(target=reader, daemon=True).start()

        deadline = time.time() + 5
        while time.time() < deadline and not events:
            time.sleep(0.05)
        assert events and events[0]["type"] == "BridgeReady"
        assert events[0].get("version") == 2
        assert "trick_table" in events[0].get("capabilities", [])

        def send(action: dict) -> None:
            sock.sendall((json.dumps(action) + "\n").encode("utf-8"))

        send({"type": "start_run", "seed": 99008})

        saw_trick_started = False
        saw_card_played = False
        saw_hud = False
        deadline = time.time() + 20
        while time.time() < deadline and not (
            saw_trick_started and saw_card_played and saw_hud
        ):
            for event in list(events):
                event_type = event.get("type")
                if event_type == "TrickStarted":
                    saw_trick_started = True
                elif event_type == "CardPlayed":
                    saw_card_played = True
                elif event_type == "HudSnapshot":
                    saw_hud = True
                elif event_type == "InputRequired" and event.get("input") == "play_card":
                    send({"type": "play_card", "index": event["legal_cards"][0]["index"]})
            time.sleep(0.02)

        assert saw_trick_started, "TrickStarted never emitted over TCP"
        assert saw_card_played, "CardPlayed never emitted over TCP"
        assert saw_hud, "HudSnapshot never emitted over TCP"

        send({"type": "quit"})
        sock.close()
    finally:
        server.terminate()
        server.communicate(timeout=5)


def test_tcp_server_survives_client_disconnect():
    import socket
    import threading
    import time

    port = 8771
    server = subprocess.Popen(
        [sys.executable, "-m", "interfaces.godot_bridge_tcp", "--port", str(port)],
        cwd=str(PROJECT_SRC),
        stderr=subprocess.PIPE,
    )
    try:
        time.sleep(0.5)
        sock = socket.create_connection(("127.0.0.1", port), timeout=5)
        events: list[dict] = []

        def reader() -> None:
            file = sock.makefile("r", encoding="utf-8", newline="\n")
            try:
                for line in file:
                    events.append(json.loads(line))
            except OSError:
                pass

        threading.Thread(target=reader, daemon=True).start()

        deadline = time.time() + 20
        while time.time() < deadline and not events:
            time.sleep(0.05)
        assert events and events[0]["type"] == "BridgeReady"

        def send(action: dict) -> None:
            sock.sendall((json.dumps(action) + "\n").encode("utf-8"))

        send({"type": "start_run", "seed": 42})
        shop_seen = False
        for _ in range(4000):
            time.sleep(0.005)
            for event in list(events):
                if event.get("type") != "InputRequired":
                    continue
                if event.get("input") == "play_card":
                    send({"type": "play_card", "index": event["legal_cards"][0]["index"]})
                    send({"type": "play_card", "index": event["legal_cards"][0]["index"]})
                elif event.get("input") == "shop" and not shop_seen:
                    shop_seen = True
                    break
            if shop_seen:
                break

        assert shop_seen, "shop InputRequired never arrived"
        sock.shutdown(socket.SHUT_RDWR)
        sock.close()
        time.sleep(0.5)
        assert server.poll() is None, "bridge process crashed after client disconnect"

        sock2 = socket.create_connection(("127.0.0.1", port), timeout=5)
        file2 = sock2.makefile("r", encoding="utf-8", newline="\n")
        assert json.loads(file2.readline())["type"] == "BridgeReady"
        sock2.close()
    finally:
        server.terminate()
        server.communicate(timeout=5)
