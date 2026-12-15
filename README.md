## Overview

Monte Carlo neutron transport engine modeling free-path flight, MF=3 reaction channels, MF=4 and MF=6 angular and energy-angle distributions, (n,2n) secondary queues, and spatial energy deposition across 1D slabs, 2D (x, y) cross sections, and 3D (x, y, z) volumes, with std::thread multi-threading and live progress tracking and cancellation over dart:ffi.

## Core Capabilities

- **1D, 2D & 3D Multi-Threaded Transport:** Samples free paths ($s = -\ln(r)/\Sigma_t$) and selects MF=3 reaction channels ($\Sigma_i = n\sigma_i$, $1\text{ b} = 10^{-24}\text{ cm}^2$) across 1D depth slabs, 2D [0, slabThickness] × [0, slabWidth] geometries, and 3D volumes, parallelizing neutron histories with std::thread, per-thread std::mt19937_64 RNGs, and thread-local tallies.
- **Distributions & Kinematics:** Samples MF=4 and MF=6 distributions with direction rotation, slab projection, two-body kinematics, and (n,2n) (MT=16) secondary neutron queueing.
- **Live Progress, Cancellation & Interactive UI:** Tracks Absorbed, Transmitted, Reflected, Leaked, Spawned Secondaries, and Deposited Energy (MeV), exports CSV data, runs simulations in a background isolate via dart:ffi with atomic progress polling, elapsed time, mid-run cancellation.

## Build & Run

Place .endf files in endf_files/ and set parameters in src/config.hpp or the Flutter UI.

### CLI Executable

Linux / macOS:

```bash
mkdir -p build
g++ -std=c++17 -O2 -pthread -Isrc src/main.cpp src/transport.cpp src/io.cpp -o build/main
./build/main
```

Windows PowerShell:

```powershell
mkdir build -Force
g++ -std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp -o build/main.exe
.\build\main.exe
```

### Shared Library (dart:ffi)

Linux:

```bash
mkdir -p build
g++ -std=c++17 -O2 -pthread -fPIC -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/libneutron_sim.so
```

macOS:

```bash
mkdir -p build
g++ -std=c++17 -O2 -pthread -fPIC -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/libneutron_sim.dylib
```

Windows PowerShell:

```powershell
mkdir build -Force
g++ -std=c++17 -O2 -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/neutron_sim.dll
```

### Flutter UI

```bash
cd ui
flutter pub get
flutter run -d windows
```

## Project Structure

```text
.
├── src/
│   ├── config.hpp
│   ├── transport.hpp
│   ├── transport.cpp
│   ├── io.hpp
│   ├── io.cpp
│   ├── ffi_bridge.h
│   ├── ffi_bridge.cpp
│   └── main.cpp
├── viz/
│   └── plot_deposit.py
├── ui/
│   ├── pubspec.yaml
│   └── lib/
├── docs/
│   ├── verification.md
│   ├── verification_3d.md
   ├── distributions_mf4_mf6.md
   ├── benchmarks.md
   ├── benchmarks_2d.md
   ├── benchmarks_3d.md
   ├── benchmarks_multithreading.md
   └── screenshots/
├── endf_files/
├── build/
└── README.md
```

## Architecture

```mermaid
flowchart LR
    ENDF["ENDF/B-VIII.1 (.endf)"] --> IO["io.hpp / io.cpp<br/>(MF=3, MF=4, MF=6)"]
    IO --> CORE["transport.hpp / transport.cpp<br/>(1D/2D/3D Monte Carlo Engine)"]
    CFG["config.hpp"] --> CORE
    CORE --> CLI["main.cpp<br/>(std::thread CLI & CSV)"]
    CORE --> FFI["ffi_bridge.h / ffi_bridge.cpp<br/>(std::thread + Atomic Progress/Cancel)"]
    CLI --> VIZ["viz/plot_deposit.py"]
    FFI --> UI["Flutter UI (Isolate + Timer Poll + dart:ffi)"]
```

```mermaid
flowchart TD
    START["Incident Neutron (E0, x = 0, y = Ly/2)"] --> PATH["Sample Free Path s = -ln(r) / Σt & Advance"]
    PATH --> BOUND{"Exits Geometry Bounds?"}
    BOUND -- "x < 0" --> REFL["Reflected"]
    BOUND -- "x > Lx" --> TRANS["Transmitted"]
    BOUND -- "Outside Lateral / Z Bounds" --> LEAK["Leaked"]
    BOUND -- "Inside" --> COLL["Select MF=3 Channel"]
    COLL -- "Capture / Absorption" --> ABS["Absorbed + Deposit Energy"]
    COLL -- "(n,2n) MT=16" --> N2N["Queue Secondary + Scatter"]
    COLL -- "Elastic / Inelastic" --> SCAT["Sample MF=4 / MF=6 & Rotate Direction"]
    SCAT --> PATH
```

## Documentation

- [Verification & Physics Validation](docs/verification.md) - Conservation checks, pure-absorption tests, and 1D baseline references.
- [MF=4 & MF=6 Distributions](docs/distributions_mf4_mf6.md) - Toggle study at 2.5 MeV and 14.0 MeV with (n,2n) secondary analysis.
- [Runtime & Scaling Benchmarks](docs/benchmarks.md) - Compiler flags (-O0, -O2, -O3), particle scaling, and thickness/density sweeps.
- [2D Slab Transport Benchmarks](docs/benchmarks_2d.md) - Lateral width sweeps (2.0 cm to 50.0 cm) at 2.5 MeV and 14.0 MeV with side-leakage and runtime scaling.
- [3D Transport & Parameter Sweeps](docs/benchmarks_3d.md) - 3D lateral-size sweeps, 1–16 thread scaling, thickness/asymmetric/MF sweeps, and 3D grid resolution benchmarks.
- [Multi-Threading Benchmarks](docs/benchmarks_multithreading.md) - std::thread scaling across 1–16 threads, slab thicknesses (2.0 cm to 20.0 cm), and particle counts (100k to 1M).

## Screenshots

## Next Steps

### Phase 2 - Computational Engine (Langanke: Learn, Prototype & Improve)

1. **Step 2.1 - Two-Particle Collision Kinematics & Scattering Frames (Learn & Verify):** Review center-of-mass (CM) vs. lab-frame scattering kinematics ($E'$, $\mu_{\text{lab}}$, and $\Delta E_{\max}$) for elastic ($Q=0$) and inelastic/excitation ($Q<0$) collisions; run a small test comparing analytical CM-to-lab outputs against `src/transport.cpp` across light ($A=1, 12$) vs. heavy ($A=56, 254$) targets.
2. **Step 2.2 - Refine Collision Kinematics & Tallies in C++ (Improve Engine):** Audit and tighten scattering angle/energy updates, recoil/secondary handling, and spatial energy-deposition accounting in `src/transport.hpp`, `src/transport.cpp`, and `src/main.cpp` while keeping `src/ffi_bridge.cpp` and `ui/` compatible.
3. **Step 2.3 - Statistical & Compound-Nucleus Reaction Rates (Prototype):** Prototype a small script or helper computing channel reaction rates $R_i = n_1 n_2 \langle \sigma_i v \rangle$ or statistical exit-channel branching across competing reactions/temperatures, and compare channel weighting behavior against ENDF `MF=3` competition.
4. **Step 2.4 - Vlasov–Uehling–Uhlenbeck (VUU) Mean-Field Prototype (Prototype):** Build a standalone 1D/2D test-particle prototype tracking phase-space motion under a smooth mean-field potential/force and test-particle collision/blocking rules, checking against analytical oscillation or drift expectations before touching the core slab solver.
5. **Step 2.5 - Phase 2 Regression, Benchmarks & UI/CSV Check (Improve & Validate):** Run conservation checks, CSV/plotting checks (`viz/plot_deposit.py`), and multi-thread benchmark comparisons after Phase 2 improvements to ensure no regressions in 1D/2D/3D transport or FFI/UI workflows.

### Phase 3 - Numerical Brain (Numerical Recipes: Learn, Prototype & Improve)

1. **Step 3.1 - ODE Integration Methods (Learn & Prototype):** Study explicit Runge–Kutta (RK4/RK45) and Bulirsch–Stoer/adaptive step control for trajectory or rate equations; prototype a small solver in Python/C++ and verify convergence order against analytical solutions.
2. **Step 3.2 - RNG Quality & Statistical Convergence in C++ (Prototype & Improve Engine):** Inspect pseudo-random number quality, seeding, and variance scaling ($1/\sqrt{N}$) for Monte Carlo histories; test/improve per-thread RNG initialization and variance/error tracking in `src/transport.cpp` and `src/main.cpp`.
3. **Step 3.3 - Finite-Difference PDEs & MHD Basics (Prototype):** Prototype 1D/2D finite-difference schemes (advection/diffusion and simplified magnetohydrodynamic / flux-evolution toy models), checking stability conditions (CFL) and grid refinement behavior.
4. **Step 3.4 - Numerical Diagnostics & CSV/UI Inspection (Improve Tooling):** Add clean diagnostic metrics or plotting/comparison helpers in `viz/` and verify `src/ffi_bridge.cpp` / `ui/` stays responsive and accurate with updated numerical routines.

### Phase 4 - Modern Frontier (PINNs & Disruption Prediction: Learn, Prototype & Improve)

1. **Step 4.1 - Physics-Informed Neural Networks (PINNs) for Grad–Shafranov Equilibrium (Learn & Prototype):** Understand the Grad–Shafranov equilibrium equation and residual loss formulations; build a lightweight Python prototype fitting a simple equilibrium profile and checking PDE residual error.
2. **Step 4.2 - Plasma Disruption Prediction Concepts (Learn & Prototype):** Review key disruption precursors, operational regimes, and classification/time-series modeling ideas from fusion literature; prototype a small baseline experiment or feature/evaluation script on synthetic/benchmark traces.
3. **Step 4.3 - Experiment Tracking & Visualization Integration (Improve Workflow):** Organize reproducible scripts/configs and summary visualizations in `viz/` or `docs/` so Phase 4 experiments are easy to rerun and inspect alongside your simulation notes.

### Capstone Research - Neutron Deposit Study (Learn, Design & Improve)

1. **Step C.1 - Sweep Matrix Design (Design):** Define a structured sweep across target nuclides in `endf_files/` (light, structural, and heavy isotopes), incident energies, slab/volume dimensions, and 1D/2D/3D grid settings.
2. **Step C.2 - Batch Execution & Data Collection (Improve & Run):** Run systematic simulations via CLI/scripts, verify conservation and `MT=16` secondary accounting on every run, and archive summary/profile outputs cleanly.
3. **Step C.3 - Comparative Analysis & Plots (Analyze & Visualize):** Compare spatial energy deposition profiles, peak deposition depths, leakage/transmission/absorption fractions, and runtime scaling across regimes using `viz/plot_deposit.py` and analysis scripts.
4. **Step C.4 - Final Documentation & Summary (Document):** Consolidate key findings, limitations, and plots into `docs/` and update `README.md` with final capstone takeaways.
