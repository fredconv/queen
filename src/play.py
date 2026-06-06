from __future__ import annotations

import sys
from pathlib import Path

SRC_DIR = Path(__file__).resolve().parent
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))


def main() -> None:
    if len(sys.argv) > 1 and sys.argv[1] in {"--run", "run"}:
        from interfaces.terminal.run_main import main as run_main

        run_main()
        return

    from interfaces.terminal.main import main as round_main

    round_main()


if __name__ == "__main__":
    main()
