from __future__ import annotations

import random
from collections.abc import Callable

from core.debug_config import resolve_debug_starting_gold
from core.deck import build_express_deck, deal, shuffle_deck
from core.augments import apply_augment_round_end_effects
from core.economy import RoundGoldAward, award_round_gold
from core.run_modifiers import (
    apply_double_penalty_points,
    apply_reduced_round_gold_multiplier,
    apply_run_modifier_choice,
    clear_active_round_modifier,
    generate_run_modifier_offer,
    run_modifier_display,
    should_offer_run_modifier,
)
from core.game_state import (
    AugmentEffectTriggered,
    RelicEffectTriggered,
    ResilienceUpdated,
    RoundGoldAwarded,
    RoundResult,
    RoundStarted,
    RunModifierChoiceMade,
    RunModifierPhaseOption,
    RunModifierPhaseStarted,
    RunSessionEnded,
    RunSessionResult,
    ShopChoiceMade,
    ShopPhaseOption,
    ShopPhaseStarted,
    TableEventTriggered,
)
from content.localization import tr
from content.modifier_registry import get_modifier_registry
from core.metrics import RoundMetricsCollector
from core.player import Player
from core.relics import (
    RELIC_NAMES,
    RelicId,
    RunState,
    apply_ivory_clock_progress,
    apply_velvet_ledger_bonus,
)
from core.resilience import apply_resilience, compute_resilience_gain, get_resilience_limit, is_run_over
from core.table_events import (
    TABLE_EVENT_MESSAGES,
    TableEventId,
    apply_pending_round_pressure,
    evaluate_between_round_events,
)
from core.run import CardChooser, EventSink, build_default_players, play_round
from core.shop import (
    ShopOffer,
    compute_shop_cost,
    execute_shop_choice,
    generate_shop_offer,
    shop_item_display,
    SHOP_RELIC_COST,
)

ShopChooser = Callable[[ShopOffer, RunState, int], int]
RunModifierChooser = Callable[[tuple[str, ...], RunState, int], int]
RoundChooserFactory = Callable[[list[Player], int, random.Random], list[CardChooser]]

DEFAULT_MAX_ROUNDS = 100
RUN_PLAYER_INDEX = 0
RUN_PLAYER_NAME = "RunPlayer"


def _round_seed(base_seed: int, round_index: int) -> int:
    return base_seed + round_index * 1000


def _shop_seed(base_seed: int, round_index: int) -> int:
    return base_seed + round_index * 1000 + 500


def _run_modifier_seed(base_seed: int, round_index: int) -> int:
    return base_seed + round_index * 1000 + 750


def _apply_round_modifier_gold(run_state: RunState, gold_award: RoundGoldAward) -> RoundGoldAward:
    adjusted = apply_reduced_round_gold_multiplier(run_state, gold_award.amount)
    if adjusted == gold_award.amount:
        return gold_award
    refund = gold_award.amount - adjusted
    run_state.gold -= refund
    return RoundGoldAward(
        amount=adjusted,
        base=gold_award.base,
        placement_bonus=gold_award.placement_bonus,
        mastery_bonus=gold_award.mastery_bonus,
    )


def play_run_session(
    base_seed: int,
    build_round_choosers: RoundChooserFactory,
    shop_chooser: ShopChooser,
    run_modifier_chooser: RunModifierChooser | None = None,
    run_player_index: int = RUN_PLAYER_INDEX,
    max_rounds: int = DEFAULT_MAX_ROUNDS,
    event_sink: EventSink | None = None,
    debug_starting_gold: int | None = None,
) -> RunSessionResult:
    """
    Joue une run complète headless : manches consécutives jusqu'à Resilience 50.
    L'or et les reliques persistent entre les manches.
    """
    run_state = RunState()
    starting_gold = resolve_debug_starting_gold(debug_starting_gold)
    if starting_gold > 0:
        run_state.gold = starting_gold
    resilience = 0
    round_results: list[RoundResult] = []
    penalty_samples: list[int] = []
    chelem_alerts_total = 0
    chelem_success_total = 0
    pressure_rounds = 0
    round_index = 0
    end_reason = "max_rounds"

    def emit(event) -> None:
        if event_sink is not None:
            event_sink(event)

    try:
        while round_index < max_rounds and not is_run_over(resilience, get_resilience_limit(run_state)):
            round_rng = random.Random(_round_seed(base_seed, round_index))
            deck = shuffle_deck(build_express_deck(), round_rng)
            hands = deal(deck)

            players = build_default_players()
            players[run_player_index].name = RUN_PLAYER_NAME
            run_player = players[run_player_index]
            run_player.permanent_heat = run_state.permanent_heat
            run_state.hunger_triggers_this_round = 0
            active_table_events = apply_pending_round_pressure(run_player, run_state)
            round_had_pressure = bool(active_table_events)

            for player, hand in zip(players, hands):
                player.receive_hand(hand)

            choosers = build_round_choosers(players, round_index, round_rng)
            metrics = RoundMetricsCollector.for_players(players)

            emit(
                RoundStarted(
                    round_index=round_index + 1,
                    resilience_total=resilience,
                    resilience_limit=get_resilience_limit(run_state),
                    gold=run_state.gold,
                    relic_names=tuple(RELIC_NAMES[relic] for relic in run_state.relics),
                    active_table_events=tuple(event.value for event in active_table_events),
                    augment_ids=run_state.augments,
                )
            )
            for event_id in active_table_events:
                emit(
                    TableEventTriggered(
                        event_id=event_id.value,
                        target_player=run_player.name,
                        message=TABLE_EVENT_MESSAGES[event_id],
                    )
                )

            round_result = play_round(
                players,
                choosers=choosers,
                run_state=run_state,
                seed=_round_seed(base_seed, round_index),
                metrics_collector=metrics,
                event_sink=emit,
                active_table_events=tuple(event.value for event in active_table_events),
            )
            if run_state.hunger_triggers_this_round > 0:
                round_had_pressure = True
            if round_had_pressure:
                pressure_rounds += 1
            round_results.append(round_result)

            round_penalties = round_result.penalties.get(run_player.name, 0)
            round_penalties = apply_double_penalty_points(run_state, round_penalties)
            penalty_samples.append(round_penalties)

            resilience_gain = compute_resilience_gain(round_penalties, run_state)
            resilience = apply_resilience(resilience, round_penalties, run_state)
            emit(
                ResilienceUpdated(
                    round_penalties=round_penalties,
                    resilience_gain=resilience_gain,
                    resilience_total=resilience,
                )
            )

            gold_award = award_round_gold(
                run_state,
                round_penalties,
                round_result.penalties,
                run_player.name,
            )
            gold_award = _apply_round_modifier_gold(run_state, gold_award)
            emit(
                RoundGoldAwarded(
                    amount=gold_award.amount,
                    total_gold=run_state.gold,
                    base_gold=gold_award.base,
                    placement_bonus=gold_award.placement_bonus,
                    mastery_bonus=gold_award.mastery_bonus,
                )
            )

            for augment_effect in apply_augment_round_end_effects(
                run_state,
                round_penalties,
                round_result.penalties,
                run_player.name,
            ):
                emit(
                    AugmentEffectTriggered(
                        augment_id=augment_effect.augment_id,
                        effect_id=augment_effect.effect_id,
                        gold_gained=augment_effect.gold_gained,
                        total_gold=run_state.gold,
                    )
                )

            ledger_gold = apply_velvet_ledger_bonus(run_state, round_penalties)
            if ledger_gold > 0:
                emit(
                    RelicEffectTriggered(
                        relic_name=RELIC_NAMES[RelicId.VELVET_LEDGER],
                        message="+%d Or (manche propre)" % ledger_gold,
                        gold_gained=ledger_gold,
                        total_gold=run_state.gold,
                    )
                )

            ivory_result = apply_ivory_clock_progress(run_state, round_penalties)
            if ivory_result.resilience_limit_bonus > 0:
                emit(
                    RelicEffectTriggered(
                        relic_name=RELIC_NAMES[RelicId.IVORY_CLOCK],
                        message="Résilience max +%d" % ivory_result.resilience_limit_bonus,
                        gold_gained=0,
                        total_gold=run_state.gold,
                    )
                )

            run_player_metrics = round_result.player_metrics.get(RUN_PLAYER_NAME)
            if run_player_metrics is not None:
                chelem_alerts_total += run_player_metrics.chelem_alerts
                if run_player_metrics.chelem_success:
                    chelem_success_total += 1

            clear_active_round_modifier(run_state)

            round_index += 1

            if is_run_over(resilience, get_resilience_limit(run_state)):
                end_reason = "resilience_limit"
                break

            shop_rng = random.Random(_shop_seed(base_seed, round_index - 1))
            offer = generate_shop_offer(shop_rng, run_state.relics, run_state)
            shop_options: list[ShopPhaseOption] = []
            for item in offer.options:
                name, description = shop_item_display(item)
                shop_options.append(
                    ShopPhaseOption(
                        display_name=name,
                        item_type=item.item_type,
                        item_id=item.item_id,
                        description=description,
                    )
                )
            emit(
                ShopPhaseStarted(
                    round_index=round_index,
                    options=tuple(shop_options),
                    cost=offer.cost,
                )
            )

            choice = shop_chooser(offer, run_state, round_index)
            gold_before_purchase = run_state.gold
            purchase_cost = compute_shop_cost(run_state, SHOP_RELIC_COST)
            purchased = execute_shop_choice(run_state, offer, choice)
            if purchased is not None:
                teeth_bonus = run_state.gold - (gold_before_purchase - purchase_cost)
                if teeth_bonus > 0:
                    emit(
                        RelicEffectTriggered(
                            relic_name=RELIC_NAMES[RelicId.GOLDEN_TEETH],
                            message="+%d Or (bonus achat)" % teeth_bonus,
                            gold_gained=teeth_bonus,
                            total_gold=run_state.gold,
                        )
                    )
            relic_name = None
            augment_id = None
            augment_name = None
            if purchased is not None:
                if purchased.item_type == "relic":
                    relic_name = RELIC_NAMES[RelicId(purchased.item_id)]
                else:
                    augment_id = purchased.item_id
                    entry = get_modifier_registry().get_augment_by_id(purchased.item_id)
                    if entry is not None:
                        augment_name = tr(str(entry["name_key"]))
            emit(
                ShopChoiceMade(
                    choice=choice,
                    relic_name=relic_name,
                    augment_id=augment_id,
                    augment_name=augment_name,
                    gold_remaining=run_state.gold,
                )
            )

            if round_results:
                evaluate_between_round_events(
                    run_state,
                    round_results[-1],
                    RUN_PLAYER_NAME,
                )

            if (
                run_modifier_chooser is not None
                and should_offer_run_modifier(round_index)
            ):
                modifier_rng = random.Random(_run_modifier_seed(base_seed, round_index))
                modifier_ids = generate_run_modifier_offer(modifier_rng)
                modifier_options: list[RunModifierPhaseOption] = []
                for modifier_id in modifier_ids:
                    name, description = run_modifier_display(modifier_id)
                    modifier_options.append(
                        RunModifierPhaseOption(
                            display_name=name,
                            modifier_id=modifier_id,
                            description=description,
                        )
                    )
                emit(
                    RunModifierPhaseStarted(
                        round_index=round_index,
                        options=tuple(modifier_options),
                    )
                )
                modifier_choice = run_modifier_chooser(modifier_ids, run_state, round_index)
                chosen_modifier_id = None
                chosen_modifier_name = None
                if modifier_choice > 0 and modifier_choice <= len(modifier_ids):
                    chosen_modifier_id = modifier_ids[modifier_choice - 1]
                    apply_run_modifier_choice(run_state, chosen_modifier_id)
                    chosen_modifier_name, _ = run_modifier_display(chosen_modifier_id)
                emit(
                    RunModifierChoiceMade(
                        choice=modifier_choice,
                        modifier_id=chosen_modifier_id,
                        modifier_name=chosen_modifier_name,
                    )
                )

        emit(
            RunSessionEnded(
                rounds_survived=round_index,
                final_resilience=resilience,
                total_gold=run_state.gold,
                relic_count=len(run_state.relics),
                end_reason=end_reason,
            )
        )

        return RunSessionResult(
            seed=base_seed,
            round_results=round_results,
            resilience=resilience,
            gold=run_state.gold,
            relics=run_state.relics,
            rounds_survived=round_index,
            penalty_samples=penalty_samples,
            end_reason=end_reason,
            completed=True,
            chelem_alerts=chelem_alerts_total,
            chelem_success=chelem_success_total,
            crimson_contract_heat=run_state.crimson_contract_heat_total,
            black_crown_heat=run_state.black_crown_heat_total,
            resilience_limit=run_state.resilience_limit,
            ivory_clock_bonuses=run_state.ivory_clock_resilience_bonus_total,
            golden_teeth_purchases=run_state.golden_teeth_purchase_count,
            red_feast_gold=run_state.red_feast_gold_total,
            table_talks_triggers=run_state.table_talks_triggers,
            cold_eyes_triggers=run_state.cold_eyes_triggers,
            hunger_triggers=run_state.hunger_triggers,
            pressure_rounds=pressure_rounds,
        )
    except Exception as error:
        return RunSessionResult(
            seed=base_seed,
            round_results=round_results,
            resilience=resilience,
            gold=run_state.gold,
            relics=run_state.relics,
            rounds_survived=round_index,
            penalty_samples=penalty_samples,
            end_reason="error",
            completed=False,
            crash_error=str(error),
            chelem_alerts=chelem_alerts_total,
            chelem_success=chelem_success_total,
            crimson_contract_heat=run_state.crimson_contract_heat_total,
            black_crown_heat=run_state.black_crown_heat_total,
            resilience_limit=run_state.resilience_limit,
            ivory_clock_bonuses=run_state.ivory_clock_resilience_bonus_total,
            golden_teeth_purchases=run_state.golden_teeth_purchase_count,
            red_feast_gold=run_state.red_feast_gold_total,
            table_talks_triggers=run_state.table_talks_triggers,
            cold_eyes_triggers=run_state.cold_eyes_triggers,
            hunger_triggers=run_state.hunger_triggers,
            pressure_rounds=pressure_rounds,
        )
