import csv
from pathlib import Path

root = Path(__file__).resolve().parents[1]

with (root / "output/airfoil.csv").open() as f:
    rows = list(csv.DictReader(f))

upper = [
    (float(r["upper_x"]), float(r["upper_y"]))
    for r in rows
]

lower = [
    (float(r["lower_x"]), float(r["lower_y"]))
    for r in rows
]

def transform(point):
    x, y = point
    return f"{100 + x * 1000:.3f},{300 + y * 1000:.3f}"

points = " ".join(
    transform(p)
    for p in upper + lower[::-1]
)

svg = f'''<svg xmlns="http://www.w3.org/2000/svg"
    width="1200" height="600" viewBox="0 0 1200 600">

    <rect width="1200" height="600" fill="#0b1120"/>

    <defs>
        <pattern id="grid" width="40" height="40"
            patternUnits="userSpaceOnUse">
            <path d="M40 0H0V40" fill="none"
                stroke="#1e293b" stroke-width="1"/>
        </pattern>
    </defs>

    <rect width="1200" height="600" fill="url(#grid)"/>

    <text x="50" y="65" fill="#76b900"
        font-size="36" font-family="monospace">GENESIS</text>

    <text x="50" y="95" fill="#94a3b8"
        font-size="16" font-family="monospace">
        CUDA GENERATED AIRFOIL | v0.1.0
    </text>

    <line x1="100" y1="300" x2="1100" y2="300"
        stroke="#64748b" stroke-dasharray="8 8"/>

    <polygon points="{points}"
        fill="#76b900" fill-opacity="0.15"
        stroke="#76b900" stroke-width="3"/>

    <text x="50" y="550" fill="#94a3b8"
        font-size="16" font-family="monospace">
        {len(rows) * 2} GPU-generated surface points
    </text>
</svg>'''

destination = root / "output/airfoil.svg"
destination.write_text(svg, encoding="utf-8")

print(f"[PASS] Visualization: {destination}")
