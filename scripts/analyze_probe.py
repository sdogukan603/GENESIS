from pathlib import Path
import numpy as np
import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt

root = Path(__file__).resolve().parents[1]
source = root / "output/lbm_validation"

data = np.genfromtxt(
    source / "probe.csv",
    delimiter=",",
    names=True
)

steps = data["step"]
uy = data["uy"]

# Discard initial transient.
mask = steps >= 30000

t = steps[mask]
signal = uy[mask]

dt = float(t[1] - t[0])

centered = signal - np.mean(signal)
rms = np.sqrt(np.mean(centered**2))

window = np.hanning(len(centered))

spectrum = np.abs(
    np.fft.rfft(centered * window)
)

freq = np.fft.rfftfreq(len(centered), dt)

peak = np.argmax(spectrum[1:]) + 1

frequency = freq[peak]
strouhal = frequency * 64.0 / 0.06

print("===== FLOW VALIDATION =====")
print(f"Transverse velocity RMS: {rms:.8f}")
print(f"Dominant frequency: {frequency:.8f}")
print(f"Candidate Strouhal number: {strouhal:.5f}")

if rms < 1e-5:
    print("[WARN] No significant transverse oscillation")
else:
    print("[INFO] Inspect periodicity before validation")

plt.style.use("dark_background")

fig, ax = plt.subplots(figsize=(14, 5))
ax.plot(steps, uy, color="#76b900")
ax.axvline(30000, linestyle="--", color="gray")
ax.set_title("GENESIS | Wake Velocity Probe")
ax.set_xlabel("Time step")
ax.set_ylabel("Transverse velocity")
ax.grid(alpha=0.2)

fig.tight_layout()
fig.savefig(source / "probe.png", dpi=160)
plt.close(fig)

fig, ax = plt.subplots(figsize=(14, 5))
ax.plot(freq[1:] * 64 / 0.06, spectrum[1:])
ax.set_xlim(0, 1)
ax.set_title("GENESIS | Wake Frequency Spectrum")
ax.set_xlabel("Strouhal number")
ax.set_ylabel("Spectral amplitude")
ax.grid(alpha=0.2)

fig.tight_layout()
fig.savefig(source / "spectrum.png", dpi=160)
plt.close(fig)
