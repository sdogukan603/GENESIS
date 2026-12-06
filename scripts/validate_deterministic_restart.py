from pathlib import Path
import hashlib

root = Path("output/deterministic")

print("===== DETERMINISTIC RESTART VALIDATION =====")

reference = (root / "reference/state.bin").read_bytes()
resumed = (root / "resumed/state.bin").read_bytes()

print("Reference:", hashlib.sha256(reference).hexdigest())
print("Resumed:  ", hashlib.sha256(resumed).hexdigest())

assert reference == resumed, "Checkpoint mismatch"

print("[PASS] Bitwise identical checkpoint")

for filename in ("forces.csv", "probe.csv"):
    full = (root / "reference" / filename).read_bytes().splitlines()
    first = (root / "smoke" / filename).read_bytes().splitlines()
    second = (root / "resumed" / filename).read_bytes().splitlines()

    assert full[0] == first[0] == second[0]

    combined = first + second[1:]

    assert len(full) == len(combined) == 41

    steps = [
        int(line.split(b",")[0])
        for line in combined[1:]
    ]

    assert steps == list(range(100, 4001, 100))

    mismatches = sum(
        a != b for a, b in zip(full, combined)
    )

    print(f"{filename}: {mismatches} different rows")

    assert full == combined, f"{filename} mismatch"

    print(f"[PASS] Byte-identical {filename}")

print("\nALL DETERMINISTIC RESTART TESTS PASSED")
