from __future__ import annotations

from core.card import Card, Rank, Suit
from core.deck import build_express_deck, deal, shuffle_deck
from core.events import RoundEnded, TrickStarted
from core.player import Player
from core.run import play_round, play_trick
from core.trick import TrickState


def auto_choose(player: Player, state: TrickState) -> Card:
    legal = player.sorted_hand()
    if state.led_suit is not None:
        matching = [card for card in legal if card.suit == state.led_suit]
        legal = matching if matching else legal
    return legal[0]


def test_full_round_uses_all_cards():
    rng = __import__("random").Random(7)
    deck = shuffle_deck(build_express_deck(), rng)
    hands = deal(deck)

    players = [
        Player("P1"),
        Player("P2"),
        Player("P3"),
        Player("P4"),
    ]
    for player, hand in zip(players, hands):
        player.receive_hand(hand)

    choosers = [auto_choose for _ in players]
    play_round(players, choosers=choosers)

    assert all(len(player.hand) == 0 for player in players)
    assert sum(player.penalty_points for player in players) >= 0


def test_penalties_go_to_trick_winner():
    players = [
        Player("Lead"),
        Player("Winner"),
        Player("P3"),
        Player("P4"),
    ]
    for player in players:
        player.receive_hand([Card(Suit.CLUBS, Rank.SIX)])

    players[0].hand = [Card(Suit.HEARTS, Rank.SIX)]
    players[1].hand = [Card(Suit.HEARTS, Rank.KING)]
    players[2].hand = [Card(Suit.HEARTS, Rank.SEVEN)]
    players[3].hand = [Card(Suit.SPADES, Rank.QUEEN)]

    choosers = [
        lambda _p, _s: Card(Suit.HEARTS, Rank.SIX),
        lambda _p, _s: Card(Suit.HEARTS, Rank.KING),
        lambda _p, _s: Card(Suit.HEARTS, Rank.SEVEN),
        lambda _p, _s: Card(Suit.SPADES, Rank.QUEEN),
    ]

    play_trick(players, leader_index=0, trick_number=1, choosers=choosers)

    assert players[1].penalty_points == 16
    assert players[0].penalty_points == 0


def test_play_round_emits_structured_events_without_io():
    rng = __import__("random").Random(3)
    deck = shuffle_deck(build_express_deck(), rng)
    hands = deal(deck)
    players = [Player(f"P{i}") for i in range(4)]
    for player, hand in zip(players, hands):
        player.receive_hand(hand)

    events = []
    play_round(players, choosers=[auto_choose] * 4, event_sink=events.append)

    assert any(isinstance(event, TrickStarted) for event in events)
    assert any(isinstance(event, RoundEnded) for event in events)
