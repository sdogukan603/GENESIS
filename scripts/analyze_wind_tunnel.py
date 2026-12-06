from pathlib import Path
import numpy as np

path = Path("output/wind_tunnel/forces.csv")

data = np.genfromtxt(
    path,
    delimiter=",",
    names=True
)

assert len(data) == 1000
assert np.all(np.isfinite(data["cd"]))
assert np.all(np.isfinite(data["cl"]))

steady = data[data["step"] >= 80000]

cd = steady["cd"]
cl = steady["cl"]

print("===== GENESIS WIND TUNNEL =====")
print(f"Samples: {len(data)}")
print(f"Steady samples: {len(steady)}")
print(f"Mean Cd: {np.mean(cd):.8f}")
print(f"Cd STD: {np.std(cd):.8f}")
print(f"Mean Cl: {np.mean(cl):.8f}")
print(f"Cl RMS: {np.sqrt(np.mean(cl**2)):.8f}")
print(f"Max abs Cl: {np.max(np.abs(cl)):.8f}")

a = data[
    (data["step"] >= 60000) &
    (data["step"] < 80000)
]

b = steady

drift = abs(
    np.mean(b["cd"]) - np.mean(a["cd"])
) / abs(np.mean(a["cd"])) * 100

print(f"Cd drift: {drift:.6f}%")

if abs(np.mean(cl)) < 0.001:
    print("[PASS] Lift symmetry")
else:
    print("[FAIL] Lift symmetry")

if np.mean(cd) > 0:
    print("[PASS] Positive drag")
else:
    print("[FAIL] Positive drag")

if drift < 1.0:
    print("[PASS] Preliminary force convergence")
else:
    print("[WARN] Force convergence")

print("[INFO] External validation still required")
