# Monte Carlo Neutron Slab Transport & Energy Deposition

A C++17 1D Monte Carlo neutron slab transport simulation tracking particle outcomes (**Absorbed**, **Transmitted**, **Reflected**), `(n,2n)` secondary neutrons, and depth-binned energy deposition.

## Project Structure

```text
.
├── config.hpp       # Simulation parameters (`SimulationConfig`)
├── transport.hpp    # Transport structs, enums, and function declarations
├── transport.cpp    # Free-path sampling, channel selection, `MF=4`/`MF=6` sampling, kinematics, and `(n,2n)` spawning
├── io.hpp           # CSV export, ENDF `MF=3`/`MF=4`/`MF=6` types/loaders, and interpolation declarations
├── io.cpp           # ENDF/B-VIII.1 `MF=3`/`MF=4`/`MF=6` parsers, `interpolateSigmaBarns`, and CSV writer
├── main.cpp         # Setup, data loading, history/secondary queue loop, tallies, and CSV export
├── plot_deposit.py  # Plots depth-binned energy deposition from the output CSV
└── endf_files/      # ENDF/B-VIII.1 neutron evaluation files (`.endf`)
```

## Core Features

- **Free-path & channel sampling**: Samples path lengths $s = -\ln(r) / \Sigma_t$ and selects reaction channels (`MT=2`, `4`, `5`, `16`, `51`, `91`, `102`) proportionally to $\Sigma_i(E) = n\sigma_i(E)$ using interpolated `MF=3` cross sections ($1\text{ b} = 10^{-24}\text{ cm}^2$).
- **Angular & correlated distributions**: Samples `MF=4` angular distributions (`LTT=0/1/2/3`) and `MF=6` secondary energy-angle distributions (`LAW=1/2`), projecting scattering cosines into 1D slab directions.
- **Two-body kinematics & `(n,2n)` secondaries**: Applies center-of-mass two-body kinematics (including inelastic excitation $\Delta E$) and queues secondary neutrons from `(n,2n)` (`MT=16`) up to `maxSecondaryNeutrons`.
- **Tallies & CSV output**: Tracks **Absorbed**, **Transmitted**, **Reflected**, and **Spawned Secondaries**, and writes binned energy deposition to `outputCsv`.

## Setup & Run

Place target `.endf` evaluations in `endf_files/` and set `endfFilePath`, `neutronEnergy`, and `targetMassA` in `config.hpp`.

```bash
g++ -std=c++17 -O2 main.cpp transport.cpp io.cpp -o main
./main
```

On Windows PowerShell:

```powershell
g++ -std=c++17 -O2 main.cpp transport.cpp io.cpp -o main; .\main
```

## Next Steps

- **2D Spatial Grid**: Extend particle state to `(x, y)` and tally deposited energy across 2D spatial bins.
- **Performance & HPC**: Parallelize histories with `std::thread` or OpenMP and accelerate linear algebra with Eigen.
- **Validation & UI Integration**: Validate results against reference models/Python workflows (e.g., PlasmaPy) and link the C++ engine to a visualization UI via `dart:ffi`.