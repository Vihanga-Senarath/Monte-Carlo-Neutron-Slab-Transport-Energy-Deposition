<p align="center">
  <img src="ui/assets/images/logo.png" alt="Neutron Slab Transport Logo" width="110" /><br/><br/>
  <strong><big>Monte Carlo Neutron Slab Transport &amp; Energy Deposition</big></strong><br/>
  C++17 1D/2D/3D Monte Carlo transport engine with ENDF/B-VIII.1 cross sections, C ABI (dart:ffi), Python plotting, and a Flutter desktop UI.
</p>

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
│   ├── distributions_mf4_mf6.md
│   ├── benchmarks.md
│   ├── benchmarks_2d.md
│   ├── benchmarks_3d.md
│   ├── benchmarks_multithreading.md
│   └── screenshots/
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

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/dashboard-3d.png" alt="3D View of Spatial Energy Deposition" width="100%" /><br/>
      <sub><b>3D View of Spatial Energy Deposition</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/export-results.png" alt="Export Simulation Results" width="100%" /><br/>
      <sub><b>Export Simulation Results</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/mt4-exponential-deposit.png" alt="MT=4 Exponential Depth Deposition" width="100%" /><br/>
      <sub><b>MT=4 Exponential Depth Deposition</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/mt6-mid-slab-bump.png" alt="MT=6 Mid-Slab Energy Deposition" width="100%" /><br/>
      <sub><b>MT=6 Mid-Slab Energy Deposition</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/periodic-table-picker.png" alt="Periodic Table Nuclide Selector" width="100%" /><br/>
      <sub><b>Periodic Table Nuclide Selector</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/dashboard-2d.png" alt="2D Spatial Energy Deposition" width="100%" /><br/>
      <sub><b>2D Spatial Energy Deposition</b></sub>
    </td>
  </tr>
</table>

## Next Steps

1. **Step 1.1 - Cross Sections ($\sigma$), Reaction Rates & Mean Free Path (Krane Ch. 11):** Derive reaction rate $R = n\phi\sigma$ and mean free path $\lambda = 1/\Sigma_t$, then run a small script or CLI comparison checking analytical attenuation against ENDF `MF=3` values across energies.
2. **Step 1.2 - Reaction Q-Values, Thresholds & Channel Competition (Krane Ch. 11):** Study exothermic vs. endothermic ($Q < 0$) reactions and threshold energies, then compare elastic (`MT=2`), capture (`MT=102`), inelastic, and `(n,2n)` (`MT=16`) behavior on light vs. heavy isotopes in `endf_files/`.
3. **Step 1.3 - Coulomb Barrier Tunneling & Fusion Reactivity (Krane Ch. 14):** Work through Coulomb barrier penetration and Gamow-peak / Maxwell-averaged reactivity $\langle \sigma v \rangle(T)$, then prototype a small calculation script comparing D-T vs. D-D reactivity curves over temperature $T$.
4. **Step 1.4 - Lawson Criterion ($n\tau T$) & Power Balance (Krane Ch. 14):** Set up plasma/reactor power balance (fusion heating vs. transport/radiation losses) and build a small Lawson / triple-product calculator to inspect ignition vs. breakeven operating points.
5. **Step 1.5 - Neutron Detection & Diagnostics Mechanics (Krane Ch. 7):** Study indirect neutron detection (moderation, capture/conversion reactions such as $^3\text{He}$, $^{10}\text{B}$, or $^6\text{Li}$, and pulse/energy signals) and map how detector response relates to flux and energy-deposition tallies.

## Roadmap Phases

- **Phase 1 - Physics Intuition:** Cross sections ($\sigma$), Lawson criterion, and neutron detection (Krane).
- **Phase 2 - Computational Engine:** Two-particle collisions, reaction rates, and Vlasov-Uehling-Uhlenbeck models (Langanke).
- **Phase 3 - Numerical Brain:** ODE integration, Monte Carlo RNG, and finite-difference PDEs (Numerical Recipes).
- **Phase 4 - Modern Frontier:** PINNs for Grad-Shafranov equilibrium and disruption prediction.
- **Capstone Research:** Expand the Neutron Deposit Study across target nuclides, energies, and geometries.