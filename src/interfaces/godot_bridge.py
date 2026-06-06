from __future__ import annotations

import json
import queue
import random
import sys
import threading
from collections.abc import Callable
from typing import Any

from core.card import sort_cards
from core.game_state import CardChooser
from core.heat import calculate_heat
from core.player import Player
from core.relics import RunState
from core.run_modifiers import run_modifier_display
from core.run_session import RUN_PLAYER_NAME, play_run_session
from core.shop import SHOP_RELIC_COST, ShopOffer, compute_shop_cost
from core.trick import get_legal_plays
from interfaces.event_serialization import (
    serialize_card,
    serialize_game_event,
    serialize_opponent_detail,
    serialize_run_session_result,
)
from interfaces.terminal.input_helpers import parse_card_choice

BRIDGE_VERSION = 2
BRIDGE_CAPABILITIES = (
    "trick_table",
    "hud_snapshot",
    "hidden_cards",
    "relic_tooltips",
    "opponent_details",
)
SUPPORTED_ACTIONS = frozenset(
    {
        "start_run",
        "play_card",
        "choose_shop_option",
        "skip_shop",
        "choose_run_modifier_option",
        "skip_run_modifier",
        "quit",
    }
)


class BridgeQuit(Exception):
    """Arrêt demandé par le client Godot."""

    def __str__(self) -> str:
        return "client_quit"


class GodotBridge:
    """Pont JSON lines entre Godot et le moteur headless."""

    def __init__(
        self,
        output_stream: Any | None = None,
        input_stream: Any | None = None,
    ) -> None:
        self._output_stream = output_stream or sys.stdout
        self._input_stream = input_stream
        self._action_queue: queue.Queue[dict[str, Any]] = queue.Queue()
        self._quit_requested = False
        self._players: list[Player] | None = None
        self._gold: int = 0
        self._relics: list[str] = []
        self._augments: list[str] = []
        self._resilience_limit: int = 50
        self._resilience_total: int = 0
        self._connection_lost = False
        self._input_closed = False

    def write_event(self, payload: dict[str, Any]) -> bool:
        if self._connection_lost:
            return False
        try:
            self._output_stream.write(json.dumps(payload, ensure_ascii=False) + "\n")
            self._output_stream.flush()
            return True
        except OSError as error:
            self._connection_lost = True
            self.log_stderr(f"Bridge output closed: {error}")
            return False

    def write_error(self, message: str, code: str = "bridge_error") -> None:
        self.write_event({"type": "BridgeError", "code": code, "message": message})

    def log_stderr(self, message: str) -> None:
        print(message, file=sys.stderr)

    def start_stdin_reader(self) -> None:
        thread = threading.Thread(target=self._stdin_loop, daemon=True)
        thread.start()

    def _stdin_loop(self) -> None:
        input_stream = self._input_stream or sys.stdin
        try:
            for line in input_stream:
                raw = line.strip()
                if not raw:
                    continue
                try:
                    action = json.loads(raw)
                except json.JSONDecodeError as error:
                    self.write_error(f"Invalid JSON: {error}", code="invalid_json")
                    continue
                if not isinstance(action, dict) or "type" not in action:
                    self.write_error("Action must be a JSON object with a type field.", code="invalid_action")
                    continue
                self._action_queue.put(action)
        except OSError:
            pass
        finally:
            self._action_queue.put({"type": "__connection_closed__"})

    def wait_for_action(self, allowed: set[str]) -> dict[str, Any]:
        while True:
            action = self._action_queue.get()
            action_type = action.get("type")
            if action_type == "__connection_closed__":
                self._input_closed = True
                raise BridgeQuit()
            if action_type == "quit":
                self._quit_requested = True
                raise BridgeQuit()
            if action_type not in allowed:
                # Stale actions (e.g. double card clicks) must not spam errors or block shop.
                self.log_stderr(
                    f"Discarding stale action '{action_type}' "
                    f"(expected one of {sorted(allowed)})."
                )
                continue
            return action

    def emit_game_event(self, event) -> None:
        if not self.write_event(serialize_game_event(event)):
            raise BridgeQuit()
        self._maybe_emit_hud_snapshot(event)

    def _maybe_emit_hud_snapshot(self, event) -> None:
        from core.game_state import (
            ResilienceUpdated,
            RoundStarted,
            ScoreboardUpdated,
            ShopChoiceMade,
        )

        if isinstance(event, RoundStarted):
            self._resilience_total = event.resilience_total
            self._resilience_limit = event.resilience_limit
            self._gold = event.gold
            self._relics = list(event.relic_names)
            self._augments = list(event.augment_ids)

        if isinstance(event, ResilienceUpdated):
            self._resilience_total = event.resilience_total

        if isinstance(event, ScoreboardUpdated) and event.gold is not None:
            self._gold = event.gold

        if isinstance(event, ShopChoiceMade):
            self._gold = event.gold_remaining
            if event.relic_name is not None and event.relic_name not in self._relics:
                self._relics = list(self._relics) + [event.relic_name]
            if event.augment_id is not None and event.augment_id not in self._augments:
                self._augments = list(self._augments) + [event.augment_id]

        if isinstance(event, (RoundStarted, ScoreboardUpdated, ResilienceUpdated, ShopChoiceMade)):
            player = self._run_player()
            if player is None:
                return
            if not self.write_event(
                {
                    "type": "HudSnapshot",
                    "resilience": self._resilience_total,
                    "resilience_limit": self._resilience_limit,
                    "gold": self._gold,
                    "heat": calculate_heat(player),
                    # "relics" reste la liste de noms (rétrocompat) ; "relic_details"
                    # ajoute la description pour les tooltips des reliques possédées.
                    "relics": self._relics,
                    "relic_details": self._relic_details(),
                    "augment_ids": self._augments,
                    "augment_count": len(self._augments),
                    "queen_marked": player.queen_marked,
                    "targeting_pressure": player.targeting_pressure,
                    "chelem_alert_active": player.chelem_alert_shown,
                    "round_heat_bonus": player.round_heat_bonus,
                    # Détail par joueur (profil statique + stats live) pour le
                    # popup "carte de personnage" côté Godot.
                    "players_detail": self._players_detail(),
                }
            ):
                raise BridgeQuit()

    def _players_detail(self) -> list[dict]:
        if not self._players:
            return []
        return [serialize_opponent_detail(player) for player in self._players]

    def _relic_details(self) -> list[dict[str, str]]:
        from core.relics import RELIC_DESCRIPTION_BY_NAME

        return [
            {"name": name, "description": RELIC_DESCRIPTION_BY_NAME.get(name, "")}
            for name in self._relics
        ]

    def _run_player(self) -> Player | None:
        if not self._players:
            return None
        for player in self._players:
            if player.name == RUN_PLAYER_NAME or player.is_human:
                return player
        return None

    def make_card_chooser(self) -> CardChooser:
        def choose(player: Player, state) -> Any:
            legal = sort_cards(get_legal_plays(player.hand, state.led_suit))
            hand = sort_cards(player.hand)
            self.write_event(
                {
                    "type": "InputRequired",
                    "input": "play_card",
                    "hand": [
                        {"index": index, **serialize_card(card), "hidden": player.is_hidden(card)}
                        for index, card in enumerate(hand, start=1)
                    ],
                    "legal_indices": list(range(1, len(legal) + 1)),
                    "legal_cards": [
                        {"index": index, **serialize_card(card), "hidden": player.is_hidden(card)}
                        for index, card in enumerate(legal, start=1)
                    ],
                }
            )
            action = self.wait_for_action({"play_card"})
            card, error = parse_card_choice(str(action.get("index", "")), legal)
            if card is None:
                raise ValueError(error or "Invalid play_card action.")
            return card

        return choose

    def make_run_factory(self) -> Callable:
        card_chooser = self.make_card_chooser()

        def build_round_choosers(
            players: list[Player],
            _round_index: int,
            _rng: random.Random,
        ) -> list[CardChooser]:
            from core.hidden import assign_hidden_cards
            from core.metrics import RoundMetricsCollector
            from core.run import build_ai_choosers

            self._players = players
            # Visual-only face-down cards for the human player, deterministic per round seed.
            for player in players:
                if player.is_human:
                    assign_hidden_cards(player, _rng)
            metrics = RoundMetricsCollector.for_players(players)
            ai_choosers = build_ai_choosers(players, metrics.heat_tracker)
            return [
                card_chooser if player.is_human else ai_choosers[index]
                for index, player in enumerate(players)
            ]

        return build_round_choosers

    def shop_chooser(self, offer: ShopOffer, run_state: RunState, round_index: int) -> int:
        cost = compute_shop_cost(run_state, SHOP_RELIC_COST)
        from core.shop import shop_item_display

        self.write_event(
            {
                "type": "InputRequired",
                "input": "shop",
                "round_index": round_index,
                "options": [
                    {
                        "index": index,
                        "item_type": item.item_type,
                        "item_id": item.item_id,
                        "relic_id": item.item_id if item.item_type == "relic" else None,
                        "name": shop_item_display(item)[0],
                        "description": shop_item_display(item)[1],
                    }
                    for index, item in enumerate(offer.options, start=1)
                ],
                "cost": cost,
                "gold": run_state.gold,
            }
        )
        while True:
            action = self.wait_for_action({"choose_shop_option", "skip_shop"})
            if action["type"] == "skip_shop":
                return 0
            option = action.get("option")
            if not isinstance(option, int):
                raise ValueError("choose_shop_option requires integer field 'option'.")
            if run_state.gold >= cost:
                return option
            self.write_event(
                {
                    "type": "ShopRejected",
                    "reason": "insufficient_gold",
                    "gold": run_state.gold,
                    "cost": cost,
                    "message": (
                        f"Pas assez d'or (tu as {run_state.gold}, il faut {cost})."
                    ),
                }
            )

    def run_modifier_chooser(
        self,
        modifier_ids: tuple[str, ...],
        run_state: RunState,
        round_index: int,
    ) -> int:
        self.write_event(
            {
                "type": "InputRequired",
                "input": "run_modifier",
                "round_index": round_index,
                "options": [
                    {
                        "index": index,
                        "modifier_id": modifier_id,
                        "name": run_modifier_display(modifier_id)[0],
                        "description": run_modifier_display(modifier_id)[1],
                    }
                    for index, modifier_id in enumerate(modifier_ids, start=1)
                ],
            }
        )
        while True:
            action = self.wait_for_action(
                {"choose_run_modifier_option", "skip_run_modifier"}
            )
            if action["type"] == "skip_run_modifier":
                return 0
            option = action.get("option")
            if isinstance(option, int) and 1 <= option <= len(modifier_ids):
                return option
            raise ValueError(
                "choose_run_modifier_option requires integer field 'option' (1-3)."
            )

    def run_session(self, seed: int, debug_starting_gold: int | None = None) -> None:
        self._quit_requested = False
        self._players = None
        self._gold = 0
        self._relics = []
        self._augments = []
        payload: dict = {"type": "RunStarting", "seed": seed}
        if debug_starting_gold is not None and debug_starting_gold > 0:
            payload["debug_starting_gold"] = debug_starting_gold
        self.write_event(payload)

        try:
            result = play_run_session(
                base_seed=seed,
                build_round_choosers=self.make_run_factory(),
                shop_chooser=self.shop_chooser,
                run_modifier_chooser=self.run_modifier_chooser,
                event_sink=self.emit_game_event,
                debug_starting_gold=debug_starting_gold,
            )
        except BridgeQuit:
            return
        except Exception as error:
            self.write_error(str(error), code="run_failed")
            self.log_stderr(f"Run failed: {error}")
            return

        if not result.completed and result.crash_error == "client_quit":
            self.write_event({"type": "BridgeQuit", "message": "Run cancelled by client."})
            return

        self.write_event(serialize_run_session_result(result))

    def serve_forever(self) -> None:
        self.write_event(
            {
                "type": "BridgeReady",
                "version": BRIDGE_VERSION,
                "capabilities": list(BRIDGE_CAPABILITIES),
                "actions": sorted(SUPPORTED_ACTIONS),
            }
        )
        self.start_stdin_reader()

        while not self._quit_requested:
            try:
                action = self.wait_for_action({"start_run", "quit"})
            except BridgeQuit:
                self.write_event({"type": "BridgeQuit", "message": "Goodbye."})
                break

            if action["type"] == "quit":
                self.write_event({"type": "BridgeQuit", "message": "Goodbye."})
                break

            seed = action.get("seed")
            if seed is not None and not isinstance(seed, int):
                self.write_error("start_run seed must be an integer.", code="invalid_seed")
                continue
            run_seed = seed if isinstance(seed, int) else random.randint(0, 999_999)
            debug_gold = action.get("debug_starting_gold")
            debug_override: int | None = None
            if isinstance(debug_gold, int) and debug_gold > 0:
                debug_override = debug_gold
            try:
                self.run_session(run_seed, debug_starting_gold=debug_override)
            except BridgeQuit:
                break
            if self._connection_lost or self._input_closed:
                break


def main() -> None:
    GodotBridge().serve_forever()


if __name__ == "__main__":
    main()
