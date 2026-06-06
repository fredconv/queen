from __future__ import annotations

from collections.abc import Callable

from core.ai import Personality, choose_card
from core.ai.tracker import HeatActionTracker
from core.chelem import hearts_in_trick, record_trick_capture, reset_chelem_tracking
from core.deck import CARDS_PER_PLAYER
from core.game_state import (
    BloodPactTriggered,
    CardChooser,
    CardPlayed,
    ChelemAlertRaised,
    GameEvent,
    RelicEffectTriggered,
    RoundEnded,
    RoundResult,
    ScoreboardUpdated,
    TableEventTriggered,
    TrickResolved,
    TrickStarted,
)
from core.metrics import PlayerRoundMetrics, RoundMetricsCollector
from core.personality_profiles import get_victory_quote_for_player
from core.player import Player
from core.run_modifiers import apply_heat_gain_on_trick_win
from core.relics import (
    RELIC_NAMES,
    RelicId,
    RunState,
    apply_black_crown_alert,
    apply_black_crown_success,
    apply_blood_pact,
    apply_red_feast_capture,
)
from core.scoring import score_trick
from core.table_events import apply_hunger_at_table
from core.trick import TrickPlay, TrickState, get_legal_plays, resolve_trick

EventSink = Callable[[GameEvent], None]


def choose_ai_card(
    player: Player,
    state: TrickState,
    all_players: list[Player],
    heat_tracker: HeatActionTracker,
) -> Card:
    if player.personality is None:
        raise ValueError(f"{player.name} has no AI personality")

    predator_mode = player.predator_mode if player.personality == Personality.WIDOW else False

    return choose_card(
        player,
        state,
        player.personality,
        predator_mode=predator_mode,
        players=all_players,
        heat_tracker=heat_tracker,
    )


def build_ai_choosers(
    players: list[Player],
    heat_tracker: HeatActionTracker,
) -> list[CardChooser]:
    """Construit les choosers IA avec contexte Heat (sans I/O humain)."""

    def ai_choose(player: Player, state: TrickState) -> Card:
        return choose_ai_card(player, state, players, heat_tracker)

    return [
        ai_choose if not player.is_human else _missing_human_chooser
        for player in players
    ]


def _missing_human_chooser(player: Player, state: TrickState) -> Card:
    raise ValueError(
        f"{player.name} is human — inject a CardChooser from the interface layer"
    )


def play_card_for_player(
    player: Player,
    state: TrickState,
    chooser: CardChooser,
) -> TrickPlay:
    card = chooser(player, state)
    legal = get_legal_plays(player.hand, state.led_suit)
    if card not in legal:
        raise ValueError(f"{player.name} played illegal card {card}")

    player.play_card(card)
    return TrickPlay(player=player, card=card)


def _emit(event_sink: EventSink | None, event: GameEvent) -> None:
    if event_sink is not None:
        event_sink(event)


def play_trick(
    players: list[Player],
    leader_index: int,
    trick_number: int,
    choosers: list[CardChooser],
    run_state: RunState | None = None,
    chelem_alerts: list[str] | None = None,
    metrics: RoundMetricsCollector | None = None,
    event_sink: EventSink | None = None,
) -> int:
    """Joue un pli complet. Retourne l'index du gagnant."""
    state = TrickState(plays=[])
    plays: list[TrickPlay] = []

    _emit(event_sink, TrickStarted(trick_number=trick_number))

    for offset in range(len(players)):
        player_index = (leader_index + offset) % len(players)
        player = players[player_index]
        play = play_card_for_player(player, state, choosers[player_index])
        plays.append(play)
        state.plays.append(play)

        _emit(
            event_sink,
            CardPlayed(
                player_name=player.name,
                card=play.card,
                is_human=player.is_human,
            ),
        )

    winner = resolve_trick(plays)
    trick_cards = [play.card for play in plays]
    trick_points = score_trick(trick_cards, run_state)
    winner.add_penalty_points(trick_points)
    winner.tricks_won += 1

    if metrics is not None:
        metrics.record_trick_win(winner.name, trick_cards, trick_points, trick_number)

    if run_state is not None and winner.is_human:
        apply_heat_gain_on_trick_win(run_state, winner)
        hearts_count = hearts_in_trick(trick_cards)
        feast_gold = apply_red_feast_capture(run_state, hearts_count)
        if feast_gold > 0:
            winner.gold = run_state.gold
            _emit(
                event_sink,
                RelicEffectTriggered(
                    relic_name=RELIC_NAMES[RelicId.RED_FEAST],
                    message="+%d Or (%d ♥ capturés)" % (feast_gold, hearts_count),
                    gold_gained=feast_gold,
                    total_gold=run_state.gold,
                ),
            )

    if run_state is not None and winner.is_human and trick_points > 0:
        pact_result = apply_blood_pact(run_state, trick_points)
        winner.gold = run_state.gold
        if pact_result.gold_gained > 0:
            winner.blood_pact_triggers += 1
            if pact_result.permanent_heat_added > 0:
                winner.permanent_heat = run_state.permanent_heat
            _emit(
                event_sink,
                BloodPactTriggered(
                    penalty_points=trick_points,
                    gold_gained=pact_result.gold_gained,
                    total_gold=run_state.gold,
                ),
            )

    alert = record_trick_capture(winner, trick_cards)
    if alert is not None:
        if chelem_alerts is not None:
            chelem_alerts.append(alert)
        if metrics is not None:
            metrics.record_chelem_alert(winner.name)
        if run_state is not None and winner.is_human:
            crown_result = apply_black_crown_alert(run_state)
            if crown_result.gold_gained > 0:
                winner.gold = run_state.gold
                if crown_result.permanent_heat_added > 0:
                    winner.permanent_heat = run_state.permanent_heat
                _emit(
                    event_sink,
                    RelicEffectTriggered(
                        relic_name=RELIC_NAMES[RelicId.BLACK_CROWN],
                        message="+%d Or (alerte Chelem)" % crown_result.gold_gained,
                        gold_gained=crown_result.gold_gained,
                        total_gold=run_state.gold,
                    ),
                )
            hunger = apply_hunger_at_table(winner, run_state)
            run_state.hunger_triggers_this_round += 1
            _emit(
                event_sink,
                TableEventTriggered(
                    event_id=hunger.event_id.value,
                    target_player=hunger.target_player,
                    message=hunger.message,
                ),
            )
        _emit(event_sink, ChelemAlertRaised(message=alert))

    _emit(
        event_sink,
        TrickResolved(
            winner_name=winner.name,
            penalty_points=trick_points,
            plays=tuple(plays),
        ),
    )
    _emit(
        event_sink,
        ScoreboardUpdated(
            penalties=tuple((player.name, player.penalty_points) for player in players),
            gold=run_state.gold if run_state is not None else None,
        ),
    )

    if metrics is not None:
        metrics.record_trick_heat(players)

    return players.index(winner)


def play_round(
    players: list[Player],
    choosers: list[CardChooser],
    run_state: RunState | None = None,
    seed: int = 0,
    metrics_collector: RoundMetricsCollector | None = None,
    event_sink: EventSink | None = None,
    active_table_events: tuple[str, ...] = (),
) -> RoundResult:
    """Joue une manche complète de 9 plis."""
    reset_chelem_tracking(players)
    for player in players:
        player.gold = 0
        player.blood_pact_triggers = 0
        player.tricks_won = 0

    chelem_alerts: list[str] = []
    metrics = metrics_collector or RoundMetricsCollector.for_players(players)

    leader_index = 0

    for trick_number in range(1, CARDS_PER_PLAYER + 1):
        leader_index = play_trick(
            players,
            leader_index,
            trick_number,
            choosers,
            run_state=run_state,
            chelem_alerts=chelem_alerts,
            metrics=metrics,
            event_sink=event_sink,
        )

    winner = min(players, key=lambda player: player.penalty_points)

    if run_state is not None:
        finalized = metrics.finalize(players)
        run_player = next(player for player in players if player.is_human)
        player_metrics = finalized.get(run_player.name)
        if player_metrics is not None and player_metrics.chelem_success:
            apply_black_crown_success(run_state)
            run_player.gold = run_state.gold
    else:
        finalized = metrics.finalize(players)

    _emit(
        event_sink,
        RoundEnded(
            penalties={player.name: player.penalty_points for player in players},
            winner_name=winner.name,
            gold=run_state.gold if run_state is not None else 0,
            winner_quote=get_victory_quote_for_player(winner),
        ),
    )

    return RoundResult(
        seed=seed,
        penalties={player.name: player.penalty_points for player in players},
        gold=run_state.gold if run_state is not None else 0,
        winner_name=winner.name,
        chelem_alerts=chelem_alerts.copy(),
        player_metrics=finalized,
        butcher_heat_dumps=metrics.heat_tracker.butcher_heat_dumps,
        widow_heat_punish=metrics.heat_tracker.widow_heat_punish,
        active_table_events=active_table_events,
        hunger_triggers=run_state.hunger_triggers_this_round if run_state is not None else 0,
        completed=True,
    )


def build_default_players() -> list[Player]:
    return [
        Player("Human", is_human=True),
        Player("Accountant", personality=Personality.ACCOUNTANT),
        Player("Butcher", personality=Personality.BUTCHER),
        Player("Widow", personality=Personality.WIDOW),
    ]
