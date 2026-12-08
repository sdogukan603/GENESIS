import csv
import math
import struct
from pathlib import Path
from collections import defaultdict

CX = (0, 1, 0, -1, 0, 1, -1, -1, 1)
CY = (0, 0, 1, 0, -1, 1, 1, -1, -1)

W = (
    4 / 9,
    1 / 9, 1 / 9, 1 / 9, 1 / 9,
    1 / 36, 1 / 36, 1 / 36, 1 / 36,
)

X_PAIRS = ((1, 3), (5, 6), (8, 7))
Y_PAIRS = ((2, 4), (5, 8), (6, 7))

ROOT = Path(__file__).resolve().parents[1]

PATH = (
    ROOT / "validation/collision_audit_v1"
    / "population_snapshots.csv"
)


def fp32(value):
    return struct.unpack(
        "f", struct.pack("f", value)
    )[0]


def residual(before, after):
    d = [a - b for a, b in zip(before, after)]

    return (
        math.fsum(d),
        math.fsum(d[q] * CX[q] for q in range(9)),
        math.fsum(d[q] * CY[q] for q in range(9)),
    )


def second_moment_delta(before, after):
    d = [b - a for a, b in zip(before, after)]

    return (
        math.fsum(d[q] * CX[q]**2 for q in range(9)),
        math.fsum(d[q] * CY[q]**2 for q in range(9)),
        math.fsum(d[q] * CX[q] * CY[q] for q in range(9)),
    )


def positive(post):
    return all(
        math.isfinite(post[q]) and
        post[q] + W[q] > 0
        for q in range(9)
    )


def fix_mass(before, post):
    candidate = post.copy()

    rm, _, _ = residual(before, candidate)

    candidate[0] = fp32(candidate[0] + rm)

    return candidate


def pair_candidates(post, a, b, correction):
    # Independent rounding.
    candidate = post.copy()

    candidate[a] = fp32(post[a] + correction)
    candidate[b] = fp32(post[b] - correction)

    yield candidate

    # Match the realized positive-side transfer.
    candidate = post.copy()

    candidate[a] = fp32(post[a] + correction)

    realized = candidate[a] - post[a]

    candidate[b] = fp32(post[b] - realized)

    yield candidate

    # Match the realized negative-side transfer.
    candidate = post.copy()

    candidate[b] = fp32(post[b] - correction)

    realized = post[b] - candidate[b]

    candidate[a] = fp32(post[a] + realized)

    yield candidate


def generate_candidates(before, post):
    _, rx, ry = residual(before, post)

    yield "mass_only", fix_mass(before, post)

    for a, b in X_PAIRS:
        for i, candidate in enumerate(
            pair_candidates(post, a, b, rx / 2)
        ):
            yield (
                f"x_pair_{a}_{b}_{i}",
                fix_mass(before, candidate)
            )

    for a, b in Y_PAIRS:
        for i, candidate in enumerate(
            pair_candidates(post, a, b, ry / 2)
        ):
            yield (
                f"y_pair_{a}_{b}_{i}",
                fix_mass(before, candidate)
            )

    candidate = post.copy()

    for q in (5, 6, 7, 8):
        correction = (
            CX[q] * rx + CY[q] * ry
        ) / 4

        candidate[q] = fp32(
            post[q] + correction
        )

    yield (
        "balanced_diagonal",
        fix_mass(before, candidate)
    )


def score(r):
    # X momentum is the main unresolved quantity.
    return (
        abs(r[1]),
        abs(r[2]),
        abs(r[0])
    )


def adaptive(before, original, passes=2):
    post = original.copy()
    selected = []

    for _ in range(passes):
        current = residual(before, post)

        best = post
        best_score = score(current)
        best_name = None

        for name, candidate in generate_candidates(
            before, post
        ):
            if not positive(candidate):
                continue

            r = residual(before, candidate)

            # Reject any increase in any conserved
            # quantity's absolute residual.
            if any(
                abs(new) > abs(old)
                for new, old in zip(r, current)
            ):
                continue

            if score(r) < best_score:
                best = candidate
                best_score = score(r)
                best_name = name

        if best_name is None:
            break

        post = best
        selected.append(best_name)

    return post, selected


results = defaultdict(list)
choices = defaultdict(int)
counts = defaultdict(int)
signed_by_step = defaultdict(list)

seen = set()

with PATH.open() as f:
    for row in csv.DictReader(f):
        key = (
            int(row["step"]),
            int(row["x"]),
            int(row["y"])
        )

        assert key not in seen

        seen.add(key)

        before = [
            fp32(float(row[f"in{q}"]))
            for q in range(9)
        ]

        original = [
            fp32(float(row[f"out{q}"]))
            for q in range(9)
        ]

        assert positive(before)
        assert positive(original)

        base_r = residual(before, original)

        post, selected = adaptive(before, original)

        new_r = residual(before, post)

        assert positive(post)

        # Verify the local non-degradation invariant.
        assert all(
            abs(a) <= abs(b)
            for a, b in zip(new_r, base_r)
        )

        results["baseline"].append((
            base_r, (0.0, 0.0, 0.0)
        ))

        results["adaptive"].append((
            new_r,
            second_moment_delta(original, post)
        ))

        signed_by_step[key[0]].append((
            base_r[1], new_r[1]
        ))

        counts["cells"] += 1

        if post != original:
            counts["changed"] += 1

        for i, q in enumerate(("M", "Px", "Py")):
            if abs(new_r[i]) < abs(base_r[i]):
                counts[f"{q}_improved"] += 1

            if abs(new_r[i]) > abs(base_r[i]):
                counts[f"{q}_worsened"] += 1

        if new_r[1] == 0:
            counts["x_exact"] += 1

        if max(map(abs, new_r)) == 0:
            counts["all_exact"] += 1

        for name in selected:
            choices[name] += 1

assert len(seen) == 2816
assert len(signed_by_step) == 11

for name, rows in results.items():
    print(f"\n===== {name.upper()} =====")

    for i, q in enumerate(("M", "Px", "Py")):
        values = [r[i] for r, _ in rows]

        print(
            f"Max |d{q}|: "
            f"{max(map(abs, values)):.12e}"
        )

        print(
            f"Sum |d{q}|: "
            f"{math.fsum(map(abs, values)):.12e}"
        )

    print(
        "Maximum second moment perturbation:",
        f"{max(abs(v) for _, s in rows for v in s):.12e}"
    )

    print(
        "All residuals zero:",
        sum(max(map(abs, r)) == 0 for r, _ in rows)
    )

print("\n===== IMPROVEMENT =====")

for i, q in enumerate(("M", "Px", "Py")):
    base = math.fsum(
        abs(r[i]) for r, _ in results["baseline"]
    )

    new = math.fsum(
        abs(r[i]) for r, _ in results["adaptive"]
    )

    reduction = (
        100 * (1 - new / base)
        if base > 0 else 0
    )

    print(f"{q} absolute residual reduction: {reduction:.6f}%")

print("\n===== CELL STATISTICS =====")

for key, value in sorted(counts.items()):
    print(
        f"{key}: {value}/{counts['cells']} "
        f"({100 * value / counts['cells']:.4f}%)"
    )

print("\n===== SELECTED CORRECTIONS =====")

for key, value in sorted(
    choices.items(),
    key=lambda item: -item[1]
):
    print(f"{key}: {value}")

print("\n===== SAMPLED SIGNED X RESIDUAL =====")

for step, rows in sorted(signed_by_step.items()):
    old = math.fsum(a for a, _ in rows)
    new = math.fsum(b for _, b in rows)

    print(
        f"Step {step:5d}: "
        f"baseline={old:+.9e} "
        f"adaptive={new:+.9e}"
    )

print("\nLocal non-degradation invariant: PASS")
print("Sampled population positivity: PASS")
