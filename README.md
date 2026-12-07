<p align="center">
  <img src="ui/assets/images/logo.png" alt="Neutron Slab Transport Logo" width="110" /><br/><br/>
  <strong><big>Monte Carlo Neutron Slab Transport &amp; Energy Deposition</big></strong><br/>
  C++17 1D Monte Carlo transport engine with ENDF/B-VIII.1 cross sections, C ABI (<code>dart:ffi</code>), Python validation, and a Flutter desktop dashboard.
</p>

---

## Overview

A 1D Monte Carlo neutron transport solver modeling stochastic free-path flight, `MF=3` reaction channels, `MF=4`/`MF=6` angular and correlated energy-angle distributions, `(n,2n)` secondary neutron queues, and depth-binned energy deposition across material slabs. A `C` ABI bridge (`ffi_bridge.h` / `ffi_bridge.cpp`) exposes simulations to a Flutter desktop UI (`ui/`) via `Isolate` + `dart:ffi`, while the CLI (`src/main.cpp`) and Python scripts (`viz/plot_deposit.py`) support batch runs and verification.

## Core Capabilities

- **Stochastic Transport & Channel Selection:** Samples free paths ($s = -\ln(r)/\Sigma_t$) and selects channels (`MT=2, 4, 5, 16, 51, 91, 102`) from interpolated `MF=3` cross sections ($\Sigma_i = n\sigma_i$, $1\text{ b} = 10^{-24}\text{ cm}^2$).
- **Angular & Correlated Secondary Distributions:** Samples `MF=4` (`LTT=0/1/2/3`) and `MF=6` (`LAW=1/2`) distributions projected onto 1D slab directions, with two-body kinematics and `(n,2n)` (`MT=16`) secondary queueing.
- **Tallies, Export & Desktop UI:** Tracks **Absorbed**, **Transmitted**, **Reflected**, **Spawned Secondaries**, and **Total Deposited Energy** (MeV), exports depth-binned CSVs, and runs non-blocking simulations from Flutter[cite: 1].

## Build & Run

Place `.endf` evaluations in `endf_files/` and configure defaults in `src/config.hpp` or the Flutter UI.

### 1. CLI Executable

#### Bash
```bash
mkdir -p build
g++ -std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp -o build/main
./build/main
```

#### Windows PowerShell
```powershell
mkdir build -Force
g++ -std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp -o build/main.exe
.\build\main.exe
```

### 2. Shared Library (`dart:ffi`)

#### Linux
```bash
mkdir -p build
g++ -std=c++17 -O2 -fPIC -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/libneutron_sim.so
```

#### macOS
```
g++ -std=c++17 -O2 -fPIC -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/libneutron_sim.dylib
```

#### Windows PowerShell
```
mkdir build -Force
g++ -std=c++17 -O2 -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/neutron_sim.dll
```

### 3. Flutter Dashboard

```bash
cd ui
flutter pub get
flutter run -d windows
```

## Project Structure

```text
.
├── src/
│   ├── config.hpp                  # SimulationConfig & simulation parameters
│   ├── transport.hpp               # Transport structs, enums, and declarations
│   ├── transport.cpp               # Free-path sampling, MF=4/MF=6, kinematics, (n,2n)
│   ├── io.hpp                      # ENDF MF=3/MF=4/MF=6 loaders & CSV writer declarations
│   ├── io.cpp                      # ENDF parsers, interpolation, and CSV writer
│   ├── ffi_bridge.h                # C ABI (extern "C") structs & exported functions
│   ├── ffi_bridge.cpp              # Adapts FfiSimConfig -> SimulationConfig & buffers
│   └── main.cpp                    # Standalone CLI runner & CSV export
├── viz/
│   └── plot_deposit.py             # Python plotting & validation scripts
├── ui/
│   ├── pubspec.yaml
│   └── lib/
│       ├── main.dart               # App entry point & theme wiring
│       ├── app_palette.dart        # Palette & simulation color tokens
│       ├── theme/app_theme.dart    # Material theme definition
│       ├── pages/simulation_dashboard_page.dart
│       ├── widgets/                # Config panel, results pane & pickers
│       ├── ffi/engine_ffi.dart     # DynamicLibrary & FFI bindings
│       └── models/sim_result.dart  # Dart config, tally & depth-bin models
├── endf_files/                     # Local ENDF/B-VIII.1 evaluation files (.endf, gitignored)
├── build/                          # Compiled binaries & shared libs (gitignored)
└── README.md
```

## Architecture

### System Architecture

```mermaid
flowchart LR
    ENDF["ENDF/B-VIII.1 (.endf)"] --> IO["io.hpp / io.cpp<br/>(MF=3, MF=4, MF=6)"]
    IO --> CORE["transport.hpp / transport.cpp<br/>(C++17 Monte Carlo Engine)"]
    CFG["config.hpp"] --> CORE
    CORE --> CLI["main.cpp<br/>(Batch CLI & CSV)"]
    CORE --> FFI["ffi_bridge.h / ffi_bridge.cpp<br/>(C ABI)"]
    CLI --> CSV["Depth Deposition CSV"]
    CSV --> VIZ["viz/plot_deposit.py"]
    FFI --> DART["ui/lib/ffi/engine_ffi.dart<br/>(Dart Isolate)"]
    DART --> UI["Flutter Dashboard UI"]
```

### Particle History & Slab Outcomes

```mermaid
flowchart TD
    START["Incident Neutron (E0, x = 0)"] --> PATH["Sample Free Path s = -ln(r) / Σt"]
    PATH --> BOUND{"Crosses Slab<br/>x < 0 or x > L?"}
    BOUND -- "x < 0" --> REFL["Reflected Tally"]
    BOUND -- "x > L" --> TRANS["Transmitted Tally"]
    BOUND -- "Inside [0, L]" --> COLL["Select Reaction Channel (MF=3)"]
    COLL -- "Capture / Absorption" --> ABS["Absorbed + Deposit Energy in Depth Bin"]
    COLL -- "(n,2n) MT=16" --> N2N["Queue Secondary Neutron + Scatter"]
    COLL -- "Elastic / Inelastic" --> SCAT["Sample MF=4 / MF=6 & Update E, μ"]
    SCAT --> PATH
```

## Documentation

- [Verification & Physics Validation](docs/verification.md) - Pure-absorption checks, conservation validation, and energy deposition profiles.
- [MF=4 & MF=6 Angular and Energy-Angle Distributions](docs/distributions_mf4_mf6.md) - Toggle matrix study (MF=4 × MF=6) at 2.5 MeV and 14.0 MeV with (n, 2n) secondary production analysis.
- [Runtime & Scaling Benchmarks](docs/benchmarks.md) - Compiler flags (-O0, -O2, -O3), particle scaling, 14.0 MeV high-energy comparisons, and slab thickness / atomic density sweeps.

## Screenshots

- **MT=4 Exponential Deposition:** *Depth-binned energy deposition showing exponential attenuation across slab layers.*
![MT=4 Exponential Depth Deposition](docs/screenshots/mt4-exponential-deposit.png)
- **MT=6 Mid-Slab Deposition Profile:** *Higher-energy transport with `MF=6` secondary distributions producing an internal deposition peak.*
![MT=6 Mid-Slab Energy Deposition](docs/screenshots/mt6-mid-slab-bump.png)
- **Periodic Table Nuclide Picker:** *Element and isotope selection wired to local ENDF/B-VIII.1 evaluations.*
![Periodic Table Nuclide Selector](docs/screenshots/periodic-table-picker.png)
- **Python Deposition Profile Plot:** *Binned energy deposition curve plotted from simulation CSV output via `viz/plot_deposit.py`.*
![Depth Energy Deposition Plot](docs/screenshots/plot-deposit-profile.png)

## Next Steps

- **Verification & Benchmarks:** Cross-check particle/energy conservation, attenuation lengths, two-body kinematics, and `(n,2n)` yields against analytical estimates and Python reference workflows (`viz/`).
- **2D Spatial Grid & Multi-Threading:** Extend particle position and energy deposition tallies from 1D depth bins to `(x, y)` spatial bins, and parallelize neutron histories with `std::thread` or OpenMP.
- **Linear Algebra with Eigen:** Integrate **Eigen** for matrix/vector operations where applicable as the solver and 2D spatial/analysis routines scale up.

## Longer-Term Roadmap Phases
- **Phase 1 - Physics Intuition:** Experiment nuclear cross sections ($\sigma$) and reaction math (Krane Ch. 11), Lawson criterion ($n\tau T$) and Coulomb barrier tunneling (Krane Ch. 14), and neutron detection mechanics (Krane Ch. 7).
- **Phase 2 - Computational Engine:** Model two-particle collision physics (Langanke Ch. 3), statistical reaction-rate models (Langanke Ch. 5), and Vlasov-Uehling-Uhlenbeck mean-field plasma models (Langanke Ch. 7).
- **Phase 3 - Numerical Brain:** Apply ODE integration such as Runge-Kutta and Bulirsch-Stoer (Numerical Recipes Ch. 16), pseudo-random number generation for Monte Carlo (Numerical Recipes Ch. 7), and finite-difference PDE methods for magnetohydrodynamics (Numerical Recipes Ch. 20).
- **Phase 4 - Modern Frontier:** Explore Physics-Informed Neural Networks (PINNs) for Grad-Shafranov equilibrium and plasma disruption prediction research for fusion reactors.
- **Capstone Research:** Expand the **Neutron Deposit Study** across target nuclides, energies, and slab geometries on the full HPC + Monte Carlo engine[cite: 2, 3, 5, 7].