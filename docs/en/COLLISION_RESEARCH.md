# Collision Conservation Research

Date: 2026-12-08

Status: Experimental periodic-domain verification.
Production CFD integration remains pending.

## Objective

Investigate accumulated mass and momentum errors in
zero-centered D2Q9 BGK lattice Boltzmann collision
operators using FP32 population storage.

## Experimental configuration

- Grid: 256 x 256
- Boundary conditions: fully periodic
- Timesteps per full experiment: 12000
- Sampling interval: 500 timesteps
- Shear-wave spatial mode: 4
- GPU: NVIDIA GeForce RTX 4060 Laptop GPU
- Target architecture: SM 89

The analytical velocity field is:

    ux(y,t) = A0 sin(k y) exp(-nu k^2 t)
    uy(y,t) = 0

where:

    k = 2 pi * 4 / 256
    nu = (tau - 0.5) / 3

The effective viscosity calculation uses the represented
FP32 relaxation parameter.

Six configurations were evaluated:

| Case | Tau | Initial amplitude |
|---|---:|---:|
| Baseline | 0.52304 | 0.02 |
| Reversed | 0.52304 | -0.02 |
| High amplitude | 0.52304 | 0.05 |
| Medium tau | 0.55 | 0.02 |
| Low tau | 0.51 | 0.02 |
| High tau | 0.60 | 0.02 |

## Mathematical foundations

The zero-centered populations are:

    gi = fi - wi

For unit reference density:

    rho = 1 + sum(gi)
    rho * u = sum(ci * gi)

The collision residuals are:

    rM = sum(gi_before - gi_after)
    rP = sum(ci * (gi_before - gi_after))

These residuals quantify numerical violations of
the conserved zeroth and first moments.

The original conservative correction distributes
momentum residuals over opposite axial populations.

In exact arithmetic, balanced axial corrections preserve
the provisional second raw moments. FP32 rounding may
prevent the intended transfers from being realized.

Pairwise moment evaluation changes floating-point
summation order without changing the underlying
mathematical moments.

The adaptive algorithm evaluates multiple population
transfer candidates after FP32 rounding, rejecting
candidates that increase any absolute conservation
residual or produce non-positive physical populations.

Its selection objective is lexicographic:

    (abs(rPx), abs(rPy), abs(rM))

Two adaptive passes are permitted.

Some candidate transfers perturb second raw moments.
The adaptive method does not guarantee preservation
of all higher moments.

## Acceptance criteria

These are project-specific preliminary targets,
not universal CFD accuracy standards.

- Viscosity relative error <= 1 percent
- Normalized velocity L2 error <= 0.01
- Positive physical populations at sampled states
- Finite sampled diagnostic values
- Maximum sampled absolute global mass and momentum
  drift <= 1e-4 lattice units

## Results

| Mode | Description | Physics | Combined | Median MLUPS |
|---|---|---:|---:|---:|
| 4 | FP64 compute, FP32 storage | 6/6 | 1/6 | 617.147 |
| 5 | Conservative FP32 | 6/6 | 1/6 | 6064.267 |
| 6 | Pairwise residual FP32 | 6/6 | 3/6 | 5031.076 |
| 7 | Pairwise full FP32 | 6/6 | 4/6 | 4894.089 |
| 8 | Single FP64 residual pass | 6/6 | 4/6 | 1732.117 |
| 9 | Double FP64 residual pass | 6/6 | 5/6 | 1157.177 |
| 10 | Adaptive correction | 6/6 | 6/6 | 71.739 |

Mode 10 worst sampled results:

- Mass drift: 1.094301114790e-5
- X momentum drift: 5.604513040680e-5
- Y momentum drift: 1.946777047124e-6
- Viscosity relative error: 0.08021755063305 percent
- Normalized L2: 8.033759012131e-4

## Investigation of unsuccessful approaches

The initial FP32 correction did not reliably satisfy
the conservation target.

Pairwise summation improved several configurations,
but high-amplitude momentum drift remained unresolved.

Two FP64 residual passes improved mass conservation
while increasing high-amplitude X momentum drift
relative to the single-pass implementation.

Cell-level diagnostics demonstrated nonzero local
residuals even when the global signed sum was zero.

The CPU quantization study evaluated 2816 cell-time
samples from the high-amplitude Mode 9 trajectory.

An additional axial correction left all populations
unchanged in 92.1875 percent of these samples.

Diagonal correction reduced the absolute X momentum
residual sum by approximately 57.85 percent but
increased mass and Y momentum residual sums.

Adaptive correction reduced sampled absolute residual
sums by:

- Mass: 24.933452 percent
- X momentum: 63.632361 percent
- Y momentum: 0.139493 percent

No sampled local conservation residual increased under
the CPU adaptive acceptance rule.

The maximum measured second raw moment perturbation
was 1.862645149231e-9.

These findings support a rounding-resolution hypothesis,
but do not establish a complete error model.

Two initial source transformation attempts failed to
match the intended source text. The first failed patch
did not write the CUDA source, and subsequent execution
reported an unsupported command and missing CSV data.
The patch was corrected before successful experiments.

## Performance limitations

Benchmarks used 100 warmup iterations, followed by
1000 measured iterations, with three repetitions
and CUDA event timing.

Mode 10 throughput was approximately 84.53 times
lower than Mode 5 in this benchmark.

The small grid, cache behavior, clock variation,
launch overhead and limited repetition count constrain
the interpretation of these measurements.

The benchmark does not represent large-domain
production CFD throughput.

## Unresolved issues

- Exact local conservation is not guaranteed.
- Global conservation beyond the tested duration is unknown.
- Candidate tie-breaking may break reflection symmetry.
- Negating a periodic sine wave is also a spatial
  translation by half a wavelength.
- The reported sign-reversal sum is not an independent
  proof of reflection symmetry or symmetry violation.
- CPU and GPU candidate selection are not established
  as bitwise equivalent.
- Continuous population positivity is not established.
- Effects on aerodynamic force accuracy are unknown.
- Open boundaries and curved solid boundaries remain
  unverified for the experimental operators.
- Checkpoint compatibility with shifted populations
  requires explicit representation metadata.
- Independent validation and grid convergence remain necessary.

## Engineering decision

Retain the existing runtime solver as the default.
Preserve fast experimental operators and Mode 10 as
a high-conservation research option.

No experimental collision operator is approved as the
production CFD default by these results alone.

No novelty, industrial readiness or universal
conservation guarantee is claimed.

## Reproduction

Archived data:

- validation/shear_sweep_v1/
- validation/shear_pairwise_v1/
- validation/shear_refinement_v1/
- validation/shear_adaptive_v1/
- validation/collision_audit_v1/
- validation/collision_benchmark_v1/

Run the final analysis from the repository root:

    python3 scripts/analyze_collision_final.py

Each archived dataset includes a SHA256 manifest.
