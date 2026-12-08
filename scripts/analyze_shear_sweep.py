import csv
import math
import statistics
import struct
from pathlib import Path
from collections import defaultdict


CASES = {
    "baseline":       (0.52304,  0.02),
    "reversed":       (0.52304, -0.02),
    "high_amplitude": (0.52304,  0.05),
    "medium_tau":     (0.55,     0.02),
    "low_tau":        (0.51,     0.02),
    "high_tau":       (0.60,     0.02),
}

MODELS = {
    "zero_centered_fp64_compute",
    "zero_centered_conservative_fp32",
}

CONSERVATION_LIMIT = 1e-4
VISCOSITY_LIMIT = 1.0
FIELD_LIMIT = 0.01

K = 2 * math.pi * 4 / 256

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "validation" / "shear_sweep_v1"


def fp32(value):
    return struct.unpack(
        "f", struct.pack("f", value)
    )[0]


def read_results(path):
    groups = defaultdict(list)

    with path.open() as f:
        for row in csv.DictReader(f):
            model = row.pop("model")

            groups[model].append({
                key: float(value)
                for key, value in row.items()
            })

    if set(groups) != MODELS:
        raise RuntimeError(f"Incomplete models: {path}")

    for name, rows in groups.items():
        if [r["step"] for r in rows] != list(
            range(0, 12001, 500)
        ):
            raise RuntimeError(
                f"Incomplete experiment: {path}, {name}"
            )

        if not all(
            math.isfinite(value)
            for row in rows
            for value in row.values()
        ):
            raise RuntimeError(
                f"Non-finite diagnostic: {path}, {name}"
            )

    return groups


def maximum(rows, key):
    return max(abs(r[key]) for r in rows)


results = {}

for case, (tau, initial_amplitude) in CASES.items():
    groups = read_results(OUTPUT / f"{case}.csv")
    results[case] = groups

    omega = fp32(1.0 / fp32(tau))
    nu = (1.0 / omega - 0.5) / 3.0

    print(f"\n{'=' * 70}")
    print(f"CASE: {case}")
    print(f"Tau: {tau}")
    print(f"Initial amplitude: {initial_amplitude}")
    print(f"Analytical viscosity: {nu:.12g}")

    for model, rows in groups.items():
        fit = [
            r for r in rows
            if r["step"] >= 1000
        ]

        ratios = [
            r["amplitude"] / initial_amplitude
            for r in fit
        ]

        if any(r <= 0 for r in ratios):
            raise RuntimeError(
                f"Unexpected amplitude sign: {case}, {model}"
            )

        slope, intercept = statistics.linear_regression(
            [r["step"] for r in fit],
            [math.log(r) for r in ratios]
        )

        measured_nu = -slope / (K * K)

        viscosity_error = abs(
            measured_nu / nu - 1
        ) * 100

        l2 = maximum(rows, "normalized_l2")

        min_f = min(
            r["min_population"] for r in rows
        )

        dm = maximum(rows, "mass_delta")
        dx = maximum(rows, "momentum_x_delta")
        dy = maximum(rows, "momentum_y_delta")

        final = rows[-1]

        physics_pass = (
            viscosity_error <= VISCOSITY_LIMIT
            and l2 <= FIELD_LIMIT
            and min_f > 0
        )

        conservation_pass = (
            max(dm, dx, dy) <= CONSERVATION_LIMIT
        )

        print(f"\n--- {model} ---")
        print(f"Measured viscosity : {measured_nu:.12g}")
        print(f"Viscosity error (%) : {viscosity_error:.9g}")
        print(f"Maximum L2         : {l2:.9g}")
        print(f"Minimum population : {min_f:.12g}")

        print(f"Maximum |dM|       : {dm:.12g}")
        print(f"Maximum |dPx|      : {dx:.12g}")
        print(f"Maximum |dPy|      : {dy:.12g}")

        print(f"Final signed dM    : {final['mass_delta']:+.12g}")
        print(f"Final signed dPx   : {final['momentum_x_delta']:+.12g}")
        print(f"Final signed dPy   : {final['momentum_y_delta']:+.12g}")

        print(f"Max transverse uy  : {maximum(rows, 'max_abs_uy'):.12g}")

        print(
            "Analytical criteria:",
            "PASS" if physics_pass else "FAIL"
        )

        print(
            "Conservation target:",
            "PASS" if conservation_pass else "FAIL"
        )


print("\n===== SIGN REVERSAL ANALYSIS =====")

for model in sorted(MODELS):
    positive = results["baseline"][model]
    negative = results["reversed"][model]

    amplitude_symmetry = max(
        abs(a["amplitude"] + b["amplitude"])
        for a, b in zip(positive, negative)
    )

    momentum_symmetry = max(
        abs(
            a["momentum_x_delta"]
            + b["momentum_x_delta"]
        )
        for a, b in zip(positive, negative)
    )

    print(f"\n--- {model} ---")
    print(f"Amplitude symmetry residual: {amplitude_symmetry:.12g}")
    print(f"Momentum symmetry residual : {momentum_symmetry:.12g}")
    print(f"Positive final dPx: {positive[-1]['momentum_x_delta']:+.12g}")
    print(f"Negative final dPx: {negative[-1]['momentum_x_delta']:+.12g}")


print("\n===== HISTORICAL BASELINE REGRESSION =====")

historical = read_results(
    ROOT / "validation" / "shear_wave_baseline.csv"
)

for model in sorted(MODELS):
    previous = historical[model]
    current = results["baseline"][model]

    print(f"\n--- {model} ---")

    for key in previous[0]:
        if key == "step":
            continue

        difference = max(
            abs(a[key] - b[key])
            for a, b in zip(previous, current)
        )

        print(f"Maximum difference {key}: {difference:.12g}")
