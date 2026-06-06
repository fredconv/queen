from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass, field

from core.card import Card
from core.metrics import PlayerRoundMetrics
from core.player import Player
from core.trick import TrickPlay, TrickState

CardChooser = Callable[[Player, TrickState], Card]


@dataclass
class RoundResult:
    seed: int = 0
    penalties: dict[str, int] = field(default_factory=dict)
    gold: int = 0
    winner_name: str | None = None
    chelem_alerts: list[str] = field(default_factory=list)
    player_metrics: dict[str, PlayerRoundMetrics] = field(default_factory=dict)
    butcher_heat_dumps: int = 0
    widow_heat_punish: int = 0
    active_table_events: tuple[str, ...] = ()
    hunger_triggers: int = 0
    completed: bool = True
    crash_error: str | None = None


@dataclass(frozen=True)
class TrickStarted:
    trick_number: int


@dataclass(frozen=True)
class CardPlayed:
    player_name: str
    card: Card
    is_human: bool


@dataclass(frozen=True)
class TrickResolved:
    winner_name: str
    penalty_points: int
    plays: tuple[TrickPlay, ...]


@dataclass(frozen=True)
class ChelemAlertRaised:
    message: str


@dataclass(frozen=True)
class BloodPactTriggered:
    penalty_points: int
    gold_gained: int
    total_gold: int


@dataclass(frozen=True)
class AugmentEffectTriggered:
    """Feedback visuel : un augment vient de produire un effet."""

    augment_id: str
    effect_id: str
    gold_gained: int = 0
    total_gold: int | None = None


@dataclass(frozen=True)
class RelicEffectTriggered:
    """Feedback visuel : une relique vient de produire un effet."""

    relic_name: str
    message: str
    gold_gained: int = 0
    total_gold: int | None = None


@dataclass(frozen=True)
class ScoreboardUpdated:
    penalties: tuple[tuple[str, int], ...]
    gold: int | None


@dataclass(frozen=True)
class RoundEnded:
    penalties: dict[str, int]
    winner_name: str
    gold: int
    winner_quote: str = ""


@dataclass(frozen=True)
class ResilienceUpdated:
    round_penalties: int
    resilience_gain: int
    resilience_total: int


@dataclass(frozen=True)
class RoundGoldAwarded:
    amount: int
    total_gold: int
    base_gold: int = 0
    placement_bonus: int = 0
    mastery_bonus: int = 0


@dataclass(frozen=True)
class ShopPhaseOption:
    display_name: str
    item_type: str
    item_id: str
    description: str = ""


@dataclass(frozen=True)
class ShopPhaseStarted:
    round_index: int
    options: tuple[ShopPhaseOption, ...]
    cost: int


@dataclass(frozen=True)
class ShopChoiceMade:
    choice: int
    relic_name: str | None = None
    augment_id: str | None = None
    augment_name: str | None = None
    gold_remaining: int = 0


@dataclass(frozen=True)
class RunModifierPhaseOption:
    display_name: str
    modifier_id: str
    description: str = ""


@dataclass(frozen=True)
class RunModifierPhaseStarted:
    round_index: int
    options: tuple[RunModifierPhaseOption, ...]


@dataclass(frozen=True)
class RunModifierChoiceMade:
    choice: int
    modifier_id: str | None = None
    modifier_name: str | None = None


@dataclass(frozen=True)
class RoundStarted:
    round_index: int
    resilience_total: int
    resilience_limit: int
    gold: int
    relic_names: tuple[str, ...]
    active_table_events: tuple[str, ...]
    augment_ids: tuple[str, ...] = ()


@dataclass(frozen=True)
class TableEventTriggered:
    event_id: str
    target_player: str
    message: str


@dataclass(frozen=True)
class RunSessionEnded:
    rounds_survived: int
    final_resilience: int
    total_gold: int
    relic_count: int
    end_reason: str


@dataclass
class RunSessionResult:
    seed: int = 0
    round_results: list[RoundResult] = field(default_factory=list)
    resilience: int = 0
    gold: int = 0
    relics: tuple = field(default_factory=tuple)
    rounds_survived: int = 0
    penalty_samples: list[int] = field(default_factory=list)
    end_reason: str = ""
    completed: bool = True
    crash_error: str | None = None
    chelem_alerts: int = 0
    chelem_success: int = 0
    crimson_contract_heat: int = 0
    black_crown_heat: int = 0
    resilience_limit: int = 0
    ivory_clock_bonuses: int = 0
    golden_teeth_purchases: int = 0
    red_feast_gold: int = 0
    table_talks_triggers: int = 0
    cold_eyes_triggers: int = 0
    hunger_triggers: int = 0
    pressure_rounds: int = 0

    @property
    def total_gold(self) -> int:
        return self.gold

    @property
    def relic_count(self) -> int:
        return len(self.relics)

    @property
    def final_resilience(self) -> int:
        return self.resilience

    @property
    def avg_penalties_per_round(self) -> float:
        if not self.penalty_samples:
            return 0.0
        return sum(self.penalty_samples) / len(self.penalty_samples)


GameEvent = (
    TrickStarted
    | CardPlayed
    | TrickResolved
    | ChelemAlertRaised
    | BloodPactTriggered
    | RelicEffectTriggered
    | AugmentEffectTriggered
    | ScoreboardUpdated
    | RoundEnded
    | ResilienceUpdated
    | RoundGoldAwarded
    | RoundStarted
    | ShopPhaseStarted
    | ShopChoiceMade
    | RunModifierPhaseStarted
    | RunModifierChoiceMade
    | TableEventTriggered
    | RunSessionEnded
)
