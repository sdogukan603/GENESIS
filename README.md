# GENESIS

**CUDA-Accelerated Computational Fluid Dynamics and Engineering Design Research Engine**

[![Status](https://img.shields.io/badge/status-experimental-orange)]()
[![Version](https://img.shields.io/badge/version-0.1.0--alpha-blue)]()
[![CUDA](https://img.shields.io/badge/CUDA-Accelerated-76B900)]()
[![C++](https://img.shields.io/badge/C%2B%2B-20-00599C)]()
[![Tests](https://img.shields.io/badge/local%20tests-8%2F8%20passed-brightgreen)]()

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

[Turkish documentation](README.tr.md)

## Overview

GENESIS is an independent research-oriented engineering
software project focused on GPU-accelerated computational
fluid dynamics, aerodynamic analysis, numerical conservation,
deterministic computation, and engineering design optimization.

The project prioritizes numerical transparency, reproducibility,
physical consistency, and documented engineering decisions.

GENESIS is currently experimental software. It is not a
validated industrial CFD package.

## Current capabilities

- CUDA-accelerated two-dimensional D2Q9 BGK lattice Boltzmann solver.
- Parametric NACA four-digit airfoil geometry.
- Virtual wind tunnel simulation.
- Momentum-exchange aerodynamic force calculations.
- Runtime-configurable simulation parameters.
- Deterministic FP64 force reduction.
- Versioned binary checkpoint and restart support.
- Checkpoint integrity and configuration validation.
- GPU temperature monitoring.
- Mass conservation diagnostics.
- Streaming and collision residual analysis.
- VTK field export and Python visualization.
- GPU-accelerated surrogate-based evolutionary optimization.
- Experimental floating-point precision laboratory.
- Automated unit, integration, and regression tests.

## Research highlights

### Numerical conservation

Six collision formulations were evaluated in a periodic
256 x 256 lattice over 20,000 iterations.

The experimental conservative FP32 formulation achieved
the following maximum sampled conservation residuals:

| Metric | Conventional FP32 | Conservative FP32 |
|---|---:|---:|
| Mass drift | 18.638952 | 2.225806e-5 |
| X momentum drift | 0.750262 | 2.601126e-5 |
| Y momentum drift | 5.699191e-4 | 3.711286e-6 |

Relative to conventional FP32, the observed reductions were:

- Mass drift: approximately 837,403 times.
- X momentum drift: approximately 28,844 times.
- Y momentum drift: approximately 154 times.

The experimental formulation also achieved approximately
3.11 times the throughput of the FP64-compute reference
in the same benchmark run.

These results are configuration-specific and do not establish
general physical accuracy or numerical stability.

The conservative operator is not yet integrated into the
primary CFD solver.

Raw results are available in:

- validation/precision_lab_v1.csv
- validation/precision_lab_v2.csv
- validation/precision_lab_v3.csv
- validation/precision_lab_v4.csv

### Deterministic checkpoint and restart

A controlled restart experiment demonstrated:

- Bitwise-identical final population states.
- Identical final checkpoint SHA-256 hashes.
- Identical sampled aerodynamic force records.
- Identical sampled probe records.

These guarantees have been demonstrated for the tested
hardware, executable, and simulation configuration only.

### Grid convergence

A preliminary NACA 0012 grid refinement study was conducted
at Reynolds number 1000 and zero angle of attack.

| Grid | Chord | Mean Cd |
|---|---:|---:|
| 1024 x 512 | 128 | 0.124897429 |
| 2048 x 1024 | 256 | 0.123723120 |
| 4096 x 2048 | 512 | 0.122630200 |

The observed convergence order was approximately 0.103624.

Asymptotic grid convergence has not been established.
Relaxation time varies between grid resolutions.
Independent physical validation remains necessary.

## Performance

Development hardware:

- NVIDIA GeForce RTX 4060 Laptop GPU
- 8 GB GPU memory
- CUDA architecture SM 89
- Linux environment through WSL2

Selected historical measurements:

| Experiment | Grid | MLUPS |
|---|---:|---:|
| Cylinder flow | 1024 x 512 | 548.63 |
| NACA 0012 wind tunnel | 2048 x 1024 | 1514.30 |
| Runtime solver regression | 2048 x 1024 | 1458.37 |
| Fine grid refinement | 4096 x 2048 | 2334.03 |

MLUPS means million lattice updates per second.

These are historical single-run end-to-end measurements,
including experiment-specific diagnostic overhead.
They are not standardized cross-platform benchmarks.

## Requirements

- CMake 3.28 or newer
- CUDA Toolkit with SM 89 support
- Compatible NVIDIA GPU and driver
- C++20-compatible host compiler
- CUDA C++17 support
- Python 3
- nvidia-smi available in PATH
- Linux or WSL2

The current CMake configuration targets SM 89 by default.
Other GPU architectures have not been validated.

## Build

    cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
    cmake --build build -j 4

## Run automated tests

    ctest --test-dir build --output-on-failure

The current development environment has passed all eight
configured automated tests.

## Run a CFD simulation

    ./build/genesis_cfd \
        --nx 2048 \
        --ny 1024 \
        --chord 256 \
        --re 1000 \
        --velocity 0.06 \
        --aoa 0 \
        --steps 100000 \
        --output output/example

Display available configuration options:

    ./build/genesis_cfd --help

## Run the numerical precision laboratory

    ./build/genesis_precision_lab

The experiment writes conservation measurements to:

    output/precision_lab/conservation.csv

## Run evolutionary optimization

    ./build/genesis_optimize

The optimizer uses an analytical aerodynamic surrogate
based on thin-airfoil theory, finite-span corrections,
and approximate drag models.

It does not currently evaluate candidates using the CFD solver.

## Python visualization dependencies

    python3 -m venv .venv
    source .venv/bin/activate
    python -m pip install -r requirements.txt

## Repository structure

    experiments/   Numerical research experiments
    include/       Shared C++ and CUDA components
    src/           Geometry, physics and optimization
    scripts/       Analysis and visualization utilities
    tests/         Automated verification tests
    validation/    Raw measurements and validation records
    docs/          Technical documentation
    output/        Local generated simulation data

## Known limitations

- Two-dimensional D2Q9 formulation.
- Single-relaxation-time BGK collision model.
- Weakly compressible, low-Mach formulation.
- Staircase representation of curved solid boundaries.
- Simplified inlet and outlet boundary conditions.
- Residual collision bias in the primary solver (reduced, not eliminated).
- Incomplete cumulative mass-flux accounting.
- No established asymptotic grid convergence.
- No independently validated industrial aerodynamic predictions.
- No three-dimensional turbulence modeling.
- No coupled CFD-driven design optimization.
- No cross-platform reproducibility guarantee.

## Engineering philosophy

A visually convincing flow field is not sufficient evidence
of a physically correct simulation.

Numerical failures, rejected hypotheses, unsuccessful
experiments, and performance regressions are part of the
engineering record and should remain documented.

The project preserves its development history, including
failed validation attempts and experimental branches.

## Project status

Early-stage independent research software.

GENESIS is not affiliated with any organization.

## Author

Doğukan Şahin

GitHub: [sdogukan603](https://github.com/sdogukan603)

## License

Copyright 2026 Doğukan Şahin.

GENESIS is licensed under the
[Apache License, Version 2.0](LICENSE).

See [NOTICE](NOTICE) for additional attribution information.

## Scientific References

[Scientific and technical references](docs/en/REFERENCES.md)
