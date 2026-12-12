<p align="center">
  <img src="ui/assets/images/logo.png" alt="Neutron Slab Transport Logo" width="110" /><br/><br/>
  <strong><big>Monte Carlo Neutron Slab Transport &amp; Energy Deposition</big></strong><br/>
  C++17 1D/2D Monte Carlo transport engine with ENDF/B-VIII.1 cross sections, C ABI (dart:ffi), Python plotting, and a Flutter desktop UI.
</p>

## Overview

Monte Carlo neutron transport engine modeling free-path flight, MF=3 reaction channels, MF=4/MF=6 angular and energy-angle distributions, (n,2n) secondary queues, and spatial energy deposition across 1D slabs and 2D (x, y) cross sections, with `std::thread` multi-threading across neutron histories.

## Core Capabilities

- **1D & 2D Multi-Threaded Transport:** Samples free paths ($s = -\ln(r)/\Sigma_t$) and selects MF=3 channels ($\Sigma_i = n\sigma_i$, $1\text{ b} = 10^{-24}\text{ cm}^2$) across 1D depth slabs or 2D [0, slabThickness] × [0, slabWidth] geometries, parallelizing neutron histories with `std::thread`, per-thread RNGs, and thread-local tallies.
- **Distributions & Kinematics:** Samples MF=4 and MF=6 distributions with 2D direction rotation (rotateDirection2D), 1D slab projection, two-body kinematics, and (n,2n) (MT=16) secondary neutron queueing.
- **Tallies, Export & UI:** Tracks Absorbed, Transmitted, Reflected, Leaked, Spawned Secondaries, and Deposited Energy (MeV), writes 1D/2D CSV outputs, and runs simulations via dart:ffi in a Flutter desktop UI.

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
g++ -std=c++17 -O2 -fPIC -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/libneutron_sim.so
```

macOS:
```bash
mkdir -p build
g++ -std=c++17 -O2 -fPIC -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/libneutron_sim.dylib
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
│   ├── distributions_mf4_mf6.md
│   ├── benchmarks.md
│   ├── benchmarks_2d.md
│   └── screenshots/
├── endf_files/
├── build/
└── README.md
```

## Architecture

```mermaid
flowchart LR
    ENDF["ENDF/B-VIII.1 (.endf)"] --> IO["io.hpp / io.cpp<br/>(MF=3, MF=4, MF=6)"]
    IO --> CORE["transport.hpp / transport.cpp<br/>(1D/2D Monte Carlo Engine)"]
    CFG["config.hpp"] --> CORE
    CORE --> CLI["main.cpp<br/>(std::thread CLI & 1D/2D CSV)"]
    CORE --> FFI["ffi_bridge.h / ffi_bridge.cpp"]
    CLI --> VIZ["viz/plot_deposit.py"]
    FFI --> UI["Flutter UI (Isolate + dart:ffi)"]
```

```mermaid
flowchart TD
    START["Incident Neutron (E0, x = 0, y = Ly/2)"] --> PATH["Sample s = -ln(r) / Σt & Advance (x, y)"]
    PATH --> BOUND{"Exits [0, Lx] × [0, Ly]?"}
    BOUND -- "x < 0" --> REFL["Reflected"]
    BOUND -- "x > Lx" --> TRANS["Transmitted"]
    BOUND -- "y < 0 or y > Ly" --> LEAK["Leaked"]
    BOUND -- "Inside" --> COLL["Select MF=3 Channel"]
    COLL -- "Capture / Absorption" --> ABS["Absorbed + Deposit Energy"]
    COLL -- "(n,2n) MT=16" --> N2N["Queue Secondary + Scatter"]
    COLL -- "Elastic / Inelastic" --> SCAT["Sample MF=4 / MF=6 & Rotate (ux, uy)"]
    SCAT --> PATH
```

## Documentation

- [Verification & Physics Validation](docs/verification.md) - Conservation checks, pure-absorption tests, and 1D baseline references.
- [MF=4 & MF=6 Distributions](docs/distributions_mf4_mf6.md) - Toggle study at 2.5 MeV and 14.0 MeV with (n,2n) secondary analysis.
- [Runtime & Scaling Benchmarks](docs/benchmarks.md) - Compiler flags (-O0, -O2, -O3), particle scaling, and thickness sweeps.
- [2D Slab Transport Benchmarks](docs/benchmarks_2d.md) - Lateral width sweeps (2.0 cm to 50.0 cm) at 2.5 MeV and 14.0 MeV with side-leakage and runtime scaling.
- [3D Transport & Parameter Sweeps](docs/benchmarks_3d.md) - 3D lateral-size sweeps, 1–16 thread scaling, thickness/asymmetric/MF sweeps, and 3D grid resolution benchmarks.
- [Multi-Threading Benchmarks](docs/benchmarks_multithreading.md) - std::thread scaling across 1–16 threads, slab thicknesses (2.0 cm to 20.0 cm), and particle counts (100k to 1M).

## Screenshots

- ![MT=4 Exponential Depth Deposition](docs/screenshots/mt4-exponential-deposit.png)
- ![MT=6 Mid-Slab Energy Deposition](docs/screenshots/mt6-mid-slab-bump.png)
- ![Periodic Table Nuclide Selector](docs/screenshots/periodic-table-picker.png)
- ![2D Spatial Energy Deposition](docs/screenshots/dashboard-2d.png)

## Next Steps

- **Flutter/Dart FFI & 3D Visualization:** Wire 3D geometry/grid inputs, side-leakage tallies, and 3D slice/grid views through the C ABI bridge (`ffi_bridge.h/cpp`) into the Flutter UI (`ui/`).
- **Linear Algebra with Eigen:** Use Eigen where matrix, vector, or coordinate-transformation operations fit.

## Roadmap Phases

- **Phase 1 - Physics Intuition:** Cross sections ($\sigma$), Lawson criterion, and neutron detection (Krane).
- **Phase 2 - Computational Engine:** Two-particle collisions, reaction rates, and Vlasov-Uehling-Uhlenbeck models (Langanke).
- **Phase 3 - Numerical Brain:** ODE integration, Monte Carlo RNG, and finite-difference PDEs (Numerical Recipes).
- **Phase 4 - Modern Frontier:** PINNs for Grad-Shafranov equilibrium and disruption prediction.
- **Capstone Research:** Expand the Neutron Deposit Study across nuclides, energies, and geometries.