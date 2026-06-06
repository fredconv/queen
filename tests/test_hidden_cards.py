from __future__ import annotations

import json
import random
from io import StringIO
from types import SimpleNamespace

from core.card import Card, Rank, Suit
from core.deck import build_express_deck, deal, shuffle_deck
from core.hidden import HIDDEN_CARD_COUNT, assign_hidden_cards
from core.player import Player
from interfaces.godot_bridge import GodotBridge

SEED = 99008


def _human_with_dealt_hand(seed: int) -> Player:
    deck = shuffle_deck(build_express_deck(), random.Random(seed))
    hands = deal(deck)
    player = Player("Human", is_human=True)
    player.receive_hand(hands[0])
    return player


def test_assign_hidden_cards_marks_exactly_three():
    player = _human_with_dealt_hand(SEED)
    assign_hidden_cards(player, random.Random(SEED))
    assert len(player.hidden_cards) == HIDDEN_CARD_COUNT
    # Hidden cards keep their real identity and stay in hand (still playable).
    for card in player.hidden_cards:
        assert card in player.hand
        assert player.is_hidden(card)


def test_assign_hidden_cards_is_deterministic_for_same_seed():
    first = _human_with_dealt_hand(SEED)
    second = _human_with_dealt_hand(SEED)
    assign_hidden_cards(first, random.Random(SEED))
    assign_hidden_cards(second, random.Random(SEED))
    assert first.hidden_cards == second.hidden_cards


def test_assign_hidden_cards_clamps_to_small_hand():
    player = Player("Human", is_human=True)
    player.receive_hand([Card(Suit.HEARTS, Rank.SIX), Card(Suit.CLUBS, Rank.SEVEN)])
    assign_hidden_cards(player, random.Random(1))
    assert len(player.hidden_cards) == 2


def test_receive_hand_resets_hidden_cards():
    player = _human_with_dealt_hand(SEED)
    assign_hidden_cards(player, random.Random(SEED))
    assert player.hidden_cards
    player.receive_hand([Card(Suit.SPADES, Rank.ACE)])
    assert player.hidden_cards == set()


def test_bridge_serializes_hidden_flag_and_card_stays_playable():
    output = StringIO()
    bridge = GodotBridge(output_stream=output)
    chooser = bridge.make_card_chooser()

    player = _human_with_dealt_hand(SEED)
    assign_hidden_cards(player, random.Random(SEED))
    hidden_card = next(iter(player.hidden_cards))

    state = SimpleNamespace(led_suit=None)
    # Pick the hidden card by its index in the (sorted) legal list.
    from core.card import sort_cards

    legal = sort_cards(player.hand)
    hidden_index = legal.index(hidden_card) + 1
    bridge._action_queue.put({"type": "play_card", "index": hidden_index})

    chosen = chooser(player, state)

    payload = json.loads(output.getvalue().splitlines()[0])
    assert payload["type"] == "InputRequired"
    assert all("hidden" in card for card in payload["hand"])
    assert all("hidden" in card for card in payload["legal_cards"])
    assert sum(1 for card in payload["hand"] if card["hidden"]) == HIDDEN_CARD_COUNT

    # A hidden card is selectable and resolves to its real card with no special logic.
    assert chosen == hidden_card
    player.play_card(chosen)
    assert chosen not in player.hand
