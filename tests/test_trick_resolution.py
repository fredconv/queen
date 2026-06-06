from core.card import Card, Rank, Suit
from core.player import Player
from core.trick import TrickPlay, TrickState, card_wins_trick, get_legal_plays, resolve_trick


def make_player(name: str) -> Player:
    return Player(name=name)


def test_must_follow_suit_when_possible():
    hand = [
        Card(Suit.HEARTS, Rank.SIX),
        Card(Suit.CLUBS, Rank.ACE),
    ]
    legal = get_legal_plays(hand, Suit.HEARTS)
    assert legal == [hand[0]]


def test_may_play_any_card_when_void_in_led_suit():
    hand = [
        Card(Suit.CLUBS, Rank.SIX),
        Card(Suit.DIAMONDS, Rank.ACE),
    ]
    legal = get_legal_plays(hand, Suit.HEARTS)
    assert legal == hand


def test_trick_winner_is_highest_card_of_led_suit():
    players = [make_player(f"P{i}") for i in range(4)]
    plays = [
        TrickPlay(players[0], Card(Suit.HEARTS, Rank.SIX)),
        TrickPlay(players[1], Card(Suit.HEARTS, Rank.NINE)),
        TrickPlay(players[2], Card(Suit.HEARTS, Rank.KING)),
        TrickPlay(players[3], Card(Suit.HEARTS, Rank.SEVEN)),
    ]

    winner = resolve_trick(plays)
    assert winner is players[2]


def test_off_suit_cards_do_not_win_trick():
    players = [make_player(f"P{i}") for i in range(2)]
    plays = [
        TrickPlay(players[0], Card(Suit.HEARTS, Rank.SIX)),
        TrickPlay(players[1], Card(Suit.SPADES, Rank.ACE)),
    ]

    winner = resolve_trick(plays)
    assert winner is players[0]


def test_card_wins_trick_when_higher_than_current_winner():
    state = TrickState(
        plays=[
            TrickPlay(make_player("Lead"), Card(Suit.CLUBS, Rank.NINE)),
        ]
    )
    assert card_wins_trick(Card(Suit.CLUBS, Rank.QUEEN), state)
    assert not card_wins_trick(Card(Suit.CLUBS, Rank.SEVEN), state)
