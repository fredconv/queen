from core.card import Card, Rank, Suit
from core.ai import Personality, choose_card
from core.ai.accountant import choose_accountant
from core.ai.butcher import choose_butcher
from core.ai.fool import choose_fool
from core.ai.widow import choose_widow
from core.player import Player
from core.trick import TrickPlay, TrickState


def player_with(*cards: Card) -> Player:
    player = Player(name="AI")
    player.receive_hand(list(cards))
    return player


def test_accountant_plays_highest_safe_card():
    player = player_with(
        Card(Suit.HEARTS, Rank.SIX),
        Card(Suit.HEARTS, Rank.NINE),
        Card(Suit.HEARTS, Rank.KING),
    )
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.HEARTS, Rank.TEN))]
    )

    chosen = choose_accountant(player.hand, state)
    assert chosen == Card(Suit.HEARTS, Rank.NINE)


def test_accountant_plays_lowest_when_every_card_wins():
    player = player_with(
        Card(Suit.HEARTS, Rank.QUEEN),
        Card(Suit.HEARTS, Rank.KING),
    )
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.HEARTS, Rank.SIX))]
    )

    chosen = choose_accountant(player.hand, state)
    assert chosen == Card(Suit.HEARTS, Rank.QUEEN)


def test_widow_in_predator_mode_plays_lowest_winning_card():
    player = player_with(
        Card(Suit.CLUBS, Rank.NINE),
        Card(Suit.CLUBS, Rank.QUEEN),
        Card(Suit.CLUBS, Rank.KING),
    )
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.CLUBS, Rank.SEVEN))]
    )

    chosen = choose_widow(player.hand, state, predator_mode=True)
    assert chosen == Card(Suit.CLUBS, Rank.NINE)


def test_widow_without_predator_plays_lowest_legal():
    player = player_with(
        Card(Suit.DIAMONDS, Rank.KING),
        Card(Suit.DIAMONDS, Rank.SIX),
    )
    state = TrickState(plays=[])

    chosen = choose_widow(player.hand, state, predator_mode=False)
    assert chosen == Card(Suit.DIAMONDS, Rank.SIX)


def test_fool_prefers_lowest_diamond():
    player = player_with(
        Card(Suit.DIAMONDS, Rank.TEN),
        Card(Suit.DIAMONDS, Rank.SIX),
        Card(Suit.CLUBS, Rank.ACE),
    )
    state = TrickState(plays=[])

    chosen = choose_fool(player.hand, state)
    assert chosen == Card(Suit.DIAMONDS, Rank.SIX)


def test_fool_plays_lowest_when_no_diamond_is_legal():
    player = player_with(
        Card(Suit.HEARTS, Rank.KING),
        Card(Suit.HEARTS, Rank.SEVEN),
    )
    state = TrickState(
        plays=[TrickPlay(Player("Lead"), Card(Suit.HEARTS, Rank.SIX))]
    )

    chosen = choose_fool(player.hand, state)
    assert chosen == Card(Suit.HEARTS, Rank.SEVEN)


def test_butcher_dumps_queen_of_spades_when_void_on_heat_target():
    hot = Player("Hot", penalty_points=0)
    player = player_with(
        Card(Suit.SPADES, Rank.QUEEN),
        Card(Suit.CLUBS, Rank.ACE),
        Card(Suit.DIAMONDS, Rank.SIX),
    )
    state = TrickState(
        plays=[TrickPlay(hot, Card(Suit.HEARTS, Rank.SIX))]
    )

    chosen = choose_butcher(player.hand, state, [hot, player])
    assert chosen == Card(Suit.SPADES, Rank.QUEEN)


def test_butcher_dumps_highest_heart_when_void_on_heat_target():
    hot = Player("Hot", penalty_points=0)
    player = player_with(
        Card(Suit.HEARTS, Rank.SIX),
        Card(Suit.HEARTS, Rank.KING),
        Card(Suit.CLUBS, Rank.ACE),
    )
    state = TrickState(
        plays=[TrickPlay(hot, Card(Suit.DIAMONDS, Rank.SEVEN))]
    )

    chosen = choose_butcher(player.hand, state, [hot, player])
    assert chosen == Card(Suit.HEARTS, Rank.KING)


def test_choose_card_dispatches_personality():
    player = player_with(Card(Suit.DIAMONDS, Rank.EIGHT))
    state = TrickState(plays=[])

    chosen = choose_card(player, state, Personality.FOOL)
    assert chosen == Card(Suit.DIAMONDS, Rank.EIGHT)
