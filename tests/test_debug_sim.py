from __future__ import annotations

from core.card import Card, Rank, Suit
from core.player import Player
from core.trick import TrickState, get_legal_plays
from interfaces.terminal.input_helpers import parse_card_choice
from simulations.debug_avatar import DebugAvatar, make_debug_chooser
from simulations.report import analyze_batch, render_markdown_report
from simulations.runner import BatchSimulationResult, run_batch_simulation


def test_parse_card_choice_rejects_out_of_range():
    legal = [Card(Suit.CLUBS, Rank.SIX), Card(Suit.CLUBS, Rank.SEVEN)]

    card, error = parse_card_choice("0", legal)
    assert card is None
    assert error is not None

    card, error = parse_card_choice("99", legal)
    assert card is None


def test_parse_card_choice_accepts_valid_index():
    legal = [Card(Suit.CLUBS, Rank.SIX), Card(Suit.CLUBS, Rank.SEVEN)]

    card, error = parse_card_choice("2", legal)

    assert error is None
    assert card == legal[1]


def test_make_debug_chooser_returns_only_legal_cards():
    avatar = DebugAvatar(__import__("random").Random(123))
    chooser = make_debug_chooser(avatar)
    player = Player("DebugAvatar", is_human=True)
    player.receive_hand(
        [
            Card(Suit.HEARTS, Rank.SIX),
            Card(Suit.CLUBS, Rank.ACE),
        ]
    )
    from core.trick import TrickPlay

    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.HEARTS, Rank.SEVEN))]
    )

    for _ in range(50):
        card = chooser(player, state)
        legal = get_legal_plays(player.hand, state.led_suit)
        assert card in legal


def test_batch_simulation_completes_games():
    batch = run_batch_simulation(game_count=5, base_seed=100)

    assert len(batch.rounds) == 5
    assert all(round_result.completed for round_result in batch.rounds)
    assert batch.avatar_stats.games_played == 5


def test_markdown_report_contains_analysis():
    batch = run_batch_simulation(game_count=3, base_seed=7)
    report = render_markdown_report(batch)

    assert "# Rapport de simulation debug" in report
    assert "Synthèse" in report
    assert "Détail par manche" in report
    assert "Taux de victoire" in report


def test_analyze_batch_detects_dominance_threshold():
    from core.game_state import RoundResult

    batch = BatchSimulationResult(game_count=10, base_seed=1)
    for index in range(10):
        batch.rounds.append(
            RoundResult(
                seed=index,
                penalties={
                    "DebugAvatar": 20,
                    "Accountant": 1,
                    "Butcher": 5,
                    "Widow": 5,
                },
                winner_name="Accountant",
                completed=True,
            )
        )

    analysis = analyze_batch(batch)
    joined = "\n".join(analysis)
    assert "Accountant" in joined
    assert "dominant" in joined.lower()
