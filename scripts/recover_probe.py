from pathlib import Path
import math
import csv

path = Path("output/lbm_validation/probe.csv")
backup = path.with_name("probe_corrupted.csv")

raw = path.read_text()
header = r"step,ux,uy,rho\n"

if not raw.startswith(header):
    raise RuntimeError("Unexpected CSV header")

payload = raw[len(header):]
rows = []

for step in range(100, 60001, 100):
    prefix = f"{step},"

    if not payload.startswith(prefix):
        raise RuntimeError(
            f"Missing expected step: {step}"
        )

    if step < 60000:
        marker = f"23662{step + 100},"
        end = payload.find(marker)

        if end == -1:
            raise RuntimeError(
                f"Missing delimiter at step {step}"
            )

        record = payload[:end]
        payload = payload[end + 5:]
    else:
        if not payload.endswith("23662"):
            raise RuntimeError("Invalid final record")

        record = payload[:-5]
        payload = ""

    fields = record.split(",")

    if len(fields) != 4:
        raise RuntimeError(
            f"Invalid record at step {step}"
        )

    if int(fields[0]) != step:
        raise RuntimeError("Step mismatch")

    ux, uy, rho = map(float, fields[1:])

    if not all(map(math.isfinite, (ux, uy, rho))):
        raise RuntimeError("Non-finite value")

    if rho <= 0:
        raise RuntimeError("Invalid density")

    rows.append(fields)

if payload or len(rows) != 600:
    raise RuntimeError("Incomplete recovery")

backup.write_text(raw)

with path.open("w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["step", "ux", "uy", "rho"])
    writer.writerows(rows)

print("[PASS] Original data backed up")
print(f"[PASS] Recovered {len(rows)} records")
print("[PASS] CSV restored")
