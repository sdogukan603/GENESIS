# Mass Conservation Diagnostics V1

## Configuration

- GPU: NVIDIA GeForce RTX 4060 Laptop GPU
- Grid: 1024 x 512
- Airfoil: NACA 0012
- Chord: 128
- Reynolds number: 1000
- Lattice velocity: 0.06
- Relaxation time: 0.52304
- Angle of attack: 0 degrees
- Iterations: 10000
- Solid cells: 1337
- Fluid cells: 522951
- Diagnostic interval: 1000

## Results

- Regression tests: 8/8 passed
- Runtime: 6.28606 seconds
- Throughput: 834.049 MLUPS
- Final fluid mass: 522957.25183029473

## Observations

All ten sampled iterations exhibit positive combined
streaming/collision mass changes and negative boundary
replacement mass changes.

The final mean fluid density is approximately 1.00001195.

## Limitations

Streaming and collision contributions are not isolated.
Inlet and outlet contributions are not isolated.
Measurements represent individual sampled iterations,
not cumulative mass budgets.

An open-domain mass change alone does not establish
a violation of mass conservation.

The root cause of the observed mass variation remains
unresolved.

Raw measurements: mass_budget_v1.csv
