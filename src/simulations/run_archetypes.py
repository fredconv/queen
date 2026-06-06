from __future__ import annotations

from collections.abc import Callable
from enum import Enum

from core.ai.accountant import choose_accountant
from core.card import Card
from core.game_state import CardChooser
from core.player import Player
from core.relics import RelicId, RunState
from core.run import build_ai_choosers
from core.shop import SHOP_RELIC_COST, ShopOffer, compute_shop_cost
from core.trick import TrickState, card_wins_trick, get_legal_plays

RoundChooserFactory = Callable[[list[Player], int, object], list[CardChooser]]
ShopChooser = Callable[[ShopOffer, RunState, int], int]


class RunArchetype(str, Enum):
    """Profils de run pour comparer le meta long terme."""

    PASSIVE = "passive"
    GREED = "greed"
    PREDATOR = "predator"


ARCHETYPE_LABELS: dict[RunArchetype, str] = {
    RunArchetype.PASSIVE: "Passive (évitement)",
    RunArchetype.GREED: "Greed / Blood Pact",
    RunArchetype.PREDATOR: "Predator / Chelem",
}


def _dump_penalty_card(legal: list[Card]) -> Card | None:
    queen = next((card for card in legal if card.is_queen_of_spades), None)
    if queen is not None:
        return queen

    hearts = [card for card in legal if card.is_heart]
    if hearts:
        return max(hearts, key=lambda card: card.value)

    return None


def choose_passive(hand: list[Card], state: TrickState) -> Card:
    """Évite les plis — jamais greed, jamais chasse au Chelem."""
    return choose_accountant(hand, state)


def choose_greed(hand: list[Card], state: TrickState) -> Card:
    """Accepte le risque : dump pénalités si défaussé, sinon évite de gagner."""
    legal = get_legal_plays(hand, state.led_suit)
    led_suit = state.led_suit

    if led_suit is not None and not any(card.suit == led_suit for card in hand):
        dumped = _dump_penalty_card(legal)
        if dumped is not None:
            return dumped

    safe = [card for card in legal if not card_wins_trick(card, state)]
    if safe:
        return max(safe, key=lambda card: card.value)

    penalty_cards = [card for card in legal if card.is_penalty]
    if penalty_cards:
        return max(penalty_cards, key=lambda card: card.value)

    return max(legal, key=lambda card: card.value)


def choose_predator(hand: list[Card], state: TrickState) -> Card:
    """Chasse le Chelem : gagne le pli si possible, sinon carte basse."""
    legal = get_legal_plays(hand, state.led_suit)
    winners = [card for card in legal if card_wins_trick(card, state)]
    if winners:
        return min(winners, key=lambda card: card.value)
    return min(legal, key=lambda card: card.value)


def make_archetype_chooser(archetype: RunArchetype) -> CardChooser:
    choosers = {
        RunArchetype.PASSIVE: choose_passive,
        RunArchetype.GREED: choose_greed,
        RunArchetype.PREDATOR: choose_predator,
    }

    def choose(player: Player, state: TrickState) -> Card:
        return choosers[archetype](player.hand, state)

    return choose


def _choose_preferred_relic(
    offer: ShopOffer,
    run_state: RunState,
    priorities: tuple[RelicId, ...],
) -> int:
    """Retourne le choix boutique pour la première relique prioritaire disponible."""
    if not offer.options:
        return 0

    cost = compute_shop_cost(run_state, SHOP_RELIC_COST)
    if run_state.gold < cost:
        return 0

    for relic in priorities:
        for index, option in enumerate(offer.options, start=1):
            if option.item_type == "relic" and option.item_id == relic.value:
                return index

    return 0


def passive_shop_chooser(offer: ShopOffer, run_state: RunState, _round_index: int) -> int:
    """Priorise Ivory Clock puis Velvet Ledger — évite le greed."""
    return _choose_preferred_relic(
        offer,
        run_state,
        (RelicId.IVORY_CLOCK, RelicId.VELVET_LEDGER, RelicId.THICK_SKIN),
    )


def greed_shop_chooser(offer: ShopOffer, run_state: RunState, _round_index: int) -> int:
    """Golden Teeth puis Crimson Contract — économie toxique."""
    return _choose_preferred_relic(
        offer,
        run_state,
        (
            RelicId.GOLDEN_TEETH,
            RelicId.CRIMSON_CONTRACT,
            RelicId.BLOOD_PACT,
            RelicId.THICK_SKIN,
        ),
    )


def predator_shop_chooser(offer: ShopOffer, run_state: RunState, _round_index: int) -> int:
    """Red Feast puis Black Crown — chasse aux Cœurs."""
    return _choose_preferred_relic(
        offer,
        run_state,
        (RelicId.RED_FEAST, RelicId.BLACK_CROWN, RelicId.BLOOD_PACT),
    )


def make_archetype_shop_chooser(archetype: RunArchetype) -> ShopChooser:
    choosers = {
        RunArchetype.PASSIVE: passive_shop_chooser,
        RunArchetype.GREED: greed_shop_chooser,
        RunArchetype.PREDATOR: predator_shop_chooser,
    }
    return choosers[archetype]


def make_archetype_run_factory(archetype: RunArchetype) -> RoundChooserFactory:
    """Construit les choosers d'une manche pour un archétype donné."""
    run_chooser = make_archetype_chooser(archetype)

    def build_round_choosers(
        players: list[Player],
        _round_index: int,
        _rng: object,
    ) -> list[CardChooser]:
        from core.metrics import RoundMetricsCollector

        metrics = RoundMetricsCollector.for_players(players)
        ai_choosers = build_ai_choosers(players, metrics.heat_tracker)
        return [run_chooser, ai_choosers[1], ai_choosers[2], ai_choosers[3]]

    return build_round_choosers
