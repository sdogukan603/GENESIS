from pathlib import Path

import matplotlib
matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np

from matplotlib.animation import FuncAnimation, PillowWriter

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "output/lbm_validation"
DEST = ROOT / "output/cfd_validation"

DEST.mkdir(parents=True, exist_ok=True)

plt.style.use("dark_background")

files = sorted(
    SOURCE.glob("field_*.vtk"),
    key=lambda p: int(p.stem.split("_")[-1])
)

if not files:
    raise RuntimeError("No VTK files found")


def load_vtk(path):
    lines = path.read_text().splitlines()

    dimensions = next(
        line for line in lines
        if line.startswith("DIMENSIONS")
    ).split()

    nx, ny = map(int, dimensions[1:3])
    n = nx * ny

    def scalar(name):
        index = next(
            i for i, line in enumerate(lines)
            if line.startswith(f"SCALARS {name} ")
        )

        return np.asarray(
            lines[index + 2:index + 2 + n],
            dtype=np.float32
        ).reshape(ny, nx)

    index = next(
        i for i, line in enumerate(lines)
        if line.startswith("VECTORS velocity ")
    )

    velocity = np.fromstring(
        " ".join(lines[index + 1:index + 1 + n]),
        sep=" ",
        dtype=np.float32
    ).reshape(ny, nx, 3)

    ux = velocity[:, :, 0]
    uy = velocity[:, :, 1]

    solid = scalar("solid").astype(bool)

    vorticity = (
        np.gradient(uy, axis=1)
        - np.gradient(ux, axis=0)
    )

    return {
        "speed": scalar("velocity_magnitude"),
        "pressure": scalar("pressure"),
        "vorticity": vorticity,
        "solid": solid,
        "step": int(path.stem.split("_")[-1])
    }


def masked(data, solid):
    return np.ma.masked_where(solid, data)


frames = []

for path in files:
    frames.append(load_vtk(path))
    print(f"[LOAD] {path.name}")

final = frames[-1]

speed_max = max(
    float(np.max(f["speed"]))
    for f in frames
)

vort_max = max(
    float(np.percentile(
        np.abs(f["vorticity"][~f["solid"]]),
        99.5
    ))
    for f in frames
)

vort_max = max(vort_max, 1e-8)

pressure_max = max(
    float(np.max(
        np.abs(f["pressure"][~f["solid"]])
    ))
    for f in frames
)

pressure_max = max(pressure_max, 1e-8)

specifications = [
    ("speed", "Velocity magnitude", "turbo",
     0, speed_max),

    ("pressure", "Relative pressure", "coolwarm",
     -pressure_max, pressure_max),

    ("vorticity", "Vorticity", "RdBu_r",
     -vort_max, vort_max)
]

for key, title, cmap, vmin, vmax in specifications:
    fig, ax = plt.subplots(figsize=(16, 8))

    image = ax.imshow(
        masked(final[key], final["solid"]),
        origin="lower",
        cmap=cmap,
        vmin=vmin,
        vmax=vmax
    )

    ax.set_facecolor("#080d16")

    ax.set_title(
        f"GENESIS | {title}\n"
        f"Re = 150 | Step {final['step']}",
        fontsize=16
    )

    ax.set_xlabel("X lattice coordinate")
    ax.set_ylabel("Y lattice coordinate")

    fig.colorbar(
        image,
        ax=ax,
        shrink=0.75,
        label="Lattice units"
    )

    fig.tight_layout()

    destination = DEST / f"{key}.png"

    fig.savefig(destination, dpi=160)
    plt.close(fig)

    print(f"[PASS] {destination.name}")


fig, ax = plt.subplots(figsize=(12, 6))

image = ax.imshow(
    masked(
        frames[0]["vorticity"],
        frames[0]["solid"]
    ),
    origin="lower",
    cmap="RdBu_r",
    vmin=-vort_max,
    vmax=vort_max
)

fig.colorbar(
    image,
    ax=ax,
    shrink=0.75,
    label="Vorticity (lattice units)"
)

ax.set_xlabel("X lattice coordinate")
ax.set_ylabel("Y lattice coordinate")

title = ax.set_title("")


def update(i):
    frame = frames[i]

    image.set_data(
        masked(
            frame["vorticity"],
            frame["solid"]
        )
    )

    title.set_text(
        f"GENESIS | Vorticity | "
        f"Step {frame['step']}"
    )

    return image, title


animation = FuncAnimation(
    fig,
    update,
    frames=len(frames),
    interval=150,
    blit=False
)

animation.save(
    DEST / "vorticity.gif",
    writer=PillowWriter(fps=7),
    dpi=100
)

plt.close(fig)

print("[PASS] Vorticity animation")
print(f"[PASS] Processed {len(frames)} frames")
print(f"Output: {DEST}")
