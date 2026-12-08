import csv
import math
import struct
from collections import defaultdict
from pathlib import Path

CX = (0, 1, 0, -1, 0, 1, -1, -1, 1)
CY = (0, 0, 1, 0, -1, 1, 1, -1, -1)

ROOT = Path(__file__).resolve().parents[1]

PATH = ROOT / "validation/collision_audit_v1/population_snapshots.csv"


def fp32(x):
    return struct.unpack("f", struct.pack("f", x))[0]


def residual(before, after):
    d = [a - b for a, b in zip(before, after)]

    return (
        math.fsum(d),
        math.fsum(v * c for v, c in zip(d, CX)),
        math.fsum(v * c for v, c in zip(d, CY)),
    )


def second_moments(before, after):
    d = [a - b for a, b in zip(after, before)]

    return (
        math.fsum(d[i] * CX[i]**2 for i in range(9)),
        math.fsum(d[i] * CY[i]**2 for i in range(9)),
        math.fsum(d[i] * CX[i] * CY[i] for i in range(9)),
    )


def correct(before, after, method):
    rm, rx, ry = residual(before, after)

    post = after.copy()

    post[0] = fp32(post[0] + rm)

    if method == "axial":
        post[1] = fp32(post[1] + rx / 2)
        post[3] = fp32(post[3] - rx / 2)

        post[2] = fp32(post[2] + ry / 2)
        post[4] = fp32(post[4] - ry / 2)

    elif method == "diagonal":
        for q in (5, 6, 7, 8):
            correction = (
                CX[q] * rx + CY[q] * ry
            ) / 4

            post[q] = fp32(post[q] + correction)

    return post


results = defaultdict(list)
counts = defaultdict(lambda: defaultdict(int))

with PATH.open() as f:
    for row in csv.DictReader(f):
        before = [
            fp32(float(row[f"in{q}"]))
            for q in range(9)
        ]

        after = [
            fp32(float(row[f"out{q}"]))
            for q in range(9)
        ]

        assert all(
            math.isfinite(v)
            for v in before + after
        )

        original = residual(before, after)

        candidates = {
            "baseline": after,
            "axial": correct(before, after, "axial"),
            "diagonal": correct(before, after, "diagonal"),
        }

        for name, post in candidates.items():
            r = residual(before, post)
            stress = second_moments(after, post)

            results[name].append((r, stress))

            counts[name]["cells"] += 1

            if post == after:
                counts[name]["unchanged"] += 1

            if abs(r[1]) < abs(original[1]):
                counts[name]["x_improved"] += 1

            elif abs(r[1]) > abs(original[1]):
                counts[name]["x_worsened"] += 1

            if abs(r[1]) == 0:
                counts[name]["x_exact"] += 1

            if max(map(abs, r)) == 0:
                counts[name]["all_exact"] += 1


assert results, "No population snapshots"

for name, rows in results.items():
    print(f"\n===== {name.upper()} =====")

    for i, quantity in enumerate(("M", "Px", "Py")):
        values = [r[i] for r, _ in rows]

        print(
            f"Max |d{quantity}|: "
            f"{max(map(abs, values)):.12e}"
        )

        print(
            f"Sum |d{quantity}|: "
            f"{math.fsum(map(abs, values)):.12e}"
        )

    print(
        "Maximum second moment perturbation:",
        f"{max(abs(v) for _, s in rows for v in s):.12e}"
    )

    total = counts[name]["cells"]

    for key in (
        "unchanged",
        "x_improved",
        "x_worsened",
        "x_exact",
        "all_exact",
    ):
        value = counts[name][key]

        print(
            f"{key}: {value}/{total} "
            f"({100 * value / total:.4f}%)"
        )
