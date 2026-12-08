import csv
import math
import struct
import statistics
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

SOURCES = [
    (4, "validation/shear_sweep_v1/high_amplitude.csv",
     "zero_centered_fp64_compute"),

    (5, "validation/shear_sweep_v1/high_amplitude.csv",
     "zero_centered_conservative_fp32"),

    (6, "validation/shear_pairwise_v1/high_amplitude.csv",
     "pairwise_residual_fp32"),

    (7, "validation/shear_pairwise_v1/high_amplitude.csv",
     "pairwise_full_fp32"),

    (8, "validation/shear_refinement_v1/high_amplitude.csv",
     "fp64_residual_single"),

    (9, "validation/shear_refinement_v1/high_amplitude.csv",
     "fp64_residual_double"),

    (10, "validation/shear_adaptive_v1/high_amplitude.csv",
     "adaptive_moment_fp32_storage"),
]

def fp32(value):
    return struct.unpack(
        "f", struct.pack("f", value)
    )[0]


def load(path, model):
    rows = []

    with (ROOT / path).open() as f:
        for row in csv.DictReader(f):
            if row["model"] != model:
                continue

            rows.append({
                k: float(v)
                for k, v in row.items()
                if k != "model"
            })

    assert [r["step"] for r in rows] == list(
        range(0, 12001, 500)
    ), path

    assert all(
        math.isfinite(v)
        for r in rows
        for v in r.values()
    ), path

    return rows


omega = fp32(1 / fp32(0.52304))
nu = (1 / omega - 0.5) / 3
k = 2 * math.pi * 4 / 256

results = {}
acceptance = {}

print("Analytical viscosity:", nu)

for mode, path, model in SOURCES:
    rows = load(path, model)

    def maximum(key):
        return max(abs(r[key]) for r in rows)

    fit = [
        r for r in rows
        if r["step"] >= 1000
    ]

    assert all(r["amplitude"] > 0 for r in fit)

    slope, _ = statistics.linear_regression(
        [r["step"] for r in fit],
        [math.log(r["amplitude"]) for r in fit]
    )

    measured_nu = -slope / k**2

    nu_error = abs(
        measured_nu / nu - 1
    ) * 100

    dm = maximum("mass_delta")
    dx = maximum("momentum_x_delta")
    dy = maximum("momentum_y_delta")

    l2 = maximum("normalized_l2")

    min_f = min(
        r["min_population"] for r in rows
    )

    physics = (
        nu_error <= 1.0
        and l2 <= 0.01
        and min_f > 0
    )

    conservation = max(dm, dx, dy) <= 1e-4

    results[mode] = rows
    acceptance[mode] = physics and conservation

    print(f"\n===== MODE {mode} =====")
    print("Operator:", model)
    print(f"Max |dM|  : {dm:.12e}")
    print(f"Max |dPx| : {dx:.12e}")
    print(f"Max |dPy| : {dy:.12e}")
    print(f"Final dPx : {rows[-1]['momentum_x_delta']:+.12e}")
    print(f"Viscosity : {measured_nu:.12e}")
    print(f"Nu error  : {nu_error:.9f}%")
    print(f"Max L2    : {l2:.12e}")
    print(f"Min f     : {min_f:.12e}")

    print("Physics:", "PASS" if physics else "FAIL")
    print(
        "Conservation:",
        "PASS" if conservation else "FAIL"
    )

print("\n===== MODE 9 vs MODE 10 =====")

for key in (
    "mass_delta",
    "momentum_x_delta",
    "momentum_y_delta",
    "normalized_l2",
):
    old = max(abs(r[key]) for r in results[9])
    new = max(abs(r[key]) for r in results[10])

    if old > 0:
        improvement = 100 * (1 - new / old)
        print(f"{key}: {improvement:+.6f}% reduction")

print("\n===== MODE 10 HISTORY =====")

for r in results[10]:
    print(
        f"Step {int(r['step']):5d}: "
        f"dM={r['mass_delta']:+.9e} "
        f"dPx={r['momentum_x_delta']:+.9e} "
        f"dPy={r['momentum_y_delta']:+.9e}"
    )

print("\n===== PILOT REGRESSION =====")

with (
    ROOT / "validation/shear_adaptive_v1/pilot.csv"
).open() as f:
    pilot = [
        {k: float(v) for k, v in r.items() if k != "model"}
        for r in csv.DictReader(f)
    ]

assert [r["step"] for r in pilot] == [
    0, 500, 1000, 1500, 2000
]

full_prefix = results[10][:5]

for key in pilot[0]:
    delta = max(
        abs(a[key] - b[key])
        for a, b in zip(pilot, full_prefix)
    )

    print(f"{key}: maximum difference = {delta:.12e}")

print("\n===== FINAL ACCEPTANCE =====")

for mode, passed in acceptance.items():
    print(
        f"Mode {mode}:",
        "PASS" if passed else "FAIL"
    )
