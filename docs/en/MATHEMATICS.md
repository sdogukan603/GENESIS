# Mathematical Foundations of GENESIS

## 1. Lattice Units

The solver uses dimensionless lattice units:

$$
\Delta x=\Delta t=1
$$

All velocities, densities, viscosities and forces must
be interpreted consistently within this unit system.

## 2. Boltzmann Equation

The continuous kinetic equation without external forcing is

$$
\frac{\partial f}{\partial t}
+\boldsymbol{\xi}\cdot\nabla f
=\Omega(f)
$$

Here f is the particle distribution function,
xi is microscopic velocity and Omega is the collision operator.

## 3. BGK Approximation

The Bhatnagar-Gross-Krook approximation replaces the
collision integral with relaxation toward equilibrium:

$$
\Omega(f)=-\frac{f-f^{eq}}{\tau}
$$

The discrete lattice relaxation frequency is

$$
\omega=\frac{1}{\tau}
$$

## 4. D2Q9 Velocity Set

D2Q9 represents two spatial dimensions and nine
discrete velocity directions.

| Index | cx | cy | Weight | Opposite |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 4/9 | 0 |
| 1 | 1 | 0 | 1/9 | 3 |
| 2 | 0 | 1 | 1/9 | 4 |
| 3 | -1 | 0 | 1/9 | 1 |
| 4 | 0 | -1 | 1/9 | 2 |
| 5 | 1 | 1 | 1/36 | 7 |
| 6 | -1 | 1 | 1/36 | 8 |
| 7 | -1 | -1 | 1/36 | 5 |
| 8 | 1 | -1 | 1/36 | 6 |

The lattice weights satisfy the following identities
in exact arithmetic:

$$
\sum_i w_i=1
$$

$$
\sum_i w_i c_{i\alpha}=0
$$

$$
\sum_i w_i c_{i\alpha}c_{i\beta}
=c_s^2\delta_{\alpha\beta}
$$

where the lattice sound speed satisfies

$$
c_s^2=\frac{1}{3}
$$

## 5. Macroscopic Moments

Density is the zeroth moment:

$$
\rho=\sum_i f_i
$$

Momentum is the first moment:

$$
\rho\mathbf{u}=\sum_i f_i\mathbf{c}_i
$$

Velocity follows from

$$
\mathbf{u}=\frac{\sum_i f_i\mathbf{c}_i}{\rho}
$$

The second raw moment is

$$
\Pi_{\alpha\beta}
=\sum_i f_i c_{i\alpha}c_{i\beta}
$$

This moment is related to momentum transport and stress.

## 6. Equilibrium Distribution

GENESIS uses the standard second-order isothermal
D2Q9 equilibrium:

$$
f_i^{eq}=w_i\rho
\left[
1+3(\mathbf{c}_i\cdot\mathbf{u})
+\frac{9}{2}(\mathbf{c}_i\cdot\mathbf{u})^2
-\frac{3}{2}|\mathbf{u}|^2
\right]
$$

Its zeroth and first moments match the corresponding
conserved macroscopic quantities in exact arithmetic.

$$
\sum_i f_i^{eq}=\rho
$$

$$
\sum_i\mathbf{c}_i f_i^{eq}=\rho\mathbf{u}
$$

The polynomial equilibrium is a low-Mach approximation,
not the complete continuous Maxwell-Boltzmann distribution.

## 7. Discrete Collision and Streaming

The lattice Boltzmann evolution equation is

$$
f_i(\mathbf{x}+\mathbf{c}_i,t+1)
=f_i(\mathbf{x},t)
-\omega[f_i(\mathbf{x},t)-f_i^{eq}(\mathbf{x},t)]
$$

The CUDA implementation uses pull streaming followed
by local collision and stores post-collision populations.

Two population buffers are exchanged after each iteration.

For a stationary solid source, halfway bounce-back
replaces the incoming population with its opposite
post-collision population at the destination fluid cell.

## 8. Relaxation Time and Viscosity

The standard D2Q9 BGK hydrodynamic limit gives

$$
\nu=c_s^2(\tau-\frac{1}{2})
$$

Therefore

$$
\tau=\frac{1}{2}+3\nu
$$

Using the requested Reynolds number:

$$
\tau=\frac{1}{2}+\frac{3Uc}{Re}
$$

Positive lattice viscosity requires

$$
\tau>\frac{1}{2}
$$

This condition is necessary but does not guarantee
numerical stability.

The viscosity relation follows from the standard
Chapman-Enskog analysis of the lattice Boltzmann equation.

A complete Chapman-Enskog derivation is outside the
scope of this document.

## 9. Collision Conservation

For a collision without external forcing, exact arithmetic
requires

$$
\sum_i(f_i^*-f_i)=0
$$

$$
\sum_i\mathbf{c}_i(f_i^*-f_i)=0
$$

where the asterisk denotes post-collision populations.

These identities follow from matching the equilibrium
density and momentum to the incoming populations.

Floating-point arithmetic can violate these identities
through representation and rounding errors.

## 10. FP32 Weight Representation Error

The conventional FP32 lattice weights, accumulated
in FP64, produce

$$
\sum_i w_i^{FP32}=1.00000000745058060
$$

The representation error is approximately

$$
\epsilon_w=7.4505805969\times10^{-9}
$$

For a simplified equilibrium at rest, the weight-only
collision mass bias is approximately

$$
\Delta M\approx\omega\epsilon_w M
$$

This is an explanatory approximation, not a complete
floating-point error model.

The FP64 weight experiment reduced the absolute mean
sampled collision mass residual by 93.329904 percent.

The experiment also changed arithmetic through type
promotion, initialization and inlet equilibrium evaluation.

The independent contribution of weight representation
was therefore not completely isolated.

## 11. Zero-Centered Population Representation

Define a reference density of one and shifted populations

$$
g_i=f_i-w_i
$$

Then

$$
\rho=1+\sum_i g_i
$$

$$
\rho\mathbf{u}=\sum_i g_i\mathbf{c}_i
$$

These identities assume exact lattice weight moments.

Let

$$
\delta\rho=\rho-1
$$

The shifted equilibrium can be evaluated directly as

$$
g_i^{eq}=w_i\left[
\delta\rho+\rho
\left(
3\mathbf{c}_i\cdot\mathbf{u}
+\frac{9}{2}(\mathbf{c}_i\cdot\mathbf{u})^2
-\frac{3}{2}|\mathbf{u}|^2
\right)
\right]
$$

The shifted BGK collision is

$$
g_i^*=g_i-\omega(g_i-g_i^{eq})
$$

This representation reduces the magnitude of stored
populations near the reference equilibrium.

It can improve floating-point resolution for small
density and velocity perturbations.

However, shifting alone does not guarantee momentum
conservation.

## 12. Conservative FP32 Collision Correction

This experimental operator is implemented as MODE 5
in experiments/lbm_precision.cu.

First, compute the provisional BGK post-collision
populations using FP32 arithmetic.

Define the local conservation residuals:

$$
r_M=\sum_i(g_i-g_i^*)
$$

$$
r_x=\sum_i c_{ix}(g_i-g_i^*)
$$

$$
r_y=\sum_i c_{iy}(g_i-g_i^*)
$$

The correction vector, in D2Q9 index order, is

$$
\delta\mathbf{g}=
(r_M,r_x/2,r_y/2,-r_x/2,-r_y/2,0,0,0,0)
$$

The corrected populations are

$$
\widehat{g}_i=g_i^*+\delta g_i
$$

### Mass correction

$$
\sum_i\delta g_i=r_M
$$

Therefore

$$
\sum_i\widehat{g}_i=\sum_i g_i
$$

in exact arithmetic.

### X momentum correction

$$
\sum_i c_{ix}\delta g_i
=\frac{r_x}{2}+\frac{r_x}{2}=r_x
$$

### Y momentum correction

$$
\sum_i c_{iy}\delta g_i
=\frac{r_y}{2}+\frac{r_y}{2}=r_y
$$

Consequently, the correction restores the incoming
zeroth and first moments in exact arithmetic.

### Second raw moment preservation

The correction also satisfies

$$
\sum_i c_{i\alpha}c_{i\beta}\delta g_i=0
$$

The rest population has zero velocity.
Opposite axial corrections cancel in the diagonal
second moments, while mixed second moments remain zero.

This preserves the second raw moment of the provisional
post-collision distribution in exact arithmetic.

It does not establish preservation of every higher-order
moment or every central moment.

### Floating-point limitations

The residuals and corrections are evaluated in FP32.
Consequently, the corrected moments are not guaranteed
to be exactly conserved in floating-point arithmetic.

Population positivity, stability, physical accuracy,
and behavior near solid boundaries require further tests.

The operator remains experimental and has not yet been
integrated into the primary CFD solver.

No claim of mathematical novelty is made.

## 13. Momentum Exchange Force

For a stationary halfway bounce-back link, the
momentum transferred to the solid is

$$
\Delta\mathbf{p}_i=2f_i^*\mathbf{c}_i
$$

The total force in lattice units is obtained by summing
the contributions of outgoing fluid-solid links.

$$
\mathbf{F}=\sum_{\mathrm{links}}
2f_i^*\mathbf{c}_i
$$

The primary solver uses a fixed two-stage FP64
reduction to improve force reproducibility.

## 14. Deterministic Reduction

Floating-point addition is not associative:

$$
(a+b)+c\ne a+(b+c)
$$

in general floating-point arithmetic.

Unordered atomic accumulation can therefore produce
different rounded results for identical input populations.

GENESIS uses fixed block-level reduction trees followed
by a fixed final reduction for aerodynamic forces.

Bitwise reproducibility has been demonstrated in a
controlled restart test, not across all GPU architectures
or compiler configurations.

## 15. Grid Convergence

For a quantity phi with refinement ratio r, the
observed convergence order is estimated as

$$
p=\frac{\ln|(\phi_3-\phi_2)/(\phi_2-\phi_1)|}{\ln r}
$$

where indices 1, 2 and 3 denote fine, medium and
coarse grids respectively.

Richardson extrapolation is

$$
\phi_{\mathrm{ext}}
=\phi_1+\frac{\phi_1-\phi_2}{r^p-1}
$$

The indicative fine-grid convergence index is

$$
GCI_{\mathrm{fine}}
=F_s\frac{|(\phi_1-\phi_2)/\phi_1|}{r^p-1}
$$

The baseline uses a safety factor of 1.25.

The observed order of approximately 0.103624 is too low
to establish an asymptotic convergence regime.

Relaxation time also varies between grid resolutions.

The reported extrapolation and GCI must not be treated
as validated uncertainty estimates.

## 16. Performance Metric

Throughput is measured in million lattice updates
per second:

$$
MLUPS=\frac{N_xN_yN_{\mathrm{steps}}}{10^6t}
$$

Historical measurements include diagnostic and
experiment-specific execution overhead.

## 17. Implementation References

- include/genesis/simulation_config.hpp
- include/genesis/mass_diagnostics.cuh
- src/physics/runtime_solver.cu
- experiments/lbm_precision.cu
- scripts/grid_convergence.py
- validation/precision_lab_v4.csv
