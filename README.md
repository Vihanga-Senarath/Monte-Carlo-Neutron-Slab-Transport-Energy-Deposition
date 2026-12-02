# Monte Carlo Neutron Slab Transport & Energy Deposition

A C++17 1D Monte Carlo neutron slab transport simulation tracking particle outcomes (**Absorbed**, **Transmitted**, **Reflected**), `(n,2n)` secondary neutrons, and depth-binned energy deposition, with a C ABI bridge (`dart:ffi`) for Flutter UI integration.

## Project Structure

```text
.
├── src/
│   ├── config.hpp          # SimulationConfig & simulation parameters
│   ├── transport.hpp       # Transport structs, enums, and declarations
│   ├── transport.cpp       # Free-path sampling, MF=4/MF=6, kinematics, (n,2n)
│   ├── io.hpp              # ENDF MF=3/MF=4/MF=6 loaders & CSV writer declarations
│   ├── io.cpp              # ENDF parsers, interpolation, and CSV writer
│   ├── ffi_bridge.h        # C ABI (extern "C") structs & exported functions for dart:ffi
│   ├── ffi_bridge.cpp      # Adapts FfiSimConfig -> SimulationConfig & fills output buffers
│   └── main.cpp            # CLI entry point (still works independently for batch/CSV runs)
├── viz/
│   └── plot_deposit.py     # Python plotting & validation/comparison scripts
├── ui/                     # Flutter application (Dart/Flutter UI & FFI bindings)
│   ├── pubspec.yaml
│   └── lib/
│       ├── main.dart       # App entry point & dashboard layout
│       ├── ffi/
│       │   └── engine_ffi.dart # DynamicLibrary loading, FFI structs & bindings
│       ├── models/
│       │   └── sim_result.dart # Dart models for config, tallies & depth bins
│       └── widgets/
│           ├── config_panel.dart
│           ├── tally_cards.dart
│           └── deposit_chart.dart
├── endf_files/             # ENDF/B-VIII.1 evaluation files (.endf)
├── build/                  # Compiled CLI binary & shared library (.dll / .so / .dylib)
└── README.md
```

## Core Features

- **Free-path & channel sampling**: Samples path lengths $s = -\ln(r) / \Sigma_t$ and selects reaction channels (`MT=2`, `4`, `5`, `16`, `51`, `91`, `102`) proportionally to $\Sigma_i(E) = n\sigma_i(E)$ using interpolated `MF=3` cross sections ($1\text{ b} = 10^{-24}\text{ cm}^2$).
- **Angular & correlated distributions**: Samples `MF=4` angular distributions (`LTT=0/1/2/3`) and `MF=6` secondary energy-angle distributions (`LAW=1/2`), projecting scattering cosines into 1D slab directions.
- **Two-body kinematics & `(n,2n)` secondaries**: Applies center-of-mass two-body kinematics (including inelastic excitation $\Delta E$) and queues secondary neutrons from `(n,2n)` (`MT=16`) up to `maxSecondaryNeutrons`.
- **Tallies, CSV output & C ABI bridge**: Tracks **Absorbed**, **Transmitted**, **Reflected**, and **Spawned Secondaries**, writes binned energy deposition to `outputCsv`, and exposes `run_slab_simulation` via `ffi_bridge.h` / `ffi_bridge.cpp` for `dart:ffi`.

## Setup & Run

Place target `.endf` evaluations in `endf_files/` and set `endfFilePath`, `neutronEnergy`, and `targetMassA` in `src/config.hpp`.

### 1. CLI Executable

Linux / macOS:

```bash
mkdir -p build
g++ -std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp -o build/main
./build/main
```

Windows PowerShell:

```powershell
mkdir build -Force
g++ -std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp -o build/main.exe; .\build\main.exe
```

### 2. Shared Library (`dart:ffi` for `ui/`)

Windows PowerShell:

```powershell
mkdir build -Force
g++ -std=c++17 -O2 -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/neutron_sim.dll
```

Linux / macOS (use `.dylib` on macOS):

```bash
mkdir -p build
g++ -std=c++17 -O2 -fPIC -shared -Isrc src/ffi_bridge.cpp src/transport.cpp src/io.cpp -o build/libneutron_sim.so
```

## Next Steps

- **Flutter UI Integration (`ui/`)**: Bind `run_slab_simulation` in `ui/lib/ffi/engine_ffi.dart`, execute runs off the UI thread via `Isolate`, and render tallies and depth-bin plots.
- **Validation**: Verify tallies, attenuation, kinematics, and `(n,2n)` accounting against analytical checks and Python reference workflows (`viz/`).
- **2D Spatial Grid & HPC**: Extend particle state to `(x, y)` spatial bins, parallelize histories with `std::thread` or OpenMP, and accelerate linear algebra with Eigen.