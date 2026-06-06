from __future__ import annotations

from core.card import Card


def parse_card_choice(raw: str, legal: list[Card]) -> tuple[Card | None, str | None]:
    """Valide un choix numérique de carte. Retourne (carte, message d'erreur)."""
    if not legal:
        return None, "No legal plays available."

    if not raw.isdigit():
        return None, "Enter a number."

    choice = int(raw)
    if 1 <= choice <= len(legal):
        return legal[choice - 1], None

    return None, f"Choose a number between 1 and {len(legal)}."


def prompt_human_card(player, state) -> Card:
    """Demande au joueur humain de choisir une carte légale."""
    from core.card import sort_cards
    from core.player import Player
    from core.trick import TrickState, get_legal_plays

    assert isinstance(player, Player)
    assert isinstance(state, TrickState)

    legal = sort_cards(get_legal_plays(player.hand, state.led_suit))

    print("\nYour hand:")
    for index, card in enumerate(player.sorted_hand(), start=1):
        marker = " *" if card in legal else ""
        print(f"  {index:2}. {card}{marker}")

    print("\nLegal plays:")
    for index, card in enumerate(legal, start=1):
        print(f"  {index}. {card}")

    while True:
        raw = input(f"Choose a card (1-{len(legal)}): ").strip()
        card, error = parse_card_choice(raw, legal)
        if card is not None:
            return card
        print(error)
