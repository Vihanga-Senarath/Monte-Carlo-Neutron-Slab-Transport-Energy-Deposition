# Monte Carlo Neutron Slab Transport & Energy Deposition

A C++ Monte Carlo prototype simulating 1D neutron transport through a finite slab (`[0.0, slabThickness]`), tracking particle outcomes (**Absorbed**, **Transmitted**, **Reflected**) and spatial energy deposition across depth bins as part of the **Neutron Deposit Study** capstone.

## Project Structure

```text
.
├── config.hpp          # Simulation parameters and related helper
├── transport.hpp       # Transport types and declarations
├── transport.cpp       # Transport logic
├── io.hpp              # Import and export declarations
├── io.cpp              # Import and export implementations
├── main.cpp            # Simulation setup, history loop, and output
├── plot_deposit.py     # Plots energy deposition across depth bins from the output CSV
└── h-002_He_003.endf   # ENDF cross-section data file used for testing `MF=3` lookup
```

## What This Prototype Models

- **Exponential Free-Path Sampling (`sampleFreePath`)**: Draws step lengths $s = -\ln(r) / \Sigma_t$ with $r \in (0.0, 1.0]$ using `std::mt19937_64` and a uniform real distribution.
- **Collision Branching (`handleCollision`)**: Evaluates absorption vs. scattering at each collision inside the slab using probability $P_a = \Sigma_a / \Sigma_t$.
- **1D Boundary & Scatter Stepping (`stepNeutron`)**: Advances neutron position along `direction` (`+1` or `-1`), checks front (`x < 0.0` $\rightarrow$ `Reflected`) and back (`x > slabThickness` $\rightarrow$ `Transmitted`) boundaries, and reverses `direction` on scatter.
- **ENDF/B-VIII.0 `MF=3` Lookup & Unit Conversion (`io.cpp`, `main.cpp`)**: Parses `(E [eV], sigma [b])` pairs from a requested `MT` channel (normalizing FORTRAN exponent notation and skipping `TAB1` control records), linearly interpolates $\sigma(E)$, converts barns to $\text{cm}^2$ ($1\text{ b} = 10^{-24}\text{ cm}^2$), and computes $\Sigma = n\sigma$ using `numberDensityCm3`.
- **History Loop & Spatial Tallies (`main`)**: Simulates `numNeutrons` histories, tallies outcome counts, and accumulates `neutronEnergy` into `numBins` depth bins upon absorption.

## Input Data Requirement

Place the required ENDF file (currently `h-002_He_003.endf` in the working directory for `MT=2`) before running the executable; `main.cpp` exits with an error if the file cannot be opened or no `MF=3` pairs are found for the target `MT`. Note that `h-002_He_003.endf` is an incident $^3\text{He}$ evaluation used here to validate `MF=3` parsing and cross-section conversion before swapping in a neutron evaluation.

## Build and Run

Compile with `g++` (C++17 or later):

```bash
g++ -std=c++17 -O2 main.cpp transport.cpp io.cpp -o main
./main
```

On Windows PowerShell:

```powershell
g++ -std=c++17 -O2 main.cpp transport.cpp io.cpp -o main; .\main
```

## Roadmap & Next Steps

This prototype establishes a 1D energy-dependent Monte Carlo slab transport baseline toward the **Neutron Deposit Study** capstone and broader computational nuclear physics goals:

- **Neutron Evaluation & Reaction Channels**: Switch to a neutron ENDF evaluation, expose `targetMassA` cleanly in `SimulationConfig`, and support additional `MT` reaction channels and angle/energy distributions.
- **2D Spatial Grid**: Extend particle state to `(x, y)` and tally deposited energy across 2D bins.
- **Performance & HPC**: Parallelize histories with `std::thread` or OpenMP and use Eigen for matrix/tensor math.
- **Validation & UI Integration**: Validate results against reference models/Python workflows (e.g., PlasmaPy) and explore linking the C++ engine to a visualization UI via `dart:ffi`.