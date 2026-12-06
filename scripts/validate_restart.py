from pathlib import Path
import hashlib
import struct
import numpy as np

root = Path("output")

reference = root / "checkpoint_reference"
resumed = root / "checkpoint_resumed"
initial = root / "checkpoint_smoke"

print("===== GENESIS RESTART VALIDATION =====")

a = (reference / "state.bin").read_bytes()
b = (resumed / "state.bin").read_bytes()

print("Reference SHA256:", hashlib.sha256(a).hexdigest())
print("Resumed SHA256:  ", hashlib.sha256(b).hexdigest())

assert len(a) == len(b)
assert a[:8] == b"GENCHKPT"
assert b[:8] == b"GENCHKPT"

step_a = struct.unpack_from("<I", a, 12)[0]
step_b = struct.unpack_from("<I", b, 12)[0]

assert step_a == step_b == 4000

print("[PASS] Completed iteration")

count = struct.unpack_from("<Q", a, 40)[0]

assert count == 512 * 256 * 9
assert len(a) == 56 + count * 4

pa = np.frombuffer(a, dtype="<f4", count=count, offset=48)
pb = np.frombuffer(b, dtype="<f4", count=count, offset=48)

assert np.all(np.isfinite(pa))
assert np.all(np.isfinite(pb))

delta = pa.astype(np.float64) - pb.astype(np.float64)

print("Population count:", count)
print("Max absolute error:", np.max(np.abs(delta)))
print("Population RMSE:", np.sqrt(np.mean(delta**2)))
print("Different population bits:",
      np.count_nonzero(pa.view("<u4") != pb.view("<u4")))

assert a == b, "Checkpoint binary mismatch"

print("[PASS] Bitwise identical simulation state")

for filename in ("forces.csv", "probe.csv"):
    full = np.genfromtxt(
        reference / filename, delimiter=",", names=True
    )

    first = np.genfromtxt(
        initial / filename, delimiter=",", names=True
    )

    second = np.genfromtxt(
        resumed / filename, delimiter=",", names=True
    )

    combined = np.concatenate((first, second))

    assert len(full) == len(combined) == 40
    assert np.array_equal(full["step"], combined["step"])
    assert np.array_equal(
        combined["step"], np.arange(100, 4001, 100)
    )

    print(f"\n--- {filename} ---")

    for name in full.dtype.names:
        if name == "step":
            continue

        assert np.all(np.isfinite(full[name]))
        assert np.all(np.isfinite(combined[name]))

        error = np.abs(full[name] - combined[name])

        print(f"{name} max error: {np.max(error):.10e}")

        tolerance = (
            1e-5 if filename == "forces.csv"
            else 1e-8
        )

        assert np.max(error) <= tolerance, name

    print("[PASS] Output continuity")

print("\nALL RESTART VALIDATION TESTS PASSED")
