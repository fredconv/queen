from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path

from core.ai import Personality
from core.metrics import PlayerBatchMetrics, aggregate_player_metrics
from simulations.balance_profile import (
    BALANCE_GAME_COUNT,
    DEFAULT_GAME_COUNT,
    DETAIL_TABLE_LIMIT,
    DOMINANCE_WIN_RATE,
    FAIR_WIN_RATE,
    PLAYER_NAMES,
)
from simulations.runner import BatchSimulationResult, run_batch_simulation


def _win_counts(rounds) -> dict[str, int]:
    counts: dict[str, int] = {}
    for round_result in rounds:
        if not round_result.completed or round_result.winner_name is None:
            continue
        counts[round_result.winner_name] = counts.get(round_result.winner_name, 0) + 1
    return counts


def _personality_label(name: str) -> str:
    mapping = {
        "Accountant": Personality.ACCOUNTANT.value,
        "Butcher": Personality.BUTCHER.value,
        "Widow": Personality.WIDOW.value,
        "DebugAvatar": "debug avatar",
    }
    return mapping.get(name, name)


def _format_metrics_table(batch_metrics: dict[str, PlayerBatchMetrics]) -> list[str]:
    lines = [
        "| Joueur | Win% | Avg pen. | σ pen. | Avg Heat | Plis | Cœurs | QoS | Chelem | Collapse |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]

    for name in PLAYER_NAMES:
        stats = batch_metrics.get(name)
        if stats is None or stats.rounds == 0:
            continue
        lines.append(
            f"| **{name}** "
            f"| {stats.win_rate:.1%} "
            f"| {stats.avg_penalties:.2f} "
            f"| {stats.penalty_std:.2f} "
            f"| {stats.avg_heat:.2f} "
            f"| {stats.avg_tricks_won:.2f} "
            f"| {stats.avg_hearts_taken:.2f} "
            f"| {stats.avg_queen_taken:.2f} "
            f"| {stats.chelem_alert_rate:.1%} "
            f"| {stats.late_collapse_rate:.1%} |"
        )

    return lines


def analyze_batch(batch: BatchSimulationResult) -> list[str]:
    """Produit une analyse textuelle en français."""
    completed = [round_result for round_result in batch.rounds if round_result.completed]
    lines: list[str] = []

    if not completed:
        lines.append("- Aucune manche terminée avec succès.")
        return lines

    win_counts = _win_counts(completed)
    completed_count = len(completed)
    batch_metrics = aggregate_player_metrics(completed, PLAYER_NAMES)

    lines.append(
        f"- Manches terminées : **{completed_count}/{batch.game_count}** "
        f"({len(batch.crashed_games)} échec(s))."
    )

    lines.append("- Taux de victoire (moins de pénalités) :")
    for name, wins in sorted(win_counts.items(), key=lambda item: (-item[1], item[0])):
        rate = wins / completed_count
        label = _personality_label(name)
        flag = " ⚠️ dominant" if name != "DebugAvatar" and rate >= DOMINANCE_WIN_RATE else ""
        lines.append(f"  - **{name}** ({label}) : {wins}/{completed_count} ({rate:.0%}){flag}")

    ai_names = ["Accountant", "Butcher", "Widow"]
    dominant_ais = [
        name
        for name in ai_names
        if win_counts.get(name, 0) / completed_count >= DOMINANCE_WIN_RATE
    ]
    if dominant_ais:
        lines.append(
            f"- ⚠️ Passivité / optimisation : **{', '.join(dominant_ais)}** "
            f"domine(nt) (≥ {DOMINANCE_WIN_RATE:.0%}). "
            "Signal typique d'une stratégie d'évitement trop rentable."
        )
    else:
        lines.append("- Équilibre victoires : aucune IA ne dépasse le seuil de dominance.")

    lines.append("- Pénalités moyennes et variance (σ) :")
    for name in PLAYER_NAMES:
        stats = batch_metrics.get(name)
        if stats and stats.rounds:
            lines.append(
                f"  - **{name}** : avg **{stats.avg_penalties:.2f}**, σ **{stats.penalty_std:.2f}**"
            )

    chelem_alerts = sum(
        sum(player.chelem_alerts for player in round_result.player_metrics.values())
        for round_result in completed
    )
    chelem_success = sum(
        sum(1 for player in round_result.player_metrics.values() if player.chelem_success)
        for round_result in completed
    )
    lines.append(
        f"- Chelem : **{chelem_alerts}** alertes / **{chelem_success}** réussites "
        f"({chelem_alerts / completed_count:.1f} alertes/manche en moyenne)."
    )
    if chelem_alerts / completed_count >= 0.8:
        lines.append(
            "- ⚠️ Alertes Chelem très fréquentes : OK pour la tension, "
            "mais le vrai chelem réussi doit rester rare."
        )

    gold_avg = sum(round_result.gold for round_result in completed) / completed_count
    butcher_heat = sum(round_result.butcher_heat_dumps for round_result in completed)
    widow_heat = sum(round_result.widow_heat_punish for round_result in completed)
    lines.append(
        f"- Blood Pact (DebugAvatar) : **{gold_avg:.1f}** or/manche en moyenne."
    )
    lines.append(
        f"- Heat — dumps Butcher : **{butcher_heat}** | punitions Widow : **{widow_heat}**."
    )

    stats = batch.avatar_stats
    lines.append("- Robustesse avatar debug :")
    lines.append(
        f"  - illégales tentées/bloquées : **{stats.illegal_card_attempts}** / "
        f"**{stats.illegal_card_blocked}**"
    )

    if batch.crashed_games:
        lines.append("- Erreurs / crashes :")
        for round_result in batch.crashed_games[:10]:
            detail = round_result.crash_error or "Manche incomplète"
            lines.append(f"  - Seed **{round_result.seed}** : {detail}")
        if len(batch.crashed_games) > 10:
            lines.append(f"  - ... et {len(batch.crashed_games) - 10} autres.")
    else:
        lines.append("- Aucun crash détecté.")

    return lines


def render_markdown_report(
    batch: BatchSimulationResult,
    include_detail_table: bool | None = None,
) -> str:
    """Génère le rapport Markdown complet."""
    if include_detail_table is None:
        include_detail_table = batch.game_count <= DETAIL_TABLE_LIMIT

    timestamp = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    analysis = analyze_batch(batch)
    completed = [
        round_result for round_result in batch.rounds if batch.rounds and round_result.completed
    ]
    batch_metrics = aggregate_player_metrics(completed, PLAYER_NAMES)

    lines = [
        "# Rapport de simulation debug — Queen of Spades",
        "",
        f"- Généré le : **{timestamp}**",
        f"- Manches simulées : **{batch.game_count}**",
        f"- Seed de base : **{batch.base_seed}**",
        "",
        "## Synthèse",
        "",
        *analysis,
        "",
        "## Métriques par joueur",
        "",
        *_format_metrics_table(batch_metrics),
        "",
        "### Légende",
        "",
        "- **σ pen.** : écart-type des pénalités (variance / swings).",
        "- **Chelem alert** : déclenchement à 5+ Cœurs capturés.",
        "- **Chelem OK** : capture des 9 Cœurs du jeu express.",
        "- **Effondrement** : ≥ 5 pénalités sur les plis 7–9.",
    ]

    if include_detail_table:
        lines.extend(
            [
                "",
                "## Détail par manche",
                "",
                "| # | Seed | Vainqueur | Pénalités | Or | Chelem | Statut |",
                "|---:|---:|---|---|---:|---:|---|",
            ]
        )

        for index, round_result in enumerate(batch.rounds, start=1):
            if not round_result.completed:
                status = f"ERREUR: {round_result.crash_error or 'incomplete'}"
                lines.append(
                    f"| {index} | {round_result.seed} | - | - | - | - | {status} |"
                )
                continue

            penalties = ", ".join(
                f"{name}={points}"
                for name, points in sorted(round_result.penalties.items())
            )
            chelem = len(round_result.chelem_alerts)
            lines.append(
                f"| {index} | {round_result.seed} | {round_result.winner_name} "
                f"| {penalties} | {round_result.gold} | {chelem} | OK |"
            )
    else:
        lines.extend(
            [
                "",
                f"*Tableau détaillé omis ({batch.game_count} manches > {DETAIL_TABLE_LIMIT}). "
                "Relancer avec `--detail` si besoin.*",
            ]
        )

    lines.extend(
        [
            "",
            "## Notes design",
            "",
            "- **Vainqueur** = moins de pénalités sur la manche.",
            f"- Seuil dominance IA : **{DOMINANCE_WIN_RATE:.0%}** (équitable ~**{FAIR_WIN_RATE:.0%}**).",
            "- Un jeu fun n'est pas parfaitement équilibré : viser chaos contrôlé + retournements.",
            "- Prochaines pistes : run structure, Blood Pact → génère Heat, boss anti-passivité, boutique.",
        ]
    )

    return "\n".join(lines) + "\n"


def write_simulation_report(
    output_path: Path,
    game_count: int = DEFAULT_GAME_COUNT,
    base_seed: int = 42,
    include_detail_table: bool | None = None,
    show_progress: bool = True,
) -> BatchSimulationResult:
    """Lance la simulation et écrit le rapport Markdown."""
    import sys

    def progress_callback(current: int, total: int) -> None:
        if show_progress and total >= 100:
            print(f"  ... {current}/{total} manches", file=sys.stderr)

    batch = run_batch_simulation(
        game_count=game_count,
        base_seed=base_seed,
        progress_callback=progress_callback if show_progress else None,
    )
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(
        render_markdown_report(batch, include_detail_table=include_detail_table),
        encoding="utf-8",
    )
    return batch
