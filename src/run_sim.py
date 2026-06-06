from __future__ import annotations

import argparse
import sys
from pathlib import Path

SRC_DIR = Path(__file__).resolve().parent
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from simulations.run_report import BALANCE_RUN_COUNT, DEFAULT_RUN_COUNT, write_run_simulation_report


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Simule des runs complètes (Resilience + boutique)."
    )
    parser.add_argument(
        "--runs",
        type=int,
        default=None,
        help=f"Nombre de runs (défaut: {DEFAULT_RUN_COUNT}).",
    )
    parser.add_argument(
        "--profile",
        choices=("quick", "balance"),
        default="quick",
        help=f"quick={DEFAULT_RUN_COUNT}, balance={BALANCE_RUN_COUNT}.",
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=42,
        help="Seed de base.",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("debug_reports/run_simulation.md"),
        help="Fichier Markdown de sortie.",
    )
    parser.add_argument(
        "--quiet",
        action="store_true",
        help="Pas de progression sur stderr.",
    )
    args = parser.parse_args()

    if args.profile == "balance":
        run_count = args.runs if args.runs is not None else BALANCE_RUN_COUNT
        output = args.output if args.output.name != "run_simulation.md" else Path(
            "debug_reports/run_balance_500.md"
        )
    else:
        run_count = args.runs if args.runs is not None else DEFAULT_RUN_COUNT
        output = args.output

    print(f"Simulation run: {run_count} runs (seed={args.seed})...")
    batch = write_run_simulation_report(
        output_path=output,
        run_count=run_count,
        base_seed=args.seed,
        show_progress=not args.quiet,
    )
    completed = sum(1 for run in batch.runs if run.completed)
    print(f"Terminé: {completed}/{run_count} runs OK")
    print(f"Rapport: {output.resolve()}")


if __name__ == "__main__":
    main()
