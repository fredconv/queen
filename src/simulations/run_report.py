from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path

from core.resilience import RESILIENCE_LIMIT
from simulations.run_sim import BatchRunSimulationResult, run_batch_run_simulation

DEFAULT_RUN_COUNT = 100
BALANCE_RUN_COUNT = 500


def _summarize_runs(batch: BatchRunSimulationResult) -> list[str]:
    completed = [run for run in batch.runs if run.completed]
    lines: list[str] = []

    if not completed:
        lines.append("- Aucune run terminée avec succès.")
        return lines

    lines.append(
        f"- Runs terminées : **{len(completed)}/{batch.run_count}** "
        f"({len(batch.crashed_runs)} échec(s))."
    )

    avg_rounds = sum(run.rounds_survived for run in completed) / len(completed)
    avg_resilience = sum(run.final_resilience for run in completed) / len(completed)
    avg_gold = sum(run.total_gold for run in completed) / len(completed)
    avg_relics = sum(run.relic_count for run in completed) / len(completed)
    avg_pen = sum(run.avg_penalties_per_round for run in completed) / len(completed)

    lines.append(f"- Resilience limite : **{RESILIENCE_LIMIT}**")
    lines.append(f"- Manches/run en moyenne : **{avg_rounds:.2f}**")
    lines.append(f"- Resilience finale moyenne : **{avg_resilience:.1f}**")
    lines.append(f"- Or total moyen : **{avg_gold:.1f}**")
    lines.append(f"- Reliques moyennes : **{avg_relics:.2f}**")
    lines.append(f"- Pénalités/run player par manche : **{avg_pen:.2f}**")

    end_reasons: dict[str, int] = {}
    for run in completed:
        end_reasons[run.end_reason] = end_reasons.get(run.end_reason, 0) + 1
    lines.append("- Fin de run :")
    for reason, count in sorted(end_reasons.items()):
        lines.append(f"  - **{reason}** : {count}/{len(completed)}")

    return lines


def render_run_markdown_report(batch: BatchRunSimulationResult) -> str:
    timestamp = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    analysis = _summarize_runs(batch)

    lines = [
        "# Rapport de simulation run — Queen of Spades",
        "",
        f"- Généré le : **{timestamp}**",
        f"- Runs simulées : **{batch.run_count}**",
        f"- Seed de base : **{batch.base_seed}**",
        "",
        "## Synthèse run",
        "",
        *analysis,
        "",
        "## Hypothèse testée",
        "",
        "- Jouer safe sur une manche isolée ≠ scaler sur une run complète.",
        "- Resilience punit l'évitement prolongé ; l'or récompense le risque pris.",
        "- Blood Pact / Thick Skin via boutique simple (2 choix ou skip).",
        "",
        "## Métriques run (par run)",
        "",
        "| # | Seed | Manches | Resilience | Or | Reliques | Avg pen./manche | Fin |",
        "|---:|---:|---:|---:|---:|---:|---:|---|",
    ]

    for index, run in enumerate(batch.runs[:50], start=1):
        if not run.completed:
            lines.append(
                f"| {index} | {run.seed} | - | - | - | - | - | ERREUR |"
            )
            continue
        lines.append(
            f"| {index} | {run.seed} | {run.rounds_survived} | {run.final_resilience} "
            f"| {run.total_gold} | {run.relic_count} | {run.avg_penalties_per_round:.2f} "
            f"| {run.end_reason} |"
        )

    if len(batch.runs) > 50:
        lines.append("")
        lines.append(f"*Tableau tronqué ({len(batch.runs)} runs > 50).*")

    return "\n".join(lines) + "\n"


def write_run_simulation_report(
    output_path: Path,
    run_count: int = DEFAULT_RUN_COUNT,
    base_seed: int = 42,
    show_progress: bool = True,
) -> BatchRunSimulationResult:
    import sys

    def progress_callback(current: int, total: int) -> None:
        if show_progress and total >= 50:
            print(f"  ... {current}/{total} runs", file=sys.stderr)

    batch = run_batch_run_simulation(
        run_count=run_count,
        base_seed=base_seed,
        progress_callback=progress_callback if show_progress else None,
    )
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(render_run_markdown_report(batch), encoding="utf-8")
    return batch
