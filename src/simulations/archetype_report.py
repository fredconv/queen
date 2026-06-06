from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path

from core.resilience import RESILIENCE_LIMIT
from simulations.archetype_simulation import (
    BALANCE_ARCHETYPE_RUN_COUNT,
    DEFAULT_ARCHETYPE_RUN_COUNT,
    ArchetypeComparisonResult,
    run_archetype_comparison,
)
from simulations.build_ecology import compute_global_build_ecology
from simulations.pressure_metrics import compute_pressure_metrics
from simulations.run_archetypes import ARCHETYPE_LABELS, RunArchetype
from simulations.trajectory_highlights import (
    build_seed_trajectories,
    select_trajectory_highlights,
)


def render_archetype_markdown_report(comparison: ArchetypeComparisonResult) -> str:
    timestamp = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")

    lines = [
        "# Rapport archétypes de run — Queen of Spades",
        "",
        f"- Généré le : **{timestamp}**",
        f"- Runs par archétype : **{comparison.run_count}**",
        f"- Seed de base : **{comparison.base_seed}**",
        f"- Resilience limite : **{RESILIENCE_LIMIT}**",
        "",
        "## Question testée",
        "",
        "Une stratégie locale optimale reste-t-elle optimale sur une run complète ?",
        "",
        "## Comparaison des profils",
        "",
        "| Profil | Manches | Or | Or/manche | Power | Reliques | Avg pen. | σ pen. | Collapse | Runs courtes | Comeback | Chelem alert | Chelem OK | Perm. Heat | Max |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]

    for archetype in RunArchetype:
        stats = comparison.profiles.get(archetype)
        if stats is None:
            continue
        label = ARCHETYPE_LABELS[archetype]
        perm_heat = (
            stats.avg_crimson_contract_heat
            if archetype == RunArchetype.GREED
            else stats.avg_black_crown_heat
            if archetype == RunArchetype.PREDATOR
            else 0.0
        )
        lines.append(
            f"| **{label}** "
            f"| {stats.avg_rounds_survived:.2f} "
            f"| {stats.avg_gold:.1f} "
            f"| {stats.avg_gold_per_round:.1f} "
            f"| {stats.power_index:.0f} "
            f"| {stats.avg_relics:.2f} "
            f"| {stats.avg_penalties_per_round:.2f} "
            f"| {stats.avg_penalty_std:.2f} "
            f"| {stats.late_collapse_rate:.1%} "
            f"| {stats.short_run_rate:.1%} "
            f"| {stats.comeback_rate:.1%} "
            f"| {stats.avg_chelem_alerts:.2f} "
            f"| {stats.avg_chelem_success:.2f} "
            f"| {perm_heat:.1f} "
            f"| {stats.max_rounds_survived} |"
        )

    lines.extend(
        [
            "",
            "### Légende",
            "",
            "- **Power** : or total + reliques × 20 (proxy scaling build).",
            "- **Or/manche** : courbe économique par manche survivée.",
            "- **Collapse** : part de manches avec ≥ 5 pénalités sur les plis 7–9.",
            "- **Runs courtes** : run terminée en ≤ 4 manches (Resilience).",
            "- **Comeback** : avg pénalités baisse entre 1er et dernier tiers de la run (≥ 6 manches).",
            "- **Chelem alert / OK** : alertes Chelem et chelems réussis du RunPlayer par run.",
            "- **Perm. Heat** : Heat permanent cumulé (Crimson Contract / Black Crown).",
            "",
            "## Reliques multiplicateurs",
            "",
            "- **Velvet Ledger** (Passive) : +2 or si manche terminée avec ≤ 2 pénalités.",
            "- **Crimson Contract** (Greed) : Blood Pact ×2, +1 Heat permanent par trigger.",
            "- **Black Crown** (Predator T1) : +5 or et +1 Heat permanent par alerte Chelem, +25 or si Chelem réussi.",
            "",
            "## Reliques tier-2 (build-defining)",
            "",
            "- **Ivory Clock** (Passive) : tous les 3 manches ≤2 pénalités → +1 Resilience max.",
            "- **Golden Teeth** (Greed) : achats boutique +25% coût, +15 or immédiat par achat.",
            "- **Red Feast** (Predator) : Cœurs valent +2 pénalités, +3 or par Cœur capturé.",
            "",
            "## Lecture design",
            "",
            "- **Passive** : Velvet Ledger + Ivory Clock — marathon maîtrisé, scaling lent.",
            "- **Greed** : Crimson Contract + Golden Teeth — snowball toxique, Heat social.",
            "- **Predator** : Black Crown + Red Feast — all-in Cœurs, spikes violents.",
            "",
            "Même seed par run index → comparaison pair-à-pair équitable entre profils.",
        ]
    )

    highlights = select_trajectory_highlights(build_seed_trajectories(comparison))
    if highlights:
        lines.extend(
            [
                "",
                "## Trajectory highlights",
                "",
                "Seeds où les archétypes divergent le plus — narration systémique.",
                "",
                "| Seed | Passive | Greed | Predator | Or (P/G/Pr) | Story |",
                "|---:|---:|---:|---:|---|---|",
            ]
        )
        for item in highlights:
            gold_summary = f"{item.passive_gold}/{item.greed_gold}/{item.predator_gold}"
            lines.append(
                f"| **{item.seed}** "
                f"| {item.passive_rounds} "
                f"| {item.greed_rounds} "
                f"| {item.predator_rounds} "
                f"| {gold_summary} "
                f"| {item.story} |"
            )

    lines.extend(
        [
            "",
            "## Power curve (proxy)",
            "",
            "| Profil | Or/manche | Power index | Scaling vs survie |",
            "|---|---:|---:|---|",
        ]
    )

    for archetype in RunArchetype:
        stats = comparison.profiles.get(archetype)
        if stats is None:
            continue
        if stats.avg_rounds_survived >= 12 and stats.power_index < 95:
            scaling = "Survie stérile"
        elif stats.power_index >= 165:
            scaling = "Fort scaling"
        elif stats.late_collapse_rate >= 0.15:
            scaling = "Variance / spike"
        else:
            scaling = "Équilibré"
        lines.append(
            f"| **{ARCHETYPE_LABELS[archetype]}** "
            f"| {stats.avg_gold_per_round:.1f} "
            f"| {stats.power_index:.0f} "
            f"| {scaling} |"
        )

    lines.extend(
        [
            "",
            "## Détail par profil",
            "",
        ]
    )

    for archetype in RunArchetype:
        stats = comparison.profiles.get(archetype)
        if stats is None:
            continue
        lines.append(f"### {ARCHETYPE_LABELS[archetype]}")
        lines.append("")
        lines.append(
            f"- Runs OK : **{stats.runs - stats.crashed_runs}/{stats.runs}** "
            f"({stats.crashed_runs} crash)."
        )
        lines.append(f"- Resilience finale moyenne : **{stats.avg_final_resilience:.1f}**")
        lines.append(f"- Chelem alertes / réussites : **{stats.avg_chelem_alerts:.2f}** / **{stats.avg_chelem_success:.2f}**")
        if archetype == RunArchetype.GREED:
            lines.append(f"- Crimson Contract Heat cumulé : **{stats.avg_crimson_contract_heat:.1f}**")
        if archetype == RunArchetype.PREDATOR:
            lines.append(f"- Black Crown Heat cumulé : **{stats.avg_black_crown_heat:.1f}**")
        lines.append(f"- Synergie build complète (T1+T2) : **{stats.avg_synergy_rate:.1%}**")
        lines.append(f"- Runaway / Hopeless : **{stats.runaway_rate:.1%}** / **{stats.hopeless_rate:.1%}**")
        lines.append(
            f"- Pressions : Table Talks **{stats.avg_table_talks:.1f}** | "
            f"Cold Eyes **{stats.avg_cold_eyes:.1f}** | "
            f"Hunger **{stats.avg_hunger_triggers:.1f}**"
        )
        lines.append(
            f"- Manches sous pression : **{stats.pressure_round_rate:.1%}** | "
            f"Social deaths : **{stats.social_death_rate:.1%}**"
        )
        if stats.avg_resilience_limit > 0 and archetype == RunArchetype.PASSIVE:
            lines.append(f"- Resilience max moyenne : **{stats.avg_resilience_limit:.1f}**")
        lines.append("")

    ecology = compute_global_build_ecology(comparison)
    lines.extend(
        [
            "## Build ecology",
            "",
            f"- Diversité de builds (global) : **{ecology.build_diversity:.2f}** builds uniques/run en moyenne.",
            f"- Synergie T1+T2 (global) : **{ecology.synergy_rate:.1%}**.",
            f"- Runaway runs (power ≥ 220) : **{ecology.runaway_rate:.1%}**.",
            f"- Hopeless runs (≤4 manches, power ≤ 70) : **{ecology.hopeless_rate:.1%}**.",
        ]
    )
    if ecology.dead_relics:
        lines.append(f"- Reliques jamais pickées : **{', '.join(ecology.dead_relics)}**.")
    else:
        lines.append("- Reliques jamais pickées : **aucune**.")

    lines.extend(["", "### Pick rate par relique (global)", ""])
    for relic_id, rate in sorted(ecology.relic_pick_rates.items(), key=lambda item: -item[1]):
        lines.append(f"- `{relic_id}` : **{rate:.1%}**")

    lines.append("")

    all_runs = []
    for runs in comparison.runs_by_archetype.values():
        all_runs.extend(runs)
    pressure = compute_pressure_metrics(all_runs)

    lines.extend(
        [
            "## Anti-build pressures",
            "",
            "La table réagit aux builds dangereux — sans nerf direct.",
            "",
            "| Événement | Effet | Anti-build |",
            "|---|---|---|",
            "| **The Table Talks** | Or ≥ 70 → +3 Heat manche suivante | Greed |",
            "| **Cold Eyes** | Moins de pénalités → Queen suspecte (+4 Heat) | Passive |",
            "| **Hunger at the Table** | Chelem Alert → +1 ciblage IA | Predator |",
            "",
            f"- Table Talks / run (global) : **{pressure.avg_table_talks:.2f}**",
            f"- Cold Eyes / run (global) : **{pressure.avg_cold_eyes:.2f}**",
            f"- Hunger / run (global) : **{pressure.avg_hunger:.2f}**",
            f"- Manches sous pression : **{pressure.pressure_round_rate:.1%}**",
            f"- Runaway rate (global) : **{pressure.runaway_rate:.1%}**",
            f"- Social deaths : **{pressure.social_death_rate:.1%}**",
            f"- Comeback après pression (≥8 manches) : **{pressure.comeback_after_pressure_rate:.1%}**",
            "",
        ]
    )

    return "\n".join(lines) + "\n"


def write_archetype_report(
    output_path: Path,
    run_count: int = DEFAULT_ARCHETYPE_RUN_COUNT,
    base_seed: int = 42,
    show_progress: bool = True,
) -> ArchetypeComparisonResult:
    import sys

    def progress_callback(_archetype: RunArchetype, current: int, total: int) -> None:
        if show_progress and total >= 50:
            print(f"  ... {current}/{total} runs x 3 profils", file=sys.stderr)

    comparison = run_archetype_comparison(
        run_count=run_count,
        base_seed=base_seed,
        progress_callback=progress_callback if show_progress else None,
    )
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(render_archetype_markdown_report(comparison), encoding="utf-8")
    return comparison
