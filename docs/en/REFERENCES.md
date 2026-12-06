# GENESIS Scientific and Technical References

## 1. Purpose

This document identifies scientific literature, numerical
methods and technical documentation relevant to GENESIS.

The references provide theoretical foundations and
background for the implemented and experimental methods.

Their inclusion does not imply endorsement, affiliation,
independent validation or certification of GENESIS.

Some references describe methods intended for future
development rather than currently implemented capabilities.

## 2. Kinetic Theory and BGK Collision

Bhatnagar, P. L., Gross, E. P., and Krook, M. (1954).

A Model for Collision Processes in Gases. I. Small
Amplitude Processes in Charged and Neutral One-Component
Systems.

Physical Review, 94, 511-525.

https://doi.org/10.1103/PhysRev.94.511

Relevance:

- Relaxation toward equilibrium.
- BGK collision approximation.
- Kinetic representation of fluid behavior.

## 3. Lattice Boltzmann Method

Qian, Y. H., d'Humieres, D., and Lallemand, P. (1992).

Lattice BGK Models for Navier-Stokes Equation.

Europhysics Letters, 17(6), 479-484.

https://doi.org/10.1209/0295-5075/17/6/001

Relevance:

- Discrete lattice velocity models.
- Lattice BGK formulation.
- Recovery of macroscopic fluid equations.

## 4. General Lattice Boltzmann Theory

Kruger, T., Kusumaatmaja, H., Kuzmin, A., Shardt, O.,
Silva, G., and Viggen, E. M. (2017).

The Lattice Boltzmann Method: Principles and Practice.

Springer.

https://doi.org/10.1007/978-3-319-44649-3

Relevance:

- D2Q9 lattice formulation.
- Equilibrium distribution functions.
- Macroscopic moments.
- Collision and streaming.
- Boundary conditions.
- Lattice-unit conversion.
- Numerical stability.

## 5. Computational Fluid Dynamics

Anderson, J. D. (1995).

Computational Fluid Dynamics: The Basics with Applications.

McGraw-Hill.

Relevance:

- Conservation equations.
- Computational fluid dynamics fundamentals.
- Numerical discretization.
- Boundary conditions.
- Interpretation of numerical flow solutions.

## 6. Momentum Exchange and Solid Boundaries

Ladd, A. J. C. (1994).

Numerical simulations of particulate suspensions via
a discretized Boltzmann equation. Part 1.
Theoretical foundation.

Journal of Fluid Mechanics, 271, 285-309.

https://doi.org/10.1017/S0022112094001771

Relevance:

- Fluid-solid momentum transfer.
- Lattice Boltzmann solid boundaries.
- Hydrodynamic force calculation.

## 7. Curved Boundary Treatment

Bouzidi, M., Firdaouss, M., and Lallemand, P. (2001).

Momentum transfer of a Boltzmann-lattice fluid with
boundaries.

Physics of Fluids, 13, 3452-3459.

https://doi.org/10.1063/1.1399290

Relevance:

- Interpolated bounce-back.
- Curved solid boundaries.
- Improved geometric boundary representation.

Implementation status:

Interpolated curved-boundary treatment is a future
development objective. The current runtime solver
uses stationary halfway bounce-back with rasterized
solid geometry.

## 8. Lattice Boltzmann Boundary Conditions

Zou, Q., and He, X. (1997).

On pressure and velocity boundary conditions for
the lattice Boltzmann BGK model.

Physics of Fluids, 9, 1591-1598.

https://doi.org/10.1063/1.869307

Relevance:

- Velocity boundary conditions.
- Pressure boundary conditions.
- Population reconstruction at open boundaries.

Implementation status:

This reference provides background for future
boundary-condition improvements. The current inlet
and outlet implementations are simpler treatments.

## 9. Floating-Point Arithmetic

Goldberg, D. (1991).

What Every Computer Scientist Should Know About
Floating-Point Arithmetic.

ACM Computing Surveys, 23(1), 5-48.

https://doi.org/10.1145/103162.103163

Relevance:

- Floating-point representation.
- Rounding errors.
- Numerical cancellation.
- Accumulation errors.
- Numerical reproducibility.

## 10. IEEE Floating-Point Standard

IEEE Std 754-2019.

IEEE Standard for Floating-Point Arithmetic.

https://doi.org/10.1109/IEEESTD.2019.8766229

Relevance:

- Binary32 and binary64 representations.
- Floating-point rounding.
- Arithmetic behavior.
- Precision limitations.

GENESIS does not claim formal IEEE compliance
certification.

## 11. Numerical Stability and Accuracy

Higham, N. J. (2002).

Accuracy and Stability of Numerical Algorithms.

Second edition.

Society for Industrial and Applied Mathematics.

https://doi.org/10.1137/1.9780898718027

Relevance:

- Numerical error analysis.
- Floating-point accumulation.
- Numerical stability.
- Interpretation of computed results.

## 12. Reduced-Precision Lattice Boltzmann Computation

Lehmann, M., Krause, M. J., Amati, G., Sega, M.,
Harting, J., and Gekle, S. (2022).

Accuracy and performance of the lattice Boltzmann
method with 64-bit, 32-bit, and customized 16-bit
number formats.

Physical Review E, 106, 015308.

https://doi.org/10.1103/PhysRevE.106.015308

Relevance:

- Floating-point precision in LBM.
- Shifted population representations.
- Numerical accuracy.
- Memory and computational performance.

This literature is relevant to the precision
experiments conducted in GENESIS.

The experimental conservative FP32 correction is
documented separately in the mathematical foundations
and engineering log.

No claim of scientific novelty or priority is made
without a dedicated literature review.

## 13. Grid Convergence and Numerical Uncertainty

Roache, P. J. (1994).

Perspective: A Method for Uniform Reporting of
Grid Refinement Studies.

Journal of Fluids Engineering, 116(3), 405-413.

https://doi.org/10.1115/1.2910291

Relevance:

- Grid refinement.
- Richardson extrapolation.
- Grid Convergence Index.
- Numerical uncertainty reporting.

GENESIS has not yet established asymptotic grid
convergence for its airfoil experiment.

## 14. Discretization Uncertainty

Celik, I. B., Ghia, U., Roache, P. J.,
Freitas, C. J., Coleman, H., and Raad, P. E. (2008).

Procedure for Estimation and Reporting of Uncertainty
Due to Discretization in CFD Applications.

Journal of Fluids Engineering, 130(7), 078001.

https://doi.org/10.1115/1.2960953

Relevance:

- Observed convergence order.
- Discretization uncertainty.
- Grid refinement methodology.
- Reporting of CFD numerical evidence.

## 15. Verification and Validation

Oberkampf, W. L., and Roy, C. J. (2010).

Verification and Validation in Scientific Computing.

Cambridge University Press.

Relevance:

- Code verification.
- Solution verification.
- Physical validation.
- Numerical uncertainty.
- Separation of numerical and modeling errors.

## 16. NACA Airfoil Geometry

Jacobs, E. N., Ward, K. E., and Pinkerton, R. M. (1933).

The Characteristics of 78 Related Airfoil Sections
from Tests in the Variable-Density Wind Tunnel.

NACA Report No. 460.

NASA Technical Reports Server:

https://ntrs.nasa.gov/

Relevance:

- NACA airfoil families.
- Parametric airfoil geometry.
- Thickness and camber distributions.

GENESIS uses a NACA-style geometry formulation with
a modified thickness coefficient for a closed
trailing edge.

## 17. Aerodynamic Theory

Anderson, J. D.

Fundamentals of Aerodynamics.

McGraw-Hill.

Relevance:

- Thin airfoil theory.
- Lift and drag coefficients.
- Reynolds number.
- Finite-wing effects.
- Induced drag.
- Aerodynamic force normalization.

The analytical optimization surrogate in GENESIS
uses simplified aerodynamic approximations.

It is not a substitute for validated CFD or
experimental aerodynamic measurements.

## 18. Evolutionary Optimization

Holland, J. H. (1975).

Adaptation in Natural and Artificial Systems.

University of Michigan Press.

Relevance:

- Population-based optimization.
- Selection.
- Crossover.
- Mutation.
- Evolutionary search.

GENESIS implements a simplified evolutionary
optimization prototype using an analytical
aerodynamic fitness function.

## 19. CUDA Programming

NVIDIA CUDA C++ Programming Guide.

https://docs.nvidia.com/cuda/cuda-c-programming-guide/

NVIDIA CUDA C++ Best Practices Guide.

https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/

Relevance:

- CUDA execution model.
- Device memory management.
- Global and shared memory.
- Thread synchronization.
- Memory coalescing.
- GPU numerical computation.
- Performance optimization.

## 20. GPU Floating-Point Computation

NVIDIA.

Floating Point and IEEE 754 Compliance for NVIDIA GPUs.

https://docs.nvidia.com/cuda/floating-point/

Relevance:

- GPU floating-point arithmetic.
- Fused multiply-add.
- Arithmetic precision.
- Operation ordering.
- CPU and GPU numerical differences.

## 21. GPU Performance Analysis

NVIDIA Nsight Compute Documentation.

https://docs.nvidia.com/nsight-compute/

NVIDIA Nsight Systems Documentation.

https://docs.nvidia.com/nsight-systems/

Relevance:

- Kernel profiling.
- Memory throughput.
- Register pressure.
- Occupancy.
- Execution timelines.
- Performance bottleneck analysis.

Systematic profiler-based characterization remains
a future development objective.

## 22. Software Engineering Documentation

CMake Documentation:

https://cmake.org/documentation/

NumPy Documentation:

https://numpy.org/doc/

Matplotlib Documentation:

https://matplotlib.org/stable/

VTK Documentation:

https://docs.vtk.org/

Git Documentation:

https://git-scm.com/doc

These references support the build system, numerical
analysis, visualization and version-control workflows.

## 23. Internal Engineering Evidence

Project-specific numerical evidence is documented in:

- PHYSICS.md
- MATHEMATICS.md
- ARCHITECTURE.md
- ENGINEERING_LOG.md
- VALIDATION.md
- BENCHMARKS.md

Historical experimental records are preserved in
the repository validation directory.

External scientific literature and internal
experimental evidence serve different purposes.

External literature establishes theoretical context.
Internal experiments document the observed behavior
of this particular implementation.

## 24. Scientific Integrity

GENESIS is independent research software.

The project does not claim that its numerical methods
are universally accurate, scientifically novel,
production-ready or independently certified.

Published literature does not establish the correctness
of a particular software implementation.

All implementation-specific claims require supporting
numerical evidence.

Unsuccessful experiments, unresolved numerical errors
and incomplete validation are retained as part of
the engineering record.
