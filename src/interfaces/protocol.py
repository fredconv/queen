"""
Contrat entre le moteur headless (core/) et toutes les interfaces de jeu.

Terminal aujourd'hui, Godot demain — même protocole :

IN  (interface -> core):
  - CardChooser(player, TrickState) -> Card
  - ShopChooser(ShopOffer, RunState, round_index) -> int

OUT (core -> interface):
  - GameEvent stream (voir core.game_state.GameEvent)

Transition Godot recommandée:
  1. Phase A — subprocess JSON lines via `python -m interfaces.godot_bridge`
     Godot lit stdout (events), écrit stdin (actions).
  2. Phase B — GDExtension / python4godot (plus tard).
  3. Phase C — port sélectif GDScript (plus tard).

Actions stdin (une ligne JSON par action):
  - {"type":"start_run","seed":42}
  - {"type":"play_card","index":1}
  - {"type":"choose_shop_option","option":1}
  - {"type":"skip_shop"}
  - {"type":"choose_run_modifier_option","option":1}
  - {"type":"skip_run_modifier"}
  - {"type":"quit"}

Events stdout: GameEvent sérialisés + InputRequired + HudSnapshot + BridgeReady.

Règle d'or : ne jamais importer Godot dans core/.
"""

from __future__ import annotations

from collections.abc import Callable

from core.game_state import CardChooser, GameEvent
from core.run import EventSink
from core.run_session import ShopChooser

__all__ = [
    "CardChooser",
    "EventSink",
    "GameEvent",
    "ShopChooser",
]
