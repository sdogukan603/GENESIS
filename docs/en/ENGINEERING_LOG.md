# GENESIS Engineering Log

## 1. Purpose

This document records the engineering decisions, numerical
failures, experimental results, and unresolved problems
encountered during the development of GENESIS.

Failures are deliberately preserved.

This is an engineering record, not a marketing document.
Occasional developer remarks may contain profanity.

## 2. Development Environment

The primary development environment consisted of:

- NVIDIA GeForce RTX 4060 Laptop GPU.
- 8 GB of GPU memory.
- Ubuntu running under WSL2.
- NVIDIA CUDA.
- C++20 host code.
- CUDA C++17 device code.
- CMake.
- Python, NumPy and Matplotlib.
- Git version control.

Development and validation were performed on consumer
hardware rather than dedicated HPC infrastructure.

## 3. Initial GPU Infrastructure

The initial development phase established:

- CUDA device initialization.
- CUDA error handling.
- RAII-based device memory management.
- Host-to-device and device-to-host transfers.
- GPU temperature monitoring.
- Basic execution and validation infrastructure.

DeviceBuffer was introduced to manage CUDA allocations
and prevent manual memory ownership errors.

The thermal guard was introduced to reduce hardware
risk during sustained computational workloads.

Thermal protection is not a substitute for hardware-level
protection and does not guarantee emergency state recovery.

## 4. Parametric Geometry and Design Optimization

NACA four-digit airfoil geometry was implemented using
parametric camber and thickness distributions.

An evolutionary optimization prototype was developed.

The optimizer evaluated 4096 candidate designs over
200 generations, corresponding to 819200 evaluations.

The aerodynamic objective was based on an analytical
surrogate rather than direct CFD evaluation.

This distinction is important.

The prototype demonstrated GPU-assisted design search,
but did not establish CFD-validated optimal geometry.

Direct coupling between the optimizer and the CFD solver
remains future work.

## 5. Initial Lattice Boltzmann Solver

A two-dimensional D2Q9 BGK solver was implemented.

The initial implementation established:

- Population initialization.
- Pull streaming.
- BGK collision.
- Stationary solid bounce-back.
- Macroscopic field extraction.
- VTK field export.
- Basic flow visualization.

Visual plausibility was treated as preliminary evidence,
not as proof of numerical or physical correctness.

## 6. Cylinder Flow Experiment

A cylinder flow experiment was performed using:

- Grid: 1024 x 512.
- Cylinder diameter: 64 lattice cells.
- Reynolds number: 150.
- Inlet velocity: 0.06.
- Relaxation time: 0.5768.
- Iterations: 60000.

Recorded results:

| Quantity | Result |
|---|---:|
| Runtime | 57.3381 s |
| Throughput | 548.628 MLUPS |
| Mean drag coefficient | 1.506007 |
| Mean lift coefficient | -0.011239 |
| Lift standard deviation | 0.409727 |
| Preliminary Strouhal estimate | 0.21262 |

Alternating vortex shedding was observed.

The results were not independently validated against
a matched experimental benchmark.

Relevant commit: ec4c828.

## 7. CSV Serialization Failure

An early diagnostic output implementation incorrectly
serialized newline characters.

Escaped newline sequences and a C++ multi-character
literal contaminated the CSV output.

One malformed numerical sequence included the value
23662, which was associated with the serialization error
rather than a physical measurement.

Consequences:

- Diagnostic data could not be parsed normally.
- Automated frequency analysis was interrupted.
- Existing output required recovery and inspection.

The serialization implementation was corrected.

Engineering lesson:

A correct numerical kernel is not sufficient when the
measurement and reporting infrastructure is defective.

Diagnostic output is part of the scientific instrument.

## 8. NACA 0012 Wind Tunnel

A symmetric NACA 0012 airfoil was simulated at zero
angle of attack.

Configuration:

- Grid: 2048 x 1024.
- Chord: 256 lattice cells.
- Reynolds number: 1000.
- Inlet velocity: 0.06.
- Iterations: 100000.
- Relaxation time: 0.54608.

Results:

| Quantity | Result |
|---|---:|
| Runtime | 138.49 s |
| Throughput | 1514.3 MLUPS |
| Final drag coefficient | 0.123540 |
| Final lift coefficient | 0.0000367598 |
| Late-window mean drag | 0.12372307 |
| Late-window mean lift | 0.00001469 |
| Late-window drag drift | 0.147059% |

The wake and pressure fields exhibited approximate
symmetry.

The preliminary lift symmetry and temporal drift
criteria passed.

These results established an internal baseline, not
an independently validated aerodynamic solution.

Relevant commit: 475a8ff.

## 9. Runtime Configuration Refactoring

The initial CFD implementation relied on compile-time
simulation parameters.

This made systematic parameter studies unnecessarily
difficult.

The solver was refactored to support runtime configuration
of grid dimensions, Reynolds number, chord, velocity,
angle of attack, iteration count and output intervals.

A regression experiment compared the original solver
with the runtime-configurable implementation.

| Metric | Result |
|---|---:|
| Mean drag relative difference | 0.000037% |
| Mean lift absolute difference | 0.000004115 |
| Drag RMSE | 0.000000888 |
| Lift RMSE | 0.000044949 |

All five regression criteria passed.

The runtime implementation was approximately 3.69%
slower in the recorded single-run comparison.

The cause of this performance difference was not isolated.

Relevant commit: 48703c9.

## 10. Grid Convergence Failure

Three grid resolutions were evaluated at Reynolds
number 1000 and zero angle of attack.

| Grid | Chord | Mean Cd |
|---|---:|---:|
| 1024 x 512 | 128 | 0.124897429 |
| 2048 x 1024 | 256 | 0.123723120 |
| 4096 x 2048 | 512 | 0.122630200 |

The observed convergence order was approximately 0.103624.

The indicative fine-grid GCI was approximately 14.96%.

This was not an acceptable demonstration of asymptotic
grid convergence.

Potential contributing factors included:

- Staircase representation of curved surfaces.
- Simplified inlet and outlet conditions.
- Different relaxation times between grid resolutions.
- Remaining temporal drift.
- Finite computational domain effects.

These factors were not independently isolated.

The Richardson extrapolation was retained as a historical
calculation, not accepted as a validated reference value.

Engineering lesson:

More lattice cells do not automatically produce a
scientifically trustworthy result.

Relevant commit: 45e87c1.

## 11. Checkpoint and Restart Infrastructure

A versioned binary checkpoint format was implemented.

The format included:

- File signature.
- Format version.
- Completed iteration count.
- Simulation metadata.
- Population count.
- Raw FP32 population state.
- FNV-1a integrity checksum.

The implementation rejected corrupted, truncated,
incompatible and incorrectly sized checkpoint files.

Checkpoint replacement used a temporary file followed
by filesystem rename.

This does not establish full power-loss durability.

The format remains native-endian and does not contain
a complete solver or geometry compatibility fingerprint.

Relevant commit: 3a301da.

## 12. Restart Equivalence Failure

A 4000-iteration reference simulation was compared
against a simulation interrupted at iteration 2000
and subsequently restarted.

The final population checkpoints were byte-identical.

However, aerodynamic force histories differed.

| Quantity | Maximum absolute difference |
|---|---:|
| Fx | 5.848e-7 |
| Fy | 6.4373016322e-6 |
| Cd | 5.082e-6 |
| Cl | 5.5879354082e-5 |

The lift coefficient comparison failed the selected
regression tolerance.

The simulation state was reproducible, but the force
measurement was not.

The force implementation used unordered FP32 atomic
accumulation.

Floating-point non-associativity allowed different
accumulation orders to produce different rounded results.

Developer observation:

The damn simulation was identical, but the instrument
measuring it was not.

Relevant commit: 43a99df.

## 13. Deterministic Force Reduction

The atomic accumulation was replaced with a fixed
two-stage FP64 reduction.

The repeated restart experiment produced:

- Byte-identical checkpoint files.
- Identical aerodynamic force CSV files.
- Identical probe CSV files.
- Zero differing population bits.
- Zero population RMSE.

An automated CUDA restart regression test was added.

All eight CTest tests passed.

The deterministic implementation was also faster in
the recorded single-run comparison.

A controlled performance study would be required
to establish the magnitude and cause of that improvement.

Relevant commit: 8fc319c.

## 14. Mass Conservation Investigation

The open-domain solver exhibited changes in total
fluid mass.

Initially, these changes could not be attributed
to individual numerical operations.

A deterministic FP64 mass diagnostic was implemented.

Mass was measured:

1. Before streaming and collision.
2. After streaming and collision.
3. After boundary condition application.

The initial experiment identified positive combined
streaming and collision contributions, accompanied
by negative boundary contributions.

Open-domain mass variation alone was not treated as
proof of a conservation violation.

Relevant commit: a4a2a7d.

## 15. Collision Residual Isolation

The collision kernel was instrumented to measure
the local difference between incoming and outgoing
population sums.

The measured mean collision mass residual was

+0.006941227056086

per sampled iteration in the selected experiment.

All ten sampled collision residuals were positive.

This indicated a systematic numerical bias rather
than purely zero-centered random error.

The streaming contribution was inferred by subtraction,
not measured through an independent complete flux budget.

Relevant commit: 5c12d14.

## 16. FP32 Lattice Weight Investigation

The conventional FP32 lattice weights were accumulated
using FP64 arithmetic.

Their sum was

1.00000000745058060

rather than exactly one.

The simplified weight-only bias estimate was
approximately 0.007449312900156.

The measured mean collision residual was approximately
0.006941227056086.

The agreement motivated an FP64 weight experiment.

Changing the weights to FP64 reduced the absolute
mean collision residual by approximately 93.33%.

However:

- The remaining residual was nonzero.
- Its sign became negative.
- Recorded throughput decreased.
- Type promotion affected additional calculations.
- Initialization and inlet equilibrium evaluation changed.

The experiment therefore did not isolate the weight
representation error completely.

The production solver was not replaced by this experiment.

Relevant commit: ced8e0b.

## 17. Periodic Precision Laboratory

A standalone periodic-domain laboratory was created
to remove inlet, outlet and solid boundary effects
from the conservation investigation.

Configuration:

- Grid: 256 x 256.
- Iterations: 20000.
- Periodic boundaries in both directions.
- Relaxation time: approximately 0.52304.
- Sinusoidal density and velocity perturbations.

Six collision variants were evaluated.

### Conventional FP32

The baseline exhibited substantial systematic mass
and longitudinal momentum drift.

### Mixed FP64 Weights

Mass and momentum drift decreased significantly.

The improvement came with a throughput cost and did
not eliminate conservation errors.

### Zero-Centered FP32

The shifted population representation dramatically
reduced mass drift.

However, longitudinal momentum drift remained
comparable to the conventional FP32 baseline.

This was a partial success and a failed complete
conservation solution.

### Zero-Centered Mixed Precision

FP64 weights improved longitudinal momentum conservation.

However, mass drift increased relative to the pure
zero-centered FP32 variant.

Improving one conserved quantity did not automatically
improve every conserved quantity.

### Zero-Centered FP64 Computation

FP64 collision arithmetic with FP32 population storage
produced a substantially more accurate reference.

Its throughput was significantly lower.

The implementation was retained as a numerical reference,
not selected as the preferred performance-oriented solution.

Relevant commits:

- f41d6a0
- 3caac5d
- 1ecf559

## 18. Conservative FP32 Collision Operator

A local residual correction was added to the
zero-centered FP32 collision operator.

The correction targets:

- Zeroth moment conservation.
- X momentum conservation.
- Y momentum conservation.

It also preserves the provisional second raw moment
in exact arithmetic.

The implementation avoids FP64 collision computation.

The following table records maximum absolute drift
over the sampled periodic experiment.

| Model | Mass | X momentum | Y momentum |
|---|---:|---:|---:|
| Conventional FP32 | 18.6389524 | 0.7502620 | 5.69919e-4 |
| Mixed FP64 weights | 0.0583028 | 0.0040494 | 2.50533e-4 |
| Zero-centered FP32 | 1.34881e-4 | 0.7516657 | 2.93610e-5 |
| Zero-centered mixed | 9.56466e-4 | 0.0058655 | 3.99928e-5 |
| Zero-centered FP64 compute | 3.14411e-5 | 3.24906e-5 | 0 |
| Conservative FP32 | 2.22581e-5 | 2.60113e-5 | 3.71129e-6 |

Relative to conventional FP32, the conservative
operator reduced maximum sampled drift by approximately:

- 837403 times for mass.
- 28844 times for X momentum.
- 154 times for Y momentum.

The selected preliminary acceptance threshold of
1e-4 was satisfied for all three quantities.

Recorded throughput:

- FP64 computation reference: 400.7755 MLUPS.
- Conservative FP32: 1245.1474 MLUPS.

The conservative variant was approximately 3.11 times
faster in this particular recorded comparison.

This is not a controlled general performance guarantee.

The result does not establish unconditional stability,
population positivity or physical accuracy.

The operator remains experimental.

## 19. The Historical Commit

Commit: 7fdc8a1

Original commit subject:

> Sonunda şu amına koduğumun kütle ve momentum korunumu problemini çözdük

Approximate English translation:

> Finally solved this fucking mass and momentum conservation problem.

The commit records the successful preliminary periodic
conservation experiment after several unsuccessful
or incomplete approaches.

The original commit and its history are deliberately
preserved.

Milestone tag: milestone/conservative-fp32.

The language reflects developer frustration and relief.
It does not constitute a claim that every conservation
problem in the complete CFD solver has been solved.

## 20. Preservation of Experimental History

The FP64 lattice weight research was preserved in the
main development history without replacing the primary
solver implementation.

Relevant commit: 7ae6904.

Failed experiments and rejected approaches are retained
because they provide evidence for subsequent decisions.

The repository history is part of the engineering record.

## 21. Remaining Problems

The following work remains unresolved:

- Conservative collision robustness across parameters.
- Long-duration numerical stability.
- Independent analytical and experimental validation.
- Complete open-boundary mass flux accounting.
- Improved curved-wall boundary treatment.
- Demonstration of asymptotic grid convergence.
- Conservative operator integration into the main solver.
- Checkpoint compatibility for shifted populations.
- Controlled performance benchmarking.
- Direct CFD-driven design optimization.

## 22. Engineering Principles

GENESIS follows these development principles:

1. Conservation must be measured, not assumed.
2. Visual plausibility is not physical validation.
3. Numerical failures must be documented.
4. Performance must not conceal incorrect results.
5. Reproducibility includes the measurement infrastructure.
6. Experimental success must not be overstated.
7. Development history must not be rewritten to hide failures.

This document records the major known engineering events.
It is not a complete transcript of every development action.

Raw validation records and Git history provide additional
historical evidence.
