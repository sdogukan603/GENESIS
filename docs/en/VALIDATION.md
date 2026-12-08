# GENESIS Verification and Validation Report

## 1. Validation Status

GENESIS is early-stage research software.

The current evidence establishes selected software
verification results and preliminary numerical behavior.

Independent physical validation remains incomplete.

The project distinguishes between:

- Software verification.
- Numerical verification.
- Regression testing.
- Conservation testing.
- Grid convergence.
- Independent physical validation.

Success in one category does not imply success
in every other category.

## 2. Software Verification

The automated test suite is executed using:

    ctest --test-dir build --output-on-failure

The recorded development baseline is eight passing tests.

The suite covers configuration validation, command-line
parsing, device memory infrastructure, checkpoint
integrity and restart equivalence.

This result applies to the recorded development
environment and tested configurations.

## 3. Cylinder Flow Experiment

Configuration:

| Parameter | Value |
|---|---:|
| Grid | 1024 x 512 |
| Diameter | 64 |
| Reynolds number | 150 |
| Inlet velocity | 0.06 |
| Relaxation time | 0.5768 |
| Iterations | 60000 |

Results:

| Quantity | Value |
|---|---:|
| Mean Cd | 1.506007 |
| Mean Cl | -0.011239 |
| Cl standard deviation | 0.409727 |
| Minimum Cl | -0.611091 |
| Maximum Cl | 0.588438 |
| Preliminary Strouhal estimate | 0.21262 |

Alternating vortex shedding was observed.

Status: preliminary qualitative evidence.

Quantitative comparison against an independent
benchmark with matched boundary conditions remains
required.

## 4. Symmetric Airfoil Experiment

Geometry: NACA 0012.

| Parameter | Value |
|---|---:|
| Grid | 2048 x 1024 |
| Chord | 256 |
| Reynolds number | 1000 |
| Angle of attack | 0 degrees |
| Inlet velocity | 0.06 |
| Iterations | 100000 |

The final analysis window begins at iteration 80000
and contains 201 force samples.

| Quantity | Value |
|---|---:|
| Mean Cd | 0.12372307 |
| Cd standard deviation | 0.00010017 |
| Mean Cl | 0.00001469 |
| Cl RMS | 0.00006904 |
| Maximum absolute Cl | 0.00018588 |
| Cd temporal drift | 0.147059% |

Preliminary acceptance criteria:

| Criterion | Threshold | Status |
|---|---:|---|
| Absolute mean Cl | Below 0.001 | PASS |
| Mean Cd | Positive | PASS |
| Cd temporal drift | Below 1% | PASS |

The observed symmetry is consistent with the selected
symmetric geometry and zero angle of attack.

These criteria do not establish absolute aerodynamic
coefficient accuracy.

## 5. Runtime Solver Regression

The original wind tunnel solver and runtime-configurable
solver were compared using matching configurations.

| Metric | Measured | Threshold | Status |
|---|---:|---:|---|
| Mean Cd relative difference | 0.000037% | 0.5% | PASS |
| Mean Cl absolute difference | 0.000004115 | 0.0005 | PASS |
| Cd RMSE | 0.000000888 | 0.001 | PASS |
| Cl RMSE | 0.000044949 | 0.001 | PASS |
| Runtime absolute mean Cl | 0.000018807 | 0.001 | PASS |

Status: all five regression criteria passed.

This establishes agreement between two implementations
of the same underlying numerical model.

It does not independently validate that model.

## 6. Grid Convergence

Three grid levels were evaluated.

| Parameter | Coarse | Medium | Fine |
|---|---:|---:|---:|
| Nx | 1024 | 2048 | 4096 |
| Ny | 512 | 1024 | 2048 |
| Chord | 128 | 256 | 512 |
| Iterations | 50000 | 100000 | 200000 |
| Relaxation time | 0.52304 | 0.54608 | 0.59216 |
| Mean Cd | 0.124897429 | 0.123723120 | 0.122630200 |
| Mean Cl | 0.000173261 | 0.000018807 | 0.000008465 |
| Cd temporal drift | 0.086299% | 0.147205% | 0.250554% |

All three cases use Reynolds number 1000, inlet
velocity 0.06 and zero angle of attack.

The nondimensional simulated duration is 23.4375
convective time units.

The study uses acoustic scaling and changes the
relaxation time between grid levels.

Calculated results:

| Metric | Value |
|---|---:|
| Coarse-medium Cd difference | 0.940219% |
| Medium-fine Cd difference | 0.883360% |
| Observed order | 0.103624 |
| Richardson extrapolation | 0.107954045 |
| Indicative fine-grid GCI | 14.959768% |

Status: asymptotic convergence NOT ESTABLISHED.

The low observed convergence order prevents confident
interpretation of the extrapolated value.

The GCI is retained as an indicative historical
calculation rather than a validated uncertainty bound.

## 7. Checkpoint Integrity Verification

Checkpoint tests cover:

- Serialization and deserialization.
- Replacement of an existing checkpoint.
- Configuration mismatch rejection.
- Invalid completed-step rejection.
- Corrupted payload rejection.
- Truncated file rejection.
- Unexpected trailing data rejection.

The recorded checkpoint unit tests passed.

The checksum is intended to detect accidental
corruption, not malicious modification.

## 8. Initial Restart Regression Failure

A continuous 4000-step simulation was compared with
a simulation restarted after 2000 steps.

The final population checkpoints were byte-identical.

However, the force histories were not identical.

Maximum absolute differences:

| Quantity | Difference |
|---|---:|
| Fx | 5.848e-7 |
| Fy | 6.4373016322e-6 |
| Cd | 5.082e-6 |
| Cl | 5.5879354082e-5 |

The selected Cl tolerance was 1e-5.

Status: FAIL for force-history equivalence.

The population state itself passed byte-level comparison.

The failure was addressed through deterministic
FP64 force reduction.

## 9. Deterministic Restart Regression

Configuration:

| Parameter | Value |
|---|---:|
| Grid | 512 x 256 |
| Chord | 64 |
| Reynolds number | 1000 |
| Inlet velocity | 0.06 |
| Restart step | 2000 |
| Final step | 4000 |
| Population count | 1179648 |
| Checkpoint size | 4718648 bytes |

Results:

| Criterion | Result |
|---|---|
| Checkpoint byte equality | PASS |
| Population maximum error | 0 |
| Population RMSE | 0 |
| Differing population bits | 0 |
| Differing force CSV rows | 0 |
| Differing probe CSV rows | 0 |

Both final checkpoints produced the SHA-256 digest:

    e2cc77036250d90ddbda9430578c9147a352ec997da801a8a191df5b47f606f5

Status: PASS for the tested configuration.

An automated integration test preserves this regression.

The result does not establish bitwise reproducibility
across arbitrary GPUs, compiler versions or settings.

## 10. Open-Domain Mass Diagnostics

The mass diagnostic implementation separates:

- Combined streaming and collision contribution.
- Boundary overwrite contribution.
- Total mass change.
- Local collision residual.
- Inferred streaming contribution.

The conventional FP32 experiment produced a mean
sampled collision residual of approximately

    +0.006941227056086

All ten sampled collision residuals were positive.

The FP64 lattice weight experiment produced

    -0.0004629865288734

The absolute mean residual decreased by approximately
93.329904 percent.

Status: systematic collision bias identified.

Complete cumulative open-domain mass accounting
remains unresolved.

## 11. Periodic Conservation Verification

The precision laboratory removes solid boundaries,
inlets and outlets from the experiment.

Configuration:

| Parameter | Value |
|---|---:|
| Grid | 256 x 256 |
| Iterations | 20000 |
| Relaxation time | Approximately 0.52304 |
| Boundaries | Periodic in both directions |
| Diagnostic interval | 1000 |
| Samples per model | 20 |

The initial state contains sinusoidal density
and velocity perturbations.

All variants use FP32 population storage.

Maximum absolute sampled drift:

| Model | Mass | X momentum | Y momentum |
|---|---:|---:|---:|
| Conventional FP32 | 18.6389524 | 0.7502620 | 5.69919e-4 |
| Mixed FP64 weights | 0.0583028 | 0.0040494 | 2.50533e-4 |
| Zero-centered FP32 | 1.34881e-4 | 0.7516657 | 2.93610e-5 |
| Zero-centered mixed | 9.56466e-4 | 0.0058655 | 3.99928e-5 |
| Zero-centered FP64 compute | 3.14411e-5 | 3.24906e-5 | 0 |
| Conservative FP32 | 2.22581e-5 | 2.60113e-5 | 3.71129e-6 |

These measurements are global lattice-unit drift
relative to each model's initial state.

They are not per-cell error bounds.

The different population representations introduce
different initial rounding characteristics.

## 12. Conservative FP32 Acceptance

The preliminary acceptance threshold is 1e-4 for
each maximum absolute sampled conservation drift.

| Criterion | Measured | Status |
|---|---:|---|
| Maximum mass drift | 2.22581e-5 | PASS |
| Maximum X momentum drift | 2.60113e-5 | PASS |
| Maximum Y momentum drift | 3.71129e-6 | PASS |
| FP32 population storage | Yes | PASS |
| FP32 collision computation | Yes | PASS |

Status: PASS for the selected periodic experiment.

This threshold is a project-specific preliminary
criterion, not an established industry standard.

The experimental operator has not yet passed a
systematic robustness campaign.

Local field accuracy and population positivity
remain unverified.

## 13. Validation Matrix

| Area | Status |
|---|---|
| Automated software tests | PASS |
| Runtime implementation regression | PASS |
| Checkpoint integrity | PASS |
| Controlled restart equivalence | PASS |
| Deterministic force diagnostics | PASS |
| Symmetric airfoil preliminary criteria | PASS |
| Periodic conservative FP32 experiment | PASS |
| Asymptotic grid convergence | NOT ESTABLISHED |
| Complete open-domain mass budget | INCOMPLETE |
| Independent physical validation | PENDING |
| Conservative operator robustness | PENDING |
| Conservative operator CFD integration | PENDING |
| Cross-platform reproducibility | NOT ESTABLISHED |

## 14. Required Future Validation

Future work should include:

- Analytical shear-wave decay verification.
- Taylor-Green vortex comparison.
- Controlled relaxation-time parameter sweeps.
- Velocity and density perturbation sweeps.
- Long-duration stability experiments.
- Physical population positivity checks.
- Local field comparison against FP64 references.
- Independent cylinder and airfoil benchmarks.
- Improved curved-boundary treatment.
- Repeated grid convergence studies.
- Complete boundary mass and momentum flux budgets.

## 15. Evidence and Traceability

Relevant analysis scripts and historical records:

- scripts/analyze_wind_tunnel.py
- scripts/compare_solvers.py
- scripts/grid_convergence.py
- scripts/validate_restart.py
- scripts/validate_deterministic_restart.py
- tests/restart_integration_test.py
- validation/grid_convergence_baseline.txt
- validation/restart_baseline.txt
- validation/mass_budget_v1.csv
- validation/mass_budget_v2.csv
- validation/mass_budget_fp64_weights.csv
- validation/precision_lab_v4.csv

The repository retains selected validation records.

Large generated simulation outputs are excluded
from version control.

The evidence summarized here is not a certification
of engineering suitability or production readiness.

## 16. Analytical Shear-Wave Decay Verification

Date: 2026-12-08.

The experiment used a periodic 256 x 256 grid,
12000 iterations, an initial velocity amplitude
of 0.02, wave mode 4, and relaxation time
approximately 0.52304.

Analytical viscosity: 0.00768.

| Metric | FP64 compute | Conservative FP32 |
|---|---:|---:|
| Measured viscosity | 0.00768615482831 | 0.00768615325421 |
| Viscosity error (%) | 0.0801409936 | 0.0801204976 |
| Maximum normalized L2 | 0.000801571608 | 0.000801545488 |
| Minimum physical population | 0.0261444443863 | 0.0261444443863 |
| Maximum mass drift | 0.000175001754542 | 0.0000960151082836 |
| Maximum X momentum drift | 0 | 0.000227914988727 |
| Maximum Y momentum drift | 0 | 0.00000235879747379 |

Both operators passed the preliminary viscosity,
field error, and sampled population positivity
acceptance criteria.

Samples before iteration 1000 were excluded
from the viscosity regression.

Conservative FP32 X momentum drift exceeded
the previous periodic experiment's conservation
threshold of 1e-4.

The FP64 reference mass drift also exceeded
that threshold. This threshold was not a
predefined acceptance criterion for this experiment.

Status: analytical verification passed.
General conservation robustness remains unproven.

Both models use FP32 population storage.
Positivity and conservation diagnostics were
sampled every 500 iterations.

Raw data: validation/shear_wave_baseline.csv.
