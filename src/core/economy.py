from __future__ import annotations

from dataclasses import dataclass

from core.relics import RunState

BASE_ROUND_GOLD = 5

PLACEMENT_BONUS_BY_RANK = {
    1: 3,
    2: 2,
    3: 1,
}


def compute_mastery_bonus(round_penalties: int) -> int:
    """Bonus maîtrise selon les pénalités prises sur la manche."""
    if round_penalties <= 3:
        return 3
    if round_penalties <= 8:
        return 2
    if round_penalties <= 15:
        return 1
    return 0


def compute_placement_rank(all_penalties: dict[str, int], player_name: str) -> int:
    """Classement par pénalités croissantes (1 = moins de pénalités)."""
    player_penalties = all_penalties[player_name]
    return 1 + sum(1 for penalties in all_penalties.values() if penalties < player_penalties)


def compute_placement_bonus(all_penalties: dict[str, int], player_name: str) -> int:
    rank = compute_placement_rank(all_penalties, player_name)
    return PLACEMENT_BONUS_BY_RANK.get(rank, 0)


def compute_round_gold(
    round_penalties: int,
    all_penalties: dict[str, int],
    player_name: str,
) -> tuple[int, int, int, int]:
    """Retourne (total, base, placement, maîtrise)."""
    base = BASE_ROUND_GOLD
    placement = compute_placement_bonus(all_penalties, player_name)
    mastery = compute_mastery_bonus(round_penalties)
    return base + placement + mastery, base, placement, mastery


@dataclass(frozen=True)
class RoundGoldAward:
    amount: int
    base: int
    placement_bonus: int
    mastery_bonus: int


def award_round_gold(
    run_state: RunState,
    round_penalties: int,
    all_penalties: dict[str, int],
    player_name: str,
) -> RoundGoldAward:
    """Accorde de l'or en fin de manche (base + classement + maîtrise)."""
    total, base, placement, mastery = compute_round_gold(
        round_penalties,
        all_penalties,
        player_name,
    )
    run_state.gold += total
    return RoundGoldAward(
        amount=total,
        base=base,
        placement_bonus=placement,
        mastery_bonus=mastery,
    )
