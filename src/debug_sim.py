from __future__ import annotations

import argparse
import sys
from pathlib import Path

SRC_DIR = Path(__file__).resolve().parent
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from simulations.balance_profile import BALANCE_GAME_COUNT, DEFAULT_GAME_COUNT
from simulations.report import write_simulation_report


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Lance des manches automatiques avec l'avatar de debug."
    )
    parser.add_argument(
        "--games",
        type=int,
        default=None,
        help=f"Nombre de manches (défaut: {DEFAULT_GAME_COUNT}).",
    )
    parser.add_argument(
        "--profile",
        choices=("quick", "balance"),
        default="quick",
        help=f"quick={DEFAULT_GAME_COUNT} manches, balance={BALANCE_GAME_COUNT} manches.",
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=42,
        help="Seed de base pour les donnes.",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("debug_reports/simulation.md"),
        help="Fichier Markdown de sortie.",
    )
    parser.add_argument(
        "--detail",
        action="store_true",
        help="Inclure le tableau manche par manche (déconseillé pour 1000+).",
    )
    parser.add_argument(
        "--quiet",
        action="store_true",
        help="Pas de progression sur stderr.",
    )
    args = parser.parse_args()

    if args.profile == "balance":
        game_count = args.games if args.games is not None else BALANCE_GAME_COUNT
        output = args.output if args.output.name != "simulation.md" else Path(
            "debug_reports/balance_1000.md"
        )
    else:
        game_count = args.games if args.games is not None else DEFAULT_GAME_COUNT
        output = args.output

    print(f"Simulation: {game_count} manches (seed={args.seed})...")
    batch = write_simulation_report(
        output_path=output,
        game_count=game_count,
        base_seed=args.seed,
        include_detail_table=True if args.detail else None,
        show_progress=not args.quiet,
    )

    completed = sum(1 for round_result in batch.rounds if round_result.completed)
    print(f"Terminé: {completed}/{game_count} manches OK")
    print(f"Rapport: {output.resolve()}")


if __name__ == "__main__":
    main()
