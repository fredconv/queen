from __future__ import annotations

from dataclasses import dataclass, field
from enum import Enum

from core.heat import CLEAN_PENALTY_THRESHOLD

BLOOD_PACT_GOLD_PER_PENALTY = 2
VELVET_LEDGER_CLEAN_GOLD = 2
BLACK_CROWN_ALERT_GOLD = 5
BLACK_CROWN_SUCCESS_GOLD = 25
BLACK_CROWN_HEAT_PER_ALERT = 1
CRIMSON_CONTRACT_BLOOD_PACT_MULTIPLIER = 2
CRIMSON_CONTRACT_HEAT_PER_TRIGGER = 1
IVORY_CLOCK_CLEAN_ROUNDS_REQUIRED = 3
IVORY_CLOCK_RESILIENCE_BONUS = 1
GOLDEN_TEETH_COST_MULTIPLIER = 1.25
GOLDEN_TEETH_PURCHASE_BONUS = 15
RED_FEAST_HEART_PENALTY_BONUS = 2
RED_FEAST_GOLD_PER_HEART = 3


class RelicId(str, Enum):
    BLOOD_PACT = "blood_pact"
    THICK_SKIN = "thick_skin"
    VELVET_LEDGER = "velvet_ledger"
    CRIMSON_CONTRACT = "crimson_contract"
    BLACK_CROWN = "black_crown"
    IVORY_CLOCK = "ivory_clock"
    GOLDEN_TEETH = "golden_teeth"
    RED_FEAST = "red_feast"


# Reliques accordées au mode manche unique legacy (terminal rapide).
STARTING_RELICS: tuple[RelicId, ...] = (RelicId.BLOOD_PACT,)

# Display names: pilot relics (Blood Pact, Golden Teeth) mirror content/base/relics/*.json
# bridge_name; non-pilot relics remain hardcoded until their JSON entries exist.
RELIC_NAMES: dict[RelicId, str] = {
    RelicId.BLOOD_PACT: "Blood Pact",
    RelicId.THICK_SKIN: "Thick Skin",
    RelicId.VELVET_LEDGER: "Velvet Ledger",
    RelicId.CRIMSON_CONTRACT: "Crimson Contract",
    RelicId.BLACK_CROWN: "Black Crown",
    RelicId.IVORY_CLOCK: "Ivory Clock",
    RelicId.GOLDEN_TEETH: "Golden Teeth",
    RelicId.RED_FEAST: "Red Feast",
}

# Descriptions concises (FR) reflétant les effets EXISTANTS des reliques (aucun
# changement d'équilibrage : texte purement descriptif).
RELIC_DESCRIPTIONS: dict[RelicId, str] = {
    RelicId.BLOOD_PACT: (
        "Gagne %d or par point de pénalité que tu encaisses."
        % BLOOD_PACT_GOLD_PER_PENALTY
    ),
    # 3 = THICK_SKIN_IGNORE (core.resilience) ; non importé ici pour éviter un
    # import circulaire (resilience importe déjà relics).
    RelicId.THICK_SKIN: (
        "Ignore 3 points de pénalité dans le calcul de Résilience chaque manche "
        "(jauge qui monte moins vite)."
    ),
    RelicId.VELVET_LEDGER: (
        "Manche propre (peu de pénalités) : +%d or en fin de manche."
        % VELVET_LEDGER_CLEAN_GOLD
    ),
    RelicId.CRIMSON_CONTRACT: (
        "Double l'or gagné par Blood Pact, mais +%d Heat permanent "
        "à chaque déclenchement." % CRIMSON_CONTRACT_HEAT_PER_TRIGGER
    ),
    RelicId.BLACK_CROWN: (
        "Alerte Chelem : +%d or et +%d Heat permanent. Chelem réussi : +%d or."
        % (
            BLACK_CROWN_ALERT_GOLD,
            BLACK_CROWN_HEAT_PER_ALERT,
            BLACK_CROWN_SUCCESS_GOLD,
        )
    ),
    RelicId.IVORY_CLOCK: (
        "Toutes les %d manches propres, +%d à ta Résilience maximale."
        % (IVORY_CLOCK_CLEAN_ROUNDS_REQUIRED, IVORY_CLOCK_RESILIENCE_BONUS)
    ),
    RelicId.GOLDEN_TEETH: (
        "+%d or à chaque achat en boutique, mais les reliques coûtent %d%% plus cher."
        % (
            GOLDEN_TEETH_PURCHASE_BONUS,
            round((GOLDEN_TEETH_COST_MULTIPLIER - 1) * 100),
        )
    ),
    RelicId.RED_FEAST: (
        "Gagne %d or par Cœur capturé, mais chaque Cœur vaut +%d points de pénalité."
        % (RED_FEAST_GOLD_PER_HEART, RED_FEAST_HEART_PENALTY_BONUS)
    ),
}

# Description indexée par nom d'affichage (pratique pour les snapshots HUD qui
# ne transportent que les noms des reliques).
RELIC_DESCRIPTION_BY_NAME: dict[str, str] = {
    RELIC_NAMES[relic]: RELIC_DESCRIPTIONS[relic] for relic in RelicId
}


def get_relic_info(relic_id: RelicId) -> tuple[str, str]:
    """Retourne (nom, description) d'une relique pour l'affichage."""
    return RELIC_NAMES[relic_id], RELIC_DESCRIPTIONS[relic_id]


ARCHETYPE_MULTIPLIER_RELICS: tuple[RelicId, ...] = (
    RelicId.VELVET_LEDGER,
    RelicId.CRIMSON_CONTRACT,
    RelicId.BLACK_CROWN,
)

ARCHETYPE_TIER2_RELICS: tuple[RelicId, ...] = (
    RelicId.IVORY_CLOCK,
    RelicId.GOLDEN_TEETH,
    RelicId.RED_FEAST,
)

ARCHETYPE_SIGNATURE_RELICS: dict[str, tuple[RelicId, RelicId]] = {
    "passive": (RelicId.VELVET_LEDGER, RelicId.IVORY_CLOCK),
    "greed": (RelicId.CRIMSON_CONTRACT, RelicId.GOLDEN_TEETH),
    "predator": (RelicId.BLACK_CROWN, RelicId.RED_FEAST),
}


@dataclass
class RunState:
    gold: int = 0
    relics: tuple[RelicId, ...] = field(default_factory=tuple)
    augments: tuple[str, ...] = field(default_factory=tuple)
    permanent_heat: int = 0
    crimson_contract_heat_total: int = 0
    black_crown_heat_total: int = 0
    resilience_limit: int = 0
    ivory_clock_clean_progress: int = 0
    ivory_clock_resilience_bonus_total: int = 0
    golden_teeth_purchase_count: int = 0
    red_feast_gold_total: int = 0
    pending_round_heat_bonus: int = 0
    pending_queen_marked: bool = False
    table_talks_triggers: int = 0
    cold_eyes_triggers: int = 0
    hunger_triggers: int = 0
    hunger_triggers_this_round: int = 0
    active_round_modifier_id: str | None = None

    def __post_init__(self) -> None:
        if self.resilience_limit == 0:
            from core.resilience import RESILIENCE_LIMIT

            self.resilience_limit = RESILIENCE_LIMIT


@dataclass(frozen=True)
class BloodPactResult:
    gold_gained: int = 0
    permanent_heat_added: int = 0


@dataclass(frozen=True)
class BlackCrownAlertResult:
    gold_gained: int = 0
    permanent_heat_added: int = 0


@dataclass(frozen=True)
class IvoryClockResult:
    resilience_limit_bonus: int = 0
    new_resilience_limit: int = 0


def has_relic(run: RunState, relic_id: RelicId) -> bool:
    return relic_id in run.relics


def add_relic(run: RunState, relic_id: RelicId) -> None:
    if has_relic(run, relic_id):
        return
    run.relics = run.relics + (relic_id,)


def apply_blood_pact(run: RunState, penalty_points: int) -> BloodPactResult:
    """Accorde de l'or quand le joueur humain prend des pénalités (Blood Pact)."""
    if penalty_points <= 0 or not has_relic(run, RelicId.BLOOD_PACT):
        return BloodPactResult()

    multiplier = 1
    if has_relic(run, RelicId.CRIMSON_CONTRACT):
        multiplier = CRIMSON_CONTRACT_BLOOD_PACT_MULTIPLIER

    gold_gained = penalty_points * BLOOD_PACT_GOLD_PER_PENALTY * multiplier
    run.gold += gold_gained

    permanent_heat_added = 0
    if has_relic(run, RelicId.CRIMSON_CONTRACT):
        permanent_heat_added = CRIMSON_CONTRACT_HEAT_PER_TRIGGER
        run.permanent_heat += permanent_heat_added
        run.crimson_contract_heat_total += permanent_heat_added

    return BloodPactResult(
        gold_gained=gold_gained,
        permanent_heat_added=permanent_heat_added,
    )


def apply_velvet_ledger_bonus(run: RunState, round_penalties: int) -> int:
    """Récompense le jeu propre en fin de manche (Passive build)."""
    if not has_relic(run, RelicId.VELVET_LEDGER):
        return 0
    if round_penalties > CLEAN_PENALTY_THRESHOLD:
        return 0

    run.gold += VELVET_LEDGER_CLEAN_GOLD
    return VELVET_LEDGER_CLEAN_GOLD


def apply_ivory_clock_progress(run: RunState, round_penalties: int) -> IvoryClockResult:
    """Toutes les 3 manches propres, augmente la Resilience max."""
    if not has_relic(run, RelicId.IVORY_CLOCK):
        return IvoryClockResult(new_resilience_limit=run.resilience_limit)

    if round_penalties > CLEAN_PENALTY_THRESHOLD:
        run.ivory_clock_clean_progress = 0
        return IvoryClockResult(new_resilience_limit=run.resilience_limit)

    run.ivory_clock_clean_progress += 1
    if run.ivory_clock_clean_progress < IVORY_CLOCK_CLEAN_ROUNDS_REQUIRED:
        return IvoryClockResult(new_resilience_limit=run.resilience_limit)

    run.ivory_clock_clean_progress = 0
    run.resilience_limit += IVORY_CLOCK_RESILIENCE_BONUS
    run.ivory_clock_resilience_bonus_total += IVORY_CLOCK_RESILIENCE_BONUS
    return IvoryClockResult(
        resilience_limit_bonus=IVORY_CLOCK_RESILIENCE_BONUS,
        new_resilience_limit=run.resilience_limit,
    )


def apply_black_crown_alert(run: RunState) -> BlackCrownAlertResult:
    """Or et Heat permanent quand le joueur déclenche une alerte Chelem."""
    if not has_relic(run, RelicId.BLACK_CROWN):
        return BlackCrownAlertResult()

    run.gold += BLACK_CROWN_ALERT_GOLD
    run.permanent_heat += BLACK_CROWN_HEAT_PER_ALERT
    run.black_crown_heat_total += BLACK_CROWN_HEAT_PER_ALERT

    return BlackCrownAlertResult(
        gold_gained=BLACK_CROWN_ALERT_GOLD,
        permanent_heat_added=BLACK_CROWN_HEAT_PER_ALERT,
    )


def apply_black_crown_success(run: RunState) -> int:
    """Bonus si le joueur réussit le Chelem sur la manche."""
    if not has_relic(run, RelicId.BLACK_CROWN):
        return 0

    run.gold += BLACK_CROWN_SUCCESS_GOLD
    return BLACK_CROWN_SUCCESS_GOLD


def apply_red_feast_capture(run: RunState, hearts_captured: int) -> int:
    """Or quand le RunPlayer capture des Cœurs (Predator build)."""
    if hearts_captured <= 0 or not has_relic(run, RelicId.RED_FEAST):
        return 0

    gold_gained = hearts_captured * RED_FEAST_GOLD_PER_HEART
    run.gold += gold_gained
    run.red_feast_gold_total += gold_gained
    return gold_gained


def apply_golden_teeth_purchase_bonus(run: RunState) -> int:
    """Bonus immédiat à chaque achat boutique avec Golden Teeth."""
    if not has_relic(run, RelicId.GOLDEN_TEETH):
        return 0

    run.gold += GOLDEN_TEETH_PURCHASE_BONUS
    run.golden_teeth_purchase_count += 1
    return GOLDEN_TEETH_PURCHASE_BONUS
