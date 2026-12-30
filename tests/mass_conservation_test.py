"""Regression guard for the FP32 lattice-weight mass bias.

Runs the runtime solver for 1000 steps and bounds the per-step mass change
introduced by collision. On the RTX 4060 Laptop this configuration measured
+0.006845 with rounded FP32 weights and -0.000326 with divided weights.
"""
import csv
import math
import subprocess
import sys
import tempfile
from pathlib import Path

STEPS = 1000
MAX_ABS_COLLISION_DELTA = 0.002


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: mass_conservation_test.py <genesis_cfd>")

    with tempfile.TemporaryDirectory() as tmp:
        output = Path(tmp) / "mass"
        subprocess.run(
            [
                sys.argv[1],
                "--nx", "1024",
                "--ny", "512",
                "--chord", "128",
                "--re", "1000",
                "--steps", str(STEPS),
                "--output", str(output),
            ],
            check=True,
        )

        with (output / "mass_budget.csv").open(newline="") as stream:
            rows = list(csv.DictReader(stream))

    if not rows or int(rows[-1]["step"]) != STEPS:
        raise SystemExit("[FAIL] missing mass budget sample")

    delta = float(rows[-1]["collision_delta"])

    if not math.isfinite(delta) or abs(delta) > MAX_ABS_COLLISION_DELTA:
        raise SystemExit(
            f"[FAIL] collision_delta={delta:.6g}, "
            f"limit={MAX_ABS_COLLISION_DELTA}"
        )

    print(f"[PASS] collision_delta={delta:.6g}")


if __name__ == "__main__":
    main()
