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
├── main.cpp            # Simulation setup, channel loading, history loop, outcome tallies, and CSV output
├── plot_deposit.py     # Plots energy deposition across depth bins from the output CSV
└── endf_files/         # Local ENDF/B-VIII.1 Neutron Reaction Sublibrary
```

## What This Prototype Models

- **Exponential Free-Path Sampling (`sampleFreePath`)**: Draws step lengths $s = -\ln(r) / \Sigma_t$ with $r \in (0.0, 1.0]$ using `std::mt19937_64` and a uniform real distribution.
- **Collision Branching (`handleCollision`)**: Evaluates absorption vs. scattering at each collision inside the slab using probability $P_a = \Sigma_a / \Sigma_t$.
- **1D Boundary & Scatter Stepping (`stepNeutron`)**: Advances neutron position along `direction` (`+1` or `-1`), checks front (`x < 0.0` $\rightarrow$ `Reflected`) and back (`x > slabThickness` $\rightarrow$ `Transmitted`) boundaries, and reverses `direction` on scatter.
- **Dynamic Energy-Dependent Transport & Elastic Kinematics (`transport.cpp`)**: Evaluates $\Sigma_s(E)$ from `MT=2` (elastic scatter) and $\Sigma_a(E)$ from `MT=102` (radiative capture) at each step from `neutronEnergy`, setting $\Sigma_t(E) = \Sigma_s(E) + \Sigma_a(E)$ and updating energy on scatter via isotropic center-of-mass elastic kinematics over $[\alpha E, E]$ with $\alpha = \left(\frac{A - 1}{A + 1}\right)^2$.
- **ENDF/B-VIII.1 Multi-Channel `MF=3` Lookup & Unit Conversion (`io.cpp`, `main.cpp`)**: Uses `loadEndfMf3Channels` to parse `(E [eV], sigma [b])` tables per `MT` channel via `TAB1` (`NR` and `NP`) records, linearly interpolates $\sigma(E)$ with `interpolateSigmaBarns`, converts barns to $\text{cm}^2$ ($1\text{ b} = 10^{-24}\text{ cm}^2$), and computes macroscopic cross sections $\Sigma = n\sigma$ using `numberDensityCm3`.
- **History Loop & Spatial Tallies (`main`)**: Simulates `numNeutrons` histories with live `neutronEnergy`, tallies outcome counts, and accumulates current `neutronEnergy` into `numBins` depth bins upon absorption.

## Input Data Requirement

Place your extracted ENDF/B-VIII.1 neutron evaluation files inside `endf_files/` (for example, `endf_files/n-006_C_012.endf`, `endf_files/n-001_H_001.endf`, or `endf_files/n-026_Fe_056.endf`) and set `endfFilePath` and `targetMassA` in `SimulationConfig` (`config.hpp`) to match the selected isotope. Keep large `.endf` libraries out of version control (e.g., via `.gitignore`) if appropriate for your workflow.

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

This prototype establishes a 1D multi-channel neutron slab transport baseline toward the **Neutron Deposit Study** capstone and broader computational nuclear physics goals:

- **Additional Reaction Channels & Distributions**: Support extra `MT` reaction channels (such as inelastic scattering or $(n, 2n)$) and secondary angle/energy distributions from `MF=4`/`MF=6`.
- **2D Spatial Grid**: Extend particle state to `(x, y)` and tally deposited energy across 2D bins.
- **Performance & HPC**: Parallelize histories with `std::thread` or OpenMP and use Eigen for matrix/tensor math.
- **Validation & UI Integration**: Validate results against reference models/Python workflows (e.g., PlasmaPy) and explore linking the C++ engine to a visualization UI via `dart:ffi`.