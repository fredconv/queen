from core.card import Card
from core.deck import CARDS_PER_PLAYER, PLAYERS_COUNT, build_express_deck, deal, shuffle_deck


def test_express_deck_has_36_cards():
    deck = build_express_deck()
    assert len(deck) == 36
    assert len({(card.suit, card.rank) for card in deck}) == 36


def test_shuffle_preserves_deck_size():
    deck = build_express_deck()
    shuffled = shuffle_deck(deck)
    assert len(shuffled) == 36


def test_deal_gives_nine_cards_to_each_player():
    deck = shuffle_deck(build_express_deck())
    hands = deal(deck, PLAYERS_COUNT)

    assert len(hands) == PLAYERS_COUNT
    assert all(len(hand) == CARDS_PER_PLAYER for hand in hands)

    dealt = [card for hand in hands for card in hand]
    assert len(dealt) == 36
    assert len({(card.suit, card.rank) for card in dealt}) == 36
