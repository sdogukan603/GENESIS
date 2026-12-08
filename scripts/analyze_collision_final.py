import csv
import math
import struct
import statistics
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

CASES = {
    "baseline":       (0.52304,  0.02),
    "reversed":       (0.52304, -0.02),
    "high_amplitude": (0.52304,  0.05),
    "medium_tau":     (0.55,     0.02),
    "low_tau":        (0.51,     0.02),
    "high_tau":       (0.60,     0.02),
}

SOURCES = [
    (
        4, "validation/shear_sweep_v1",
        "zero_centered_fp64_compute"
    ),
    (
        5, "validation/shear_sweep_v1",
        "zero_centered_conservative_fp32"
    ),
    (
        6, "validation/shear_pairwise_v1",
        "pairwise_residual_fp32"
    ),
    (
        7, "validation/shear_pairwise_v1",
        "pairwise_full_fp32"
    ),
    (
        8, "validation/shear_refinement_v1",
        "fp64_residual_single"
    ),
    (
        9, "validation/shear_refinement_v1",
        "fp64_residual_double"
    ),
    (
        10, "validation/shear_adaptive_v1",
        "adaptive_moment_fp32_storage"
    ),
]


def fp32(x):
    return struct.unpack("f", struct.pack("f", x))[0]


def load(path, model):
    with path.open() as f:
        rows = [
            {
                k: float(v)
                for k, v in row.items()
                if k != "model"
            }
            for row in csv.DictReader(f)
            if row["model"] == model
        ]

    assert [r["step"] for r in rows] == list(
        range(0, 12001, 500)
    ), path

    assert all(
        math.isfinite(v)
        for r in rows
        for v in r.values()
    ), path

    return rows


k = 2 * math.pi * 4 / 256

counts = defaultdict(int)
physics_counts = defaultdict(int)
worst = defaultdict(lambda: defaultdict(float))

results = {}

for case, (tau, amplitude) in CASES.items():
    omega = fp32(1 / fp32(tau))
    nu = (1 / omega - 0.5) / 3

    print(f"\n===== {case.upper()} =====")

    for mode, directory, model in SOURCES:
        rows = load(
            ROOT / directory / f"{case}.csv",
            model
        )

        results[mode, case] = rows

        fit = [
            r for r in rows
            if r["step"] >= 1000
        ]

        ratios = [
            r["amplitude"] / amplitude
            for r in fit
        ]

        assert all(x > 0 for x in ratios)

        slope, _ = statistics.linear_regression(
            [r["step"] for r in fit],
            [math.log(x) for x in ratios]
        )

        measured = -slope / k**2
        error = 100 * abs(measured / nu - 1)

        dm = max(
            abs(r["mass_delta"]) for r in rows
        )

        dx = max(
            abs(r["momentum_x_delta"]) for r in rows
        )

        dy = max(
            abs(r["momentum_y_delta"]) for r in rows
        )

        l2 = max(r["normalized_l2"] for r in rows)
        min_f = min(r["min_population"] for r in rows)

        physics = (
            error <= 1.0
            and l2 <= 0.01
            and min_f > 0
        )

        conservation = max(dm, dx, dy) <= 1e-4

        physics_counts[mode] += int(physics)

        counts[mode] += int(
            physics and conservation
        )

        for key, value in (
            ("mass", dm),
            ("momentum_x", dx),
            ("momentum_y", dy),
            ("viscosity_error", error),
            ("l2", l2),
        ):
            worst[mode][key] = max(
                worst[mode][key], value
            )

        print(
            f"Mode {mode:2d}: "
            f"M={dm:.6e} "
            f"Px={dx:.6e} "
            f"Py={dy:.6e} "
            f"nu_error={error:.6f}% "
            f"{'PASS' if physics and conservation else 'FAIL'}"
        )


print("\n===== FINAL ACCEPTANCE =====")

for mode in range(4, 11):
    print(
        f"Mode {mode:2d}: "
        f"Physics {physics_counts[mode]}/6 | "
        f"Combined {counts[mode]}/6"
    )


print("\n===== WORST CASE BY OPERATOR =====")

for mode in range(4, 11):
    print(f"\nMode {mode}")

    for key, value in worst[mode].items():
        print(f"  {key}: {value:.12e}")


print("\n===== SIGN REVERSAL =====")

for mode in range(4, 11):
    positive = results[mode, "baseline"]
    negative = results[mode, "reversed"]

    symmetry = max(
        abs(a["momentum_x_delta"] +
            b["momentum_x_delta"])
        for a, b in zip(positive, negative)
    )

    amplitude_symmetry = max(
        abs(a["amplitude"] + b["amplitude"])
        for a, b in zip(positive, negative)
    )

    print(
        f"Mode {mode:2d}: "
        f"Px symmetry={symmetry:.12e} "
        f"amplitude symmetry={amplitude_symmetry:.12e}"
    )


print("\n===== COLLISION PERFORMANCE =====")

path = (
    ROOT / "validation/collision_benchmark_v1"
    / "performance.csv"
)

performance = defaultdict(list)
seen = set()

with path.open() as f:
    for row in csv.DictReader(f):
        mode = int(row["mode"])
        repetition = int(row["repetition"])
        iterations = int(row["iterations"])
        value = float(row["mlups"])

        assert mode in range(4, 11)
        assert repetition in range(3)
        assert iterations == 1000
        assert math.isfinite(value) and value > 0

        key = (mode, repetition)

        assert key not in seen

        seen.add(key)
        performance[mode].append(value)

assert len(seen) == 21

medians = {}

for mode in range(4, 11):
    values = performance[mode]

    assert len(values) == 3

    median = statistics.median(values)
    medians[mode] = median

    print(
        f"Mode {mode:2d}: "
        f"median={median:.3f} MLUPS "
        f"min={min(values):.3f} "
        f"max={max(values):.3f}"
    )

print("\n===== MODE 10 PERFORMANCE COST =====")

for mode in (4, 5, 7, 9):
    ratio = medians[mode] / medians[10]

    print(
        f"Mode {mode} / Mode 10: "
        f"{ratio:.6f}x throughput ratio"
    )

print("\n===== MODE 10 FINAL STATUS =====")

print(
    "Analytical verification:",
    f"{physics_counts[10]}/6"
)

print(
    "Combined acceptance:",
    f"{counts[10]}/6"
)

print(
    "Median throughput:",
    f"{medians[10]:.3f} MLUPS"
)
