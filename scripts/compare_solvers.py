from pathlib import Path
import numpy as np

legacy_path = Path("output/wind_tunnel/forces.csv")
runtime_path = Path("output/runtime_regression/forces.csv")

legacy = np.genfromtxt(
    legacy_path, delimiter=",", names=True
)

runtime = np.genfromtxt(
    runtime_path, delimiter=",", names=True
)

for data in (legacy, runtime):
    assert len(data) == 1000
    assert np.all(np.isfinite(data["cd"]))
    assert np.all(np.isfinite(data["cl"]))

assert np.array_equal(
    legacy["step"], runtime["step"]
), "Sampling steps differ"

a = legacy[legacy["step"] >= 80000]
b = runtime[runtime["step"] >= 80000]

cd_a = np.mean(a["cd"])
cd_b = np.mean(b["cd"])

cl_a = np.mean(a["cl"])
cl_b = np.mean(b["cl"])

cd_error = abs(cd_b - cd_a) / abs(cd_a) * 100
cl_error = abs(cl_b - cl_a)

cd_rmse = np.sqrt(
    np.mean((a["cd"] - b["cd"]) ** 2)
)

cl_rmse = np.sqrt(
    np.mean((a["cl"] - b["cl"]) ** 2)
)

print("===== GENESIS REGRESSION REPORT =====")
print(f"Legacy mean Cd:  {cd_a:.9f}")
print(f"Runtime mean Cd: {cd_b:.9f}")
print(f"Legacy mean Cl:  {cl_a:.9f}")
print(f"Runtime mean Cl: {cl_b:.9f}")
print(f"Cd relative error: {cd_error:.6f}%")
print(f"Cl absolute error: {cl_error:.9f}")
print(f"Cd RMSE: {cd_rmse:.9f}")
print(f"Cl RMSE: {cl_rmse:.9f}")

checks = {
    "Mean drag regression": cd_error < 0.5,
    "Mean lift regression": cl_error < 0.0005,
    "Drag history regression": cd_rmse < 0.001,
    "Lift history regression": cl_rmse < 0.001,
    "Lift symmetry": abs(cl_b) < 0.001,
}

for name, passed in checks.items():
    status = "PASS" if passed else "FAIL"
    print(f"[{status}] {name}")

if not all(checks.values()):
    raise SystemExit(1)

print("[PASS] Runtime solver regression")
