# FP64 Lattice Weights Experiment

## Hypothesis

FP32 representation of D2Q9 lattice weights
contributes to systematic collision mass bias.

## Theoretical analysis

FP32 weight sum evaluated in FP64:
1.00000000745058060

Weight representation error:
7.45058059692382812e-09

Estimated weight-only collision bias:
+7.449312900156e-03

## Experimental results

Baseline mean residual:
+6.941227056086e-03

FP64 weights mean residual:
-4.629865288734e-04

Absolute mean bias reduction:
93.329904 percent

Baseline throughput: 730.452 MLUPS
Experimental throughput: 630.015 MLUPS

Regression tests: 8/8 passed

## Limitations

The experiment also changes equilibrium arithmetic
through C++ type promotion.

Initialization and inlet equilibrium calculations
are affected.

The remaining residual is consistently negative.

Performance measurements are based on single runs.

The weight representation error is strongly implicated,
but its independent contribution is not fully isolated.

## Decision

Preserve this experiment without merging it into
the production solver until further investigation.
