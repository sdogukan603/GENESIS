# GENESIS Performance Report

## 1. Benchmark Scope

This document records historical performance measurements
obtained during the development of GENESIS.

The results are development measurements rather than
controlled, independently reproduced benchmarks.

Performance measurements must be interpreted together
with numerical correctness and conservation results.

## 2. Hardware and Software Environment

| Component | Specification |
|---|---|
| GPU | NVIDIA GeForce RTX 4060 Laptop |
| GPU memory | 8 GB |
| GPU architecture | Ada Lovelace |
| CUDA architecture target | SM 89 |
| CUDA compiler | 13.2.86 |
| Operating environment | Ubuntu under WSL2 |
| Host language | C++20 |
| Device language | CUDA C++17 |
| Population storage | FP32 |

The recorded measurements were obtained on consumer
laptop hardware.

GPU power consumption, clock frequencies, utilization,
memory bandwidth and ambient temperature were not
systematically recorded for every experiment.

## 3. Performance Metric

The primary throughput metric is MLUPS:

Million Lattice Updates Per Second.

$$
MLUPS=\frac{N_xN_yN_{\mathrm{steps}}}{10^6t}
$$

The metric counts computational lattice cells,
including solid cells where applicable.

It does not represent floating-point operations
per second or physically simulated seconds per second.

Recorded runtimes include experiment-specific
diagnostic and output overhead within their timed regions.

## 4. Historical CFD Measurements

| Experiment | Grid | Steps | Runtime (s) | MLUPS |
|---|---|---:|---:|---:|
| Cylinder flow | 1024 x 512 | 60000 | 57.3381 | 548.628 |
| Original wind tunnel | 2048 x 1024 | 100000 | 138.49 | 1514.300 |
| Runtime solver regression | 2048 x 1024 | 100000 | 143.801 | 1458.370 |
| Coarse grid | 1024 x 512 | 50000 | 32.9952 | 794.491 |
| Fine grid | 4096 x 2048 | 200000 | 718.81 | 2334.030 |

These measurements were obtained at different
development stages.

Diagnostic frequency, field export frequency and
solver implementation differ between some experiments.

The table must not be interpreted as a controlled
comparison of kernel efficiency.

## 5. Fine Grid Computational Workload

The largest recorded grid contained

    4096 * 2048 = 8388608 lattice cells

The simulation executed 200000 iterations.

Total nominal lattice updates:

    8388608 * 200000
    = 1677721600000

This corresponds to approximately 1.678 trillion
lattice updates.

Recorded execution time:

    718.81 seconds

Recorded throughput:

    2334.03 MLUPS

This is approximately 2.334 billion nominal
lattice updates per second.

The experiment did not establish satisfactory
asymptotic grid convergence.

High computational throughput did not resolve
the numerical accuracy limitations.

## 6. Runtime Configuration Overhead

The original and runtime-configurable wind tunnel
implementations were compared.

| Implementation | Runtime (s) | MLUPS |
|---|---:|---:|
| Original | 138.49 | 1514.30 |
| Runtime configurable | 143.801 | 1458.37 |

The recorded throughput decrease was approximately
3.69 percent.

The cause of the difference was not isolated.

Potential effects include compiler optimization,
runtime indexing, diagnostic overhead and GPU
operating conditions.

These are hypotheses, not established causes.

## 7. Deterministic Force Reduction

A historical 4000-step restart reference experiment
was executed before and after replacing unordered
FP32 atomic force accumulation.

| Implementation | Runtime (s) | MLUPS |
|---|---:|---:|
| Atomic FP32 force accumulation | 2.67179 | 196.231 |
| Deterministic FP64 reduction | 2.22498 | 235.637 |

The recorded throughput improvement was approximately
20.08 percent.

The deterministic implementation also achieved
identical force histories in the restart regression.

The performance result is based on individual
recorded executions.

It does not establish a general 20 percent speedup.

## 8. Mass Diagnostic Overhead

The mass diagnostic experiments used:

- Grid: 1024 x 512.
- Chord: 128.
- Reynolds number: 1000.
- Iterations: 10000.

| Experiment | Runtime (s) | MLUPS |
|---|---:|---:|
| Initial mass diagnostics | 6.28606 | 834.049 |
| Collision residual diagnostics | 7.17758 | 730.452 |
| FP64 lattice weight experiment | Not reported here | 630.015 |

The collision residual implementation introduces
additional arithmetic and device memory storage.

The FP64 weight experiment introduces double-precision
operations through arithmetic type promotion.

The independent performance costs of individual
operations were not isolated.

## 9. Precision Laboratory Configuration

The periodic precision laboratory uses:

- Grid: 256 x 256.
- Iterations: 20000 per model.
- FP32 population storage.
- Periodic boundaries in both directions.
- Diagnostic sampling every 1000 iterations.
- Six collision variants.

Each model executes

    256 * 256 * 20000
    = 1310720000

nominal lattice updates.

The complete six-model experiment executes
7864320000 nominal lattice updates.

## 10. Precision Laboratory Results

The following throughput values were recorded
during the six-model experiment.

| Model | MLUPS |
|---|---:|
| Conventional FP32 | 1120.5063 |
| Mixed FP64 weights | 883.5321 |
| Zero-centered FP32 | 944.1893 |
| Zero-centered mixed precision | 989.3929 |
| Zero-centered FP64 computation | 400.7755 |
| Zero-centered conservative FP32 | 1245.1474 |

These are historical single-run measurements.

They include diagnostic overhead and may be influenced
by execution order and GPU operating conditions.

## 11. Performance and Conservation

Performance must be evaluated alongside maximum
absolute sampled conservation drift.

| Model | MLUPS | Mass drift | X momentum drift | Y momentum drift |
|---|---:|---:|---:|---:|
| Conventional FP32 | 1120.5063 | 18.6389524 | 0.7502620 | 5.69919e-4 |
| Mixed FP64 weights | 883.5321 | 0.0583028 | 0.0040494 | 2.50533e-4 |
| Zero-centered FP32 | 944.1893 | 1.34881e-4 | 0.7516657 | 2.93610e-5 |
| Zero-centered mixed | 989.3929 | 9.56466e-4 | 0.0058655 | 3.99928e-5 |
| FP64 computation | 400.7755 | 3.14411e-5 | 3.24906e-5 | 0 |
| Conservative FP32 | 1245.1474 | 2.22581e-5 | 2.60113e-5 | 3.71129e-6 |

The conservative FP32 variant satisfied all three
preliminary conservation thresholds.

It also recorded the highest throughput in this
particular six-model experiment.

The FP64 computation variant retained better
Y momentum conservation in the recorded samples.

No universal superiority claim is made.

## 12. Conservative FP32 Speedup

Relative to the FP64 computation reference:

$$
S=\frac{1245.1474}{400.7755}\approx3.107
$$

The conservative FP32 implementation recorded
approximately 3.11 times the throughput.

Relative to conventional FP32:

$$
S=\frac{1245.1474}{1120.5063}\approx1.111
$$

The recorded throughput was approximately
11.12 percent higher.

The comparison is preliminary.

Compiler instruction scheduling, register pressure,
occupancy and memory behavior have not been profiled
to explain the measured difference.

## 13. Theoretical Population Memory Traffic

A conventional two-buffer D2Q9 update reads nine
FP32 populations and writes nine FP32 populations.

The nominal population traffic is

    9 * 4 + 9 * 4 = 72 bytes per update

At 2334.03 MLUPS, this corresponds to approximately

    168.05 GB/s

of nominal population traffic.

This is an analytical traffic estimate, not measured
DRAM bandwidth.

Cache reuse, solid-cell handling, auxiliary memory
operations and hardware transactions affect actual
memory traffic.

No measured memory bandwidth or hardware efficiency
claim is made.

## 14. Thermal Observations

The original NACA 0012 wind tunnel experiment
recorded GPU temperatures around 67 to 69 C.

The fine-grid experiment reached approximately
80 to 81 C during recorded observations.

The thermal guard did not report an emergency abort
during these experiments.

Temperature observations are not a controlled
thermal characterization.

They do not establish the absence of throttling.

## 15. Benchmark Methodology Limitations

The historical measurements lack a complete
controlled benchmarking protocol.

Known limitations include:

- No systematic warm-up procedure.
- No fixed GPU clock configuration.
- No randomized model execution order.
- No repeated-run statistical confidence intervals.
- No complete GPU power measurements.
- No kernel-level timing breakdown.
- No measured DRAM throughput.
- No occupancy or register-pressure profiling.
- No independent hardware reproduction.
- Different diagnostic and export frequencies.

These limitations must be considered when comparing
historical throughput measurements.

## 16. Future Benchmark Protocol

Future controlled benchmarking should include:

1. Fixed simulation configurations.
2. Explicit warm-up runs.
3. Multiple measured repetitions.
4. Randomized or balanced execution order.
5. Median, minimum and maximum throughput.
6. Runtime variability reporting.
7. CUDA event-based kernel timing.
8. Separate end-to-end timing.
9. GPU temperature, clock and power logging.
10. Nsight Compute and Nsight Systems profiling.
11. Numerical equivalence and conservation checks.
12. Exact compiler and hardware configuration records.

Performance improvements should be accepted only
when the corresponding correctness requirements
remain satisfied.

## 17. Evidence

Historical numerical evidence is retained in:

- validation/grid_convergence_baseline.txt
- validation/restart_baseline.txt
- validation/mass_budget_v1.csv
- validation/mass_budget_v2.csv
- validation/mass_budget_fp64_weights.csv
- validation/precision_lab_v4.csv

Relevant implementation:

- src/physics/runtime_solver.cu
- experiments/lbm_precision.cu

Not every historical timing measurement is embedded
in a machine-readable validation artifact.

Some measurements originate from recorded development
terminal output.

The performance report must not be interpreted as
an independently certified benchmark publication.
