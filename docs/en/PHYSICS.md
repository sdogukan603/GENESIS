# Physical Foundations of GENESIS

## 1. Scope

GENESIS currently models two-dimensional, isothermal,
weakly compressible fluid flow using the D2Q9 lattice
Boltzmann method with a BGK collision operator.

The governing physical principles are conservation of mass
and conservation of linear momentum.

The current solver does not solve an independent energy
equation and does not model heat transfer.

## 2. Conservation of Mass

The continuity equation is

$$
\frac{\partial \rho}{\partial t}
+\nabla\cdot(\rho\mathbf{u})=0
$$

where:

- rho is fluid density.
- u is fluid velocity.
- t is time.

For a fixed control volume:

$$
\frac{d}{dt}\int_V\rho\,dV
=-\int_{\partial V}\rho\mathbf{u}\cdot\mathbf{n}\,dA
$$

Mass inside an open computational domain may change
because of inlet and outlet fluxes.

A change in total domain mass alone does not demonstrate
a violation of physical conservation.

In a periodic domain without mass sources, total mass
should remain constant apart from numerical errors.

## 3. Conservation of Momentum

Newton's second law applied to a fluid continuum gives
the momentum conservation equation.

For a Newtonian fluid:

$$
\rho\left(
\frac{\partial\mathbf{u}}{\partial t}
+\mathbf{u}\cdot\nabla\mathbf{u}
\right)
=-\nabla p+\nabla\cdot\boldsymbol{\tau}
+\rho\mathbf{b}
$$

Here p is pressure, tau is the viscous stress tensor,
and b is body force per unit mass.

For an incompressible Newtonian fluid with constant
dynamic viscosity:

$$
\nabla\cdot\mathbf{u}=0
$$

$$
\rho\left(
\frac{\partial\mathbf{u}}{\partial t}
+\mathbf{u}\cdot\nabla\mathbf{u}
\right)
=-\nabla p+\mu\nabla^2\mathbf{u}
+\rho\mathbf{b}
$$

GENESIS does not directly discretize these equations.
Its lattice Boltzmann formulation approximates the
corresponding hydrodynamic behavior under appropriate
low-Mach and continuum assumptions.

## 4. Conservation of Energy

The first law of thermodynamics requires conservation
of total energy in an appropriately defined system.

However, the current isothermal D2Q9 BGK formulation
does not independently evolve temperature or total energy.

Consequently, GENESIS does not currently support:

- Thermal fluid simulations.
- Aerodynamic heating.
- Conjugate heat transfer.
- Shock-wave thermodynamics.
- Temperature-dependent material properties.

GPU temperature monitoring is a hardware protection
mechanism, not a physical thermal simulation.

## 5. Newtonian Fluid Assumption

For simple shear flow, Newton's viscosity law is

$$
\tau_{xy}=\mu\frac{\partial u_x}{\partial y}
$$

Kinematic viscosity is

$$
\nu=\frac{\mu}{\rho}
$$

The present solver assumes Newtonian fluid behavior.

Non-Newtonian rheology is not implemented.

## 6. Reynolds Number

The Reynolds number represents the ratio of inertial
to viscous effects:

$$
Re=\frac{UL}{\nu}
$$

For airfoil simulations, L is the chord length.

GENESIS calculates lattice viscosity from the requested
Reynolds number:

$$
\nu=\frac{Uc}{Re}
$$

Reynolds-number similarity is necessary but not sufficient
for complete aerodynamic similarity.

## 7. Mach Number

The Mach number is

$$
Ma=\frac{U}{c_s}
$$

For the D2Q9 lattice in lattice units:

$$
c_s=\frac{1}{\sqrt{3}}
$$

Therefore:

$$
Ma=\sqrt{3}U
$$

The runtime configuration rejects prescribed inlet Mach
numbers above 0.2.

This restriction does not guarantee that local Mach
numbers remain below that threshold throughout the domain.

## 8. Pressure and Density

The isothermal lattice equation of state is

$$
p=c_s^2\rho
$$

The exported gauge pressure uses reference density 1:

$$
p_g=\frac{\rho-1}{3}
$$

These quantities are expressed in lattice units.

Physical SI pressure requires an appropriate unit mapping.

## 9. Aerodynamic Forces

Dynamic pressure is

$$
q_\infty=\frac{1}{2}\rho_\infty U_\infty^2
$$

The conventional aerodynamic coefficients are

$$
C_D=\frac{D}{q_\infty A}
$$

$$
C_L=\frac{L}{q_\infty A}
$$

The two-dimensional GENESIS solver uses chord length
as reference area per unit span and reference density 1.

Its force normalization is

$$
F_{\mathrm{ref}}=\frac{1}{2}U_\infty^2c
$$

Forces are calculated using momentum exchange between
fluid populations and stationary solid boundaries.

The method is consistent with Newton's third law:
momentum transferred to the fluid corresponds to an
opposite momentum transfer to the solid.

## 10. Boundary Conditions

The current solver implements:

- Halfway bounce-back at stationary solid surfaces.
- Periodic boundaries in the transverse direction.
- Prescribed equilibrium populations at the inlet.
- Population copying from the adjacent interior column
  at the outlet.

The inlet and outlet are simplified numerical boundary
conditions rather than complete physical wind tunnel models.

Curved surfaces are represented by a staircase solid mask.

Boundary placement, confinement, outlet reflections,
and geometric discretization may influence the results.

## 11. Vorticity

Two-dimensional vorticity is defined by

$$
\omega_z=
\frac{\partial u_y}{\partial x}
-\frac{\partial u_x}{\partial y}
$$

Vorticity describes local fluid rotation.

GENESIS has demonstrated alternating vortex shedding
behind a cylinder in preliminary numerical experiments.

This observation alone does not establish quantitative
agreement with independent experimental measurements.

## 12. Strouhal Number

The Strouhal number characterizes oscillatory flow:

$$
St=\frac{fL}{U}
$$

where f is the shedding frequency.

Frequency estimates depend on sampling duration,
transient removal, spectral resolution, and probe placement.

## 13. Physical Limitations

The current solver does not implement:

- Three-dimensional flow.
- Independent energy conservation.
- Compressible shock-capturing methods.
- RANS or LES turbulence closures.
- Moving or deformable solid boundaries.
- Fluid-structure interaction.
- Multiphase flow.
- Cavitation.
- Combustion.

The experimental conservative collision operator has
demonstrated reduced numerical conservation drift in
a periodic test domain.

It has not yet been integrated into the primary CFD solver.

Conservation accuracy is necessary but not sufficient
for physical accuracy.

Independent validation remains required.
