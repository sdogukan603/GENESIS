from pathlib import Path
import numpy as np

cases = [
    ("Coarse", 128, 50000, 50, "grid_coarse"),
    ("Medium", 256, 100000, 100, "runtime_regression"),
    ("Fine", 512, 200000, 200, "grid_fine"),
]

results = []

print("===== GENESIS GRID CONVERGENCE =====")

for name, chord, steps, interval, folder in cases:
    path = Path("output") / folder / "forces.csv"

    data = np.genfromtxt(
        path, delimiter=",", names=True
    )

    assert len(data) == steps // interval, name

    assert np.array_equal(
        data["step"],
        np.arange(interval, steps + 1, interval)
    ), f"{name}: Invalid sampling steps"

    for field in ("cd", "cl"):
        assert np.all(np.isfinite(data[field]))

    steady = data[data["step"] >= steps * 0.8]

    previous = data[
        (data["step"] >= steps * 0.6) &
        (data["step"] < steps * 0.8)
    ]

    cd = float(np.mean(steady["cd"]))
    cl = float(np.mean(steady["cl"]))

    drift = abs(
        cd - np.mean(previous["cd"])
    ) / abs(cd) * 100

    results.append(cd)

    print(f"\n--- {name} ---")
    print(f"Chord: {chord}")
    print(f"Samples: {len(steady)}")
    print(f"Mean Cd: {cd:.9f}")
    print(f"Mean Cl: {cl:.9f}")
    print(f"Cd STD: {np.std(steady['cd']):.9f}")
    print(f"Cl RMS: {np.sqrt(np.mean(steady['cl']**2)):.9f}")
    print(f"Cd temporal drift: {drift:.6f}%")

    print(
        "[PASS] Lift symmetry"
        if abs(cl) < 0.001
        else "[FAIL] Lift symmetry"
    )

coarse, medium, fine = results

e32 = coarse - medium
e21 = medium - fine

print("\n===== SPATIAL CONVERGENCE =====")

print(f"Coarse-medium: {abs(e32/coarse)*100:.6f}%")
print(f"Medium-fine: {abs(e21/medium)*100:.6f}%")

r = 2.0

if e32 * e21 > 0 and abs(e32) > abs(e21):
    p = np.log(abs(e32 / e21)) / np.log(r)

    extrapolated = fine + (
        fine - medium
    ) / (r**p - 1)

    gci_fine = 1.25 * abs(
        (fine - medium) / fine
    ) / (r**p - 1) * 100

    print(f"Observed order: {p:.6f}")
    print(f"Richardson Cd: {extrapolated:.9f}")
    print(f"Indicative fine GCI: {gci_fine:.6f}%")

    if p < 0.5:
        print("[WARN] Very low observed convergence order")

    print("[INFO] Asymptotic convergence not established")
else:
    print("[WARN] No reliable monotonic Richardson estimate")

print("\n[INFO] External physical validation required")
print("[INFO] Relaxation time varies across grids")
