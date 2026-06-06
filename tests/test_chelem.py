from __future__ import annotations

from core.ai import Personality
from core.ai.widow import choose_widow
from core.card import Card, Rank, Suit
from core.chelem import (
    CHELEM_ALERT_TEMPLATE,
    CHELEM_HEART_THRESHOLD,
    hearts_in_trick,
    maybe_trigger_chelem_alert,
    record_trick_capture,
    reset_chelem_tracking,
)
from core.player import Player
from core.trick import TrickPlay, TrickState


def test_hearts_in_trick_counts_only_hearts():
    cards = [
        Card(Suit.HEARTS, Rank.SIX),
        Card(Suit.HEARTS, Rank.KING),
        Card(Suit.SPADES, Rank.QUEEN),
        Card(Suit.CLUBS, Rank.ACE),
    ]
    assert hearts_in_trick(cards) == 2


def test_chelem_alert_triggers_at_five_hearts():
    player = Player("Hunter")
    player.hearts_captured = CHELEM_HEART_THRESHOLD - 1

    alert = record_trick_capture(player, [Card(Suit.HEARTS, Rank.ACE)])

    assert alert == CHELEM_ALERT_TEMPLATE.format(name="Hunter")
    assert player.chelem_alert_shown is True
    assert player.hearts_captured == CHELEM_HEART_THRESHOLD


def test_chelem_alert_triggers_only_once():
    player = Player("Hunter")
    player.hearts_captured = CHELEM_HEART_THRESHOLD
    player.chelem_alert_shown = True

    alert = record_trick_capture(player, [Card(Suit.HEARTS, Rank.ACE)])

    assert alert is None
    assert player.hearts_captured == CHELEM_HEART_THRESHOLD + 1


def test_widow_predator_mode_activates_on_chelem_alert():
    widow = Player("Widow", personality=Personality.WIDOW)
    widow.hearts_captured = CHELEM_HEART_THRESHOLD - 1

    alert = record_trick_capture(widow, [Card(Suit.HEARTS, Rank.TEN)])

    assert alert is not None
    assert widow.predator_mode is True


def test_non_widow_does_not_enter_predator_mode():
    butcher = Player("Butcher", personality=Personality.BUTCHER)
    butcher.hearts_captured = CHELEM_HEART_THRESHOLD - 1

    alert = record_trick_capture(butcher, [Card(Suit.HEARTS, Rank.TEN)])

    assert alert is not None
    assert butcher.predator_mode is False


def test_reset_chelem_tracking_clears_round_state():
    players = [
        Player("Widow", personality=Personality.WIDOW, hearts_captured=7, chelem_alert_shown=True, predator_mode=True),
        Player("Human", hearts_captured=5, chelem_alert_shown=True),
    ]

    reset_chelem_tracking(players)

    for player in players:
        assert player.hearts_captured == 0
        assert player.chelem_alert_shown is False
        assert player.predator_mode is False


def test_maybe_trigger_chelem_alert_below_threshold():
    player = Player("Quiet")
    player.hearts_captured = CHELEM_HEART_THRESHOLD - 1

    assert maybe_trigger_chelem_alert(player) is None
    assert player.chelem_alert_shown is False


def test_widow_stays_passive_until_chelem_alert():
    widow = Player("Widow", personality=Personality.WIDOW)
    widow.receive_hand(
        [
            Card(Suit.CLUBS, Rank.NINE),
            Card(Suit.CLUBS, Rank.KING),
        ]
    )
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.CLUBS, Rank.SEVEN))]
    )

    passive = choose_widow(widow.hand, state, predator_mode=False)
    assert passive == Card(Suit.CLUBS, Rank.NINE)


def test_widow_hunts_after_chelem_alert():
    widow = Player("Widow", personality=Personality.WIDOW)
    widow.hearts_captured = CHELEM_HEART_THRESHOLD - 1
    record_trick_capture(widow, [Card(Suit.HEARTS, Rank.ACE)])

    widow.receive_hand(
        [
            Card(Suit.CLUBS, Rank.NINE),
            Card(Suit.CLUBS, Rank.KING),
        ]
    )
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.CLUBS, Rank.SEVEN))]
    )

    assert widow.predator_mode is True
    hunting = choose_widow(widow.hand, state, predator_mode=widow.predator_mode)
    assert hunting == Card(Suit.CLUBS, Rank.NINE)
