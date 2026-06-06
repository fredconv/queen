from __future__ import annotations

from core.player import Player

# Formule configurable — Heat discriminant MVP.
CLEAN_PENALTY_THRESHOLD = 2
PERFECT_CLEAN_HEAT_BONUS = 6
CLEAN_HEAT_BONUS = 3
CHELEM_HEAT_BONUS = 5
GOLD_HEAT_DIVISOR = 10
BLOOD_PACT_HEAT_PER_TRIGGER = 1
QUEEN_MARKED_HEAT_BONUS = 4


def calculate_heat(player: Player) -> int:
    """Calcule le Heat d'un joueur à un instant donné de la manche."""
    heat = 0

    if player.penalty_points == 0:
        heat += PERFECT_CLEAN_HEAT_BONUS
    elif player.penalty_points <= CLEAN_PENALTY_THRESHOLD:
        heat += CLEAN_HEAT_BONUS

    if player.chelem_alert_shown:
        heat += CHELEM_HEAT_BONUS

    heat += player.gold // GOLD_HEAT_DIVISOR
    heat += player.blood_pact_triggers * BLOOD_PACT_HEAT_PER_TRIGGER
    heat += player.permanent_heat
    heat += player.round_heat_bonus
    heat += player.targeting_pressure
    if player.queen_marked:
        heat += QUEEN_MARKED_HEAT_BONUS
    return heat


def highest_heat_player(players: list[Player]) -> Player | None:
    """Retourne le joueur avec le plus de Heat (None si liste vide)."""
    if not players:
        return None
    # En cas d'égalité : cible le joueur le plus propre (anti-passivité).
    return max(players, key=lambda player: (calculate_heat(player), -player.penalty_points))


def is_highest_heat_player(player: Player, players: list[Player]) -> bool:
    """Indique si le joueur est la cible Heat la plus chaude du tableau."""
    heat_target = highest_heat_player(players)
    return heat_target is not None and heat_target.name == player.name and calculate_heat(player) > 0
