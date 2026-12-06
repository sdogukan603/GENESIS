from pathlib import Path

import numpy as np
import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt

root = Path(__file__).resolve().parents[1]
source = root / "output/lbm_forces"

data = np.genfromtxt(
    source / "forces.csv",
    delimiter=",",
    names=True
)

assert len(data) == 600
assert np.all(np.isfinite(data["cd"]))
assert np.all(np.isfinite(data["cl"]))

steady = data[data["step"] >= 30000]

cd = steady["cd"]
cl = steady["cl"]

print("===== AERODYNAMIC FORCE ANALYSIS =====")
print(f"Mean Cd: {np.mean(cd):.6f}")
print(f"Mean Cl: {np.mean(cl):.6f}")
print(f"Cl RMS: {np.std(cl):.6f}")
print(f"Minimum Cl: {np.min(cl):.6f}")
print(f"Maximum Cl: {np.max(cl):.6f}")

plt.style.use("dark_background")

for key, label, color in [
    ("cd", "Drag coefficient", "#76b900"),
    ("cl", "Lift coefficient", "#38bdf8")
]:
    fig, ax = plt.subplots(figsize=(14, 5))

    ax.plot(
        data["step"],
        data[key],
        color=color
    )

    ax.axvline(
        30000,
        linestyle="--",
        color="gray"
    )

    ax.set_title(f"GENESIS | {label}")
    ax.set_xlabel("Time step")
    ax.set_ylabel(key.upper())
    ax.grid(alpha=0.2)

    fig.tight_layout()
    fig.savefig(source / f"{key}.png", dpi=160)
    plt.close(fig)

print("[PASS] Force analysis completed")
