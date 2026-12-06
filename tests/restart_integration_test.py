from pathlib import Path
import subprocess
import tempfile
import sys
import hashlib

solver = Path(sys.argv[1]).resolve()

common = [
    "--nx", "512",
    "--ny", "256",
    "--chord", "64",
    "--re", "1000",
    "--velocity", "0.06",
    "--aoa", "0",
    "--sample-interval", "100",
    "--field-interval", "2000",
    "--thermal-interval", "100",
    "--checkpoint-interval", "1000",
]

def require(condition, message):
    if not condition:
        raise RuntimeError(message)

def run(directory, steps, resume=None):
    command = [
        str(solver),
        *common,
        "--steps", str(steps),
        "--output", str(directory),
        "--checkpoint-file",
        str(directory / "state.bin"),
    ]

    if resume is not None:
        command.extend(["--resume", str(resume)])

    subprocess.run(command, check=True)

with tempfile.TemporaryDirectory(
    prefix="genesis_restart_"
) as temporary:

    root = Path(temporary)

    first = root / "first"
    resumed = root / "resumed"
    reference = root / "reference"

    run(first, 2000)

    run(
        resumed,
        4000,
        first / "state.bin"
    )

    run(reference, 4000)

    a = (reference / "state.bin").read_bytes()
    b = (resumed / "state.bin").read_bytes()

    require(
        len(a) == 4718648,
        "Unexpected checkpoint size"
    )

    require(a == b, "Checkpoint binary mismatch")

    print("[PASS] Bitwise checkpoint equivalence")
    print("SHA256:", hashlib.sha256(a).hexdigest())

    for filename in ("forces.csv", "probe.csv"):

        full = (
            reference / filename
        ).read_bytes().splitlines()

        initial = (
            first / filename
        ).read_bytes().splitlines()

        continuation = (
            resumed / filename
        ).read_bytes().splitlines()

        require(
            full[0] == initial[0] == continuation[0],
            "CSV header mismatch"
        )

        combined = initial + continuation[1:]

        require(
            len(full) == len(combined) == 41,
            "Unexpected sample count"
        )

        steps = [
            int(line.split(b",")[0])
            for line in combined[1:]
        ]

        require(
            steps == list(range(100, 4001, 100)),
            "Invalid iteration sequence"
        )

        require(
            full == combined,
            f"{filename} mismatch"
        )

        print(f"[PASS] Deterministic {filename}")

print("ALL RESTART INTEGRATION TESTS PASSED")
