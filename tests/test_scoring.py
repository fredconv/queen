from core.card import Card, Rank, Suit
from core.scoring import score_card, score_trick


def test_queen_of_spades_scores_13():
    queen = Card(Suit.SPADES, Rank.QUEEN)
    assert score_card(queen) == 13


def test_heart_scores_1():
    heart = Card(Suit.HEARTS, Rank.SIX)
    assert score_card(heart) == 1


def test_non_penalty_scores_0():
    card = Card(Suit.CLUBS, Rank.ACE)
    assert score_card(card) == 0


def test_score_trick_sums_penalties():
    cards = [
        Card(Suit.HEARTS, Rank.SIX),
        Card(Suit.HEARTS, Rank.SEVEN),
        Card(Suit.SPADES, Rank.QUEEN),
    ]
    assert score_trick(cards) == 15
