# GENESIS Software Architecture

## 1. Architectural Overview

GENESIS is a modular CUDA-accelerated research engine
for computational fluid dynamics and aerodynamic
design optimization.

The architecture separates:

- Host-side simulation orchestration.
- GPU numerical computation.
- Parametric geometry generation.
- Evolutionary design optimization.
- Numerical diagnostics.
- Checkpoint persistence.
- Scientific visualization.
- Experimental numerical methods.

The CFD solver and evolutionary optimizer are currently
independent computational components.

Direct CFD-driven optimization is not yet implemented.

## 2. Technology Stack

| Component | Technology |
|---|---|
| Host programming | C++20 |
| GPU programming | CUDA C++17 |
| Build system | CMake |
| Numerical analysis | Python and NumPy |
| Visualization | Matplotlib and VTK output |
| Version control | Git |
| Testing | CTest and Python |

The current CMake configuration targets CUDA architecture
89, corresponding to NVIDIA Ada Lovelace GPUs.

Portability to other GPU architectures requires
configuration changes and additional validation.

## 3. Repository Organization

    GENESIS/
    |-- include/genesis/
    |-- src/
    |   |-- physics/
    |-- experiments/
    |-- tests/
    |-- scripts/
    |-- validation/
    |-- docs/
    |   |-- en/
    |   |-- tr/
    |-- output/
    |-- CMakeLists.txt
    |-- requirements.txt
    |-- README.md
    |-- README.tr.md
    |-- LICENSE
    |-- NOTICE

Header files contain reusable infrastructure,
configuration structures and numerical utilities.

The physics directory contains CFD implementations.

The experiments directory contains experimental
numerical methods that are not necessarily integrated
into the primary solver.

Validation records preserve historical numerical evidence.

Generated simulation output is excluded from Git.

## 4. Computational Components

| Executable | Responsibility |
|---|---|
| genesis | Initial CUDA infrastructure |
| airfoil_demo | Parametric airfoil demonstration |
| genesis_optimize | Evolutionary optimization |
| genesis_lbm | Initial lattice Boltzmann solver |
| genesis_lbm_validation | Preliminary CFD validation |
| genesis_lbm_forces | Cylinder force measurements |
| genesis_wind_tunnel | Original airfoil wind tunnel |
| genesis_cfd | Runtime-configurable CFD solver |
| genesis_precision_lab | Numerical precision experiments |

Historical solver implementations are retained for
regression testing and engineering traceability.

The primary runtime CFD executable is genesis_cfd.

## 5. Host-Side Configuration

Relevant files:

- include/genesis/simulation_config.hpp
- include/genesis/cli.hpp
- include/genesis/device_config.hpp

SimulationConfig represents host-side simulation parameters.

The command-line parser converts user arguments into
a validated SimulationConfig instance.

Validation includes:

- Minimum grid dimensions.
- Supported population indexing range.
- Chord dimensions.
- Positive Reynolds number.
- Finite and positive inlet velocity.
- Prescribed inlet Mach number restriction.
- Supported angle-of-attack range.
- Positive relaxation viscosity.
- Valid iteration and output intervals.
- Checkpoint configuration consistency.

DeviceConfig contains the numerical parameters required
by CUDA kernels.

It is a trivially copyable, standard-layout structure
passed to device kernels by value.

## 6. GPU Memory Ownership

Relevant file:

- include/genesis/device_buffer.hpp

DeviceBuffer provides RAII-based ownership of CUDA
device allocations.

Its responsibilities include:

- Device memory allocation.
- Automatic resource release.
- Move-only ownership.
- Bounds-aware upload and download operations.
- CUDA error propagation.

The abstraction reduces manual allocation and
deallocation errors.

It does not independently prevent every possible
out-of-bounds access inside CUDA kernels.

## 7. Population Memory Layout

The CFD solver stores D2Q9 populations using a
structure-of-arrays layout.

For N lattice cells, the population index is

    index = direction * N + cell

Each population direction occupies a contiguous
region of device memory.

The primary solver uses FP32 population storage.

Two population buffers are allocated:

- Current state.
- Next state.

The buffers are exchanged after each iteration.

This avoids overwriting populations that are still
required by neighboring cells during streaming.

## 8. Approximate GPU Memory Requirements

The two population buffers require

    2 * 9 * 4 * N = 72 * N bytes

Additional major allocations include:

- Solid mask: approximately N bytes.
- Macroscopic field: approximately 12 * N bytes.
- Collision residual storage: approximately 8 * N bytes.
- Force and mass reduction buffers.

The principal per-cell allocation estimate is therefore

    93 * N bytes

excluding reduction buffers, CUDA runtime overhead,
allocator overhead and other auxiliary allocations.

| Grid | Principal allocation estimate |
|---|---:|
| 1024 x 512 | 46.5 MiB |
| 2048 x 1024 | 186 MiB |
| 4096 x 2048 | 744 MiB |

These are analytical allocation estimates, not measured
peak GPU memory consumption.

## 9. Geometry Generation

Relevant file:

- include/genesis/airfoil.hpp

AirfoilGenome describes the parametric geometry using:

- Maximum camber.
- Camber position.
- Thickness.
- Angle of attack.

The geometry implementation evaluates NACA-style
upper and lower surface coordinates.

The runtime CFD solver constructs a polygon and
rasterizes it into a solid-cell mask.

The mask is generated on the host and uploaded
to GPU memory.

Curved surfaces are represented by discrete solid cells.

Subcell boundary interpolation is not yet implemented.

## 10. CFD Execution Pipeline

The primary simulation pipeline is:

    Parse command-line arguments
                |
    Validate simulation configuration
                |
    Construct device configuration
                |
    Allocate GPU buffers
                |
    Generate and upload solid geometry
                |
    Initialize or restore populations
                |
    Enter simulation loop
                |
    Export diagnostics and checkpoints
                |
    Synchronize and report runtime

The per-iteration sequence is approximately:

    Current post-collision populations
                |
    Optional aerodynamic force measurement
                |
    Optional initial mass measurement
                |
    Pull streaming and BGK collision
                |
    Optional intermediate mass measurement
                |
    Apply inlet and outlet boundaries
                |
    Optional final mass measurement
                |
    Exchange population buffers
                |
    Probe and field diagnostics
                |
    Optional checkpoint
                |
    Periodic thermal monitoring

Force measurements refer to the outgoing populations
before the next streaming operation.

Probe measurements refer to the updated state after
buffer exchange.

The existing iteration labels therefore do not represent
identical sampling phases for every diagnostic.

## 11. CUDA Execution Model

The solver uses a one-dimensional CUDA thread mapping.

A thread identifies its lattice cell using

    cell = blockIdx.x * blockDim.x + threadIdx.x

The primary collision kernel processes one lattice
cell per active thread.

The thread gathers incoming populations, evaluates
macroscopic moments, computes equilibrium populations,
and writes the post-collision state.

The current implementation generally uses blocks
of 256 threads.

This is an implementation choice, not a demonstrated
optimal block size for every GPU.

## 12. Boundary Condition Architecture

Solid boundaries are represented by a device-resident
unsigned-byte mask.

The streaming kernel handles stationary halfway
bounce-back when a source cell is solid.

A separate boundary kernel applies:

- Prescribed inlet equilibrium populations.
- Outlet population copying.

The transverse direction uses periodic indexing.

Boundary treatment is intentionally separated from
the main collision calculation where practical.

The current inlet and outlet models are preliminary
and require further physical validation.

## 13. Deterministic Force Diagnostics

Aerodynamic force calculation uses two CUDA kernels.

Stage one:

- Evaluate fluid-solid momentum exchange.
- Accumulate thread-local FP64 force contributions.
- Perform fixed shared-memory block reductions.
- Store one partial force vector per block.

Stage two:

- Read the block-level partial force vectors.
- Perform a fixed final FP64 reduction.
- Return the total force vector.

The implementation avoids unordered atomic force
accumulation.

Bitwise reproducibility was demonstrated for the
controlled restart experiment on the development system.

Cross-platform bitwise reproducibility is not guaranteed.

## 14. Mass Diagnostic Architecture

Relevant file:

- include/genesis/mass_diagnostics.cuh

The diagnostic system evaluates total fluid mass
using deterministic FP64 reductions.

Solid cells are excluded from the fluid mass sum.

Selected iterations measure mass before collision
and streaming, after collision and streaming, and
after boundary application.

The collision kernel can additionally record
per-cell collision residuals.

The residual array is reduced to a global
collision mass residual.

The streaming contribution is inferred by subtraction.

The existing diagnostic system samples selected
iterations and does not constitute a complete
cumulative boundary flux budget.

## 15. Checkpoint Architecture

Relevant file:

- include/genesis/checkpoint.hpp

The binary checkpoint format uses:

| Field | Representation |
|---|---|
| Magic signature | 8 bytes |
| Version | uint32 |
| Completed step | uint32 |
| Grid dimensions | Two uint32 values |
| Physical parameters | Four FP32 values |
| Population count | uint64 |
| Population state | FP32 array |
| Integrity checksum | uint64 |

The fixed overhead is 56 bytes.

The population payload requires 36 bytes per lattice cell.

The total checkpoint size is therefore

    56 + 36 * N bytes

The format stores the active post-collision state.

Checkpoint loading validates metadata, expected size,
population count, completed iteration and checksum.

The current format uses native byte order.

The FNV-1a checksum detects accidental corruption
but is not a cryptographic authentication mechanism.

Checkpoint replacement uses a temporary file and rename.

Power-loss durability and concurrent writers are
not fully supported.

## 16. Thermal Protection

Relevant file:

- include/genesis/thermal_guard.hpp

GPU temperature is queried through nvidia-smi.

The implemented thresholds are:

| Temperature | Action |
|---|---|
| Below 80 C | Normal operation |
| 80 C or above | Temperature warning |
| 83 C or above | Cooling pause |
| 85 C or above | Abort through exception |
| 75 C or below | Resume after cooling pause |

Temperature is sampled periodically rather than
continuously.

The mechanism depends on successful external
temperature queries.

An emergency checkpoint is not guaranteed during
thermal aborts.

Hardware protection remains the responsibility of
the GPU and system firmware.

## 17. Evolutionary Optimization Architecture

The optimization prototype combines:

- Host-side population generation.
- GPU-side analytical fitness evaluation.
- Host-side ranking and elite selection.
- Crossover.
- Mutation.
- Parameter constraint enforcement.

The optimizer evaluates an analytical aerodynamic
surrogate rather than running CFD for every candidate.

The default prototype uses:

- Population size: 4096.
- Generations: 200.
- Elite count: 128.
- Random seed: 42.

The optimizer and CFD solver are not yet connected
through a unified evaluation interface.

## 18. Experimental Precision Architecture

Relevant file:

- experiments/lbm_precision.cu

The precision laboratory contains six collision
variants selected through compile-time templates.

The laboratory uses periodic boundaries to isolate
numerical conservation behavior.

The experimental conservative FP32 operator remains
separate from the primary CFD implementation.

This separation prevents preliminary experimental
results from silently replacing the established
runtime solver baseline.

## 19. Testing Architecture

The project uses CTest for automated test execution.

The test suite includes configuration validation,
command-line parsing, device memory infrastructure,
checkpoint integrity and CUDA restart regression.

The restart integration test executes separate
simulation processes and compares their output.

The recorded baseline contains eight passing tests.

Passing software tests does not establish complete
physical validation or numerical convergence.

## 20. Output and Visualization

The CFD solver produces diagnostic CSV files and
VTK field snapshots.

Python scripts perform numerical analysis and
generate visualizations.

The diagnostic output includes aerodynamic forces,
probe measurements and mass conservation information.

Generated output is excluded from version control.

Selected validation records are retained separately
to preserve reproducible engineering evidence.

## 21. Architectural Limitations

The current architecture does not implement:

- Multi-GPU domain decomposition.
- Distributed MPI execution.
- Three-dimensional lattice models.
- Adaptive mesh refinement.
- Asynchronous checkpoint pipelines.
- Complete cross-platform GPU abstraction.
- Integrated CFD-driven evolutionary optimization.
- Production-grade fault tolerance.

These limitations are explicitly documented rather
than represented as completed capabilities.
