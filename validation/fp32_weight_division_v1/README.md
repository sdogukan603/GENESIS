# FP32 Lattice Weight Division (runtime solver)

## Cause

FP32 4/9, 1/9 and 1/36 all round up by the same relative 2^-27 (7.45e-9),
so every equilibrium is scaled up and each step adds mass and momentum.

## Change

`equilibrium()` in `src/physics/runtime_solver.cu` computes
`(W_NUM * rho * poly) / W_DEN` instead of `W * rho * poly`.
Arithmetic stays FP32.

## GPU result (RTX 4060 Laptop, WSL2)

NACA 0012, 1024x512, chord 128, Re 1000, 10000 steps, 10 samples.

| Metric | Before | After |
|---|---:|---:|
| Mean collision_delta | +0.006941 | -0.000514 |
| End-to-end MLUPS (single run) | 703.5 | 690.3 |
| Cd at step 10000 | 0.126386 | 0.126533 |

Mean absolute collision residual fell 13.5 times (smallest per-sample
ratio 9.8). CTest: 8/8 passed.

## CPU replica of the periodic laboratory (256x256, 20000 steps, FMA)

Run outside the repository. Its zero-centered FP32 row matched the archived
GPU values.

| Conventional FP32 | Before | After |
|---|---:|---:|
| Max mass drift | 18.50 | 0.197 |
| Max X momentum drift | 0.753 | 0.0121 |
| Max Y momentum drift | 4.7e-4 | 5.5e-4 |

Shear-wave viscosity error (12000 steps): 0.064% before, 0.118% after.

## Limitations

- Conservation is not exact. The remaining residual is negative in all
  ten GPU samples, so a smaller systematic bias is still present.
- Only the runtime solver changed. Legacy solvers and the precision
  laboratory keep the old weights.
- Checkpoints written before the change still load, but the continuation
  is not bit-identical to the old solver.

Raw data: `mass_budget_before.csv`, `mass_budget_after.csv`.
