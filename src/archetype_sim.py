from __future__ import annotations

import argparse
import sys
from pathlib import Path

SRC_DIR = Path(__file__).resolve().parent
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from simulations.archetype_report import write_archetype_report
from simulations.archetype_simulation import BALANCE_ARCHETYPE_RUN_COUNT, DEFAULT_ARCHETYPE_RUN_COUNT


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Compare Passive / Greed / Predator sur des runs complètes."
    )
    parser.add_argument(
        "--runs",
        type=int,
        default=None,
        help=f"Runs par archétype (défaut: {DEFAULT_ARCHETYPE_RUN_COUNT}).",
    )
    parser.add_argument(
        "--profile",
        choices=("quick", "balance"),
        default="quick",
        help=f"quick={DEFAULT_ARCHETYPE_RUN_COUNT}, balance={BALANCE_ARCHETYPE_RUN_COUNT}.",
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
        default=Path("debug_reports/archetype_comparison.md"),
        help="Fichier Markdown de sortie.",
    )
    parser.add_argument(
        "--quiet",
        action="store_true",
        help="Pas de progression sur stderr.",
    )
    args = parser.parse_args()

    if args.profile == "balance":
        run_count = args.runs if args.runs is not None else BALANCE_ARCHETYPE_RUN_COUNT
        output = (
            args.output
            if args.output.name != "archetype_comparison.md"
            else Path("debug_reports/archetype_balance_200.md")
        )
    else:
        run_count = args.runs if args.runs is not None else DEFAULT_ARCHETYPE_RUN_COUNT
        output = args.output

    print(f"Archétypes: {run_count} runs x 3 profils (seed={args.seed})...")
    write_archetype_report(
        output_path=output,
        run_count=run_count,
        base_seed=args.seed,
        show_progress=not args.quiet,
    )
    print(f"Rapport: {output.resolve()}")


if __name__ == "__main__":
    main()
