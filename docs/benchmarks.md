# Runtime & Scaling Benchmarks

## Configuration & Environment

- **Language & Compiler:** C++17 via `g++` on Windows PowerShell (`-Isrc src/main.cpp src/transport.cpp src/io.cpp`)
- **Transport Mode:** Multi-channel ENDF mode (`pureAbsorptionMode = false`) using `endf_files/n-026_Fe_056.endf` ($^{56}\text{Fe}$, `targetMassA = 55.935`, `numberDensityCm3 = 1e23` $\text{atoms/cm}^3$, `slabThickness = 10.0 cm`, `numBins = 10`, `maxSecondaryNeutrons = 2000000`)
- **Loaded ENDF Channels:**
  - **MF=3:** `MT=2` (`15151` pts), `MT=4` (`14965` pts), `MT=5` (`60` pts), `MT=16` (`44` pts), `MT=51` (`2768` pts), `MT=91` (`81` pts), `MT=102` (`15151` pts)
  - **MF=4 angular channels:** `2`
  - **MF=6 energy-angle channels:** `3`

## Compiler Optimization Flags (`100,000` Neutrons, `2.5 MeV`)

Wall-clock execution measured with PowerShell `Measure-Command`:

| Optimization Flag | Wall-Clock Time | Speedup vs. `-O0` |
| :--- | :--- | :--- |
| `-O0` | `2.997 s` (`2996.9 ms`) | `1.00×` (baseline) |
| `-O2` | `1.144 s` (`1144.4 ms`) | `~2.62×` |
| `-O3` | `1.142 s` (`1141.9 ms`) | `~2.62×` |

- Enabling `-O2` yields a `~2.62×` speedup over `-O0` (`~1.85 s` saved).
- `-O2` and `-O3` perform nearly identically (`~2.5 ms` difference), indicating execution time is not limited by loop auto-vectorization alone.

## Particle Count Scaling (`-O2`, `2.5 MeV` on $^{56}\text{Fe}$)

| Primary Neutrons (`numNeutrons`) | Wall-Clock Time | Absorbed | Transmitted | Reflected | Spawned Secondaries |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `10,000` | `1.014 s` (`1013.8 ms`) | `12` | `5,176` | `4,812` | `0` |
| `100,000` | `1.262 s` (`1262.2 ms`) | `185` | `51,711` | `48,104` | `0` |
| `1,000,000` | `3.665 s` (`3664.7 ms`) | `1,650` | `521,052` | `477,298` | `0` |

### Scaling Takeaways

- **Fixed initialization & ENDF parsing overhead (~`0.9-1.0 s`):** Increasing `numNeutrons` from `10k` to `100k` (`10×`) adds only `~0.25 s` because parsing the $^{56}\text{Fe}$ MF=3, MF=4, and MF=6 tables occurs once per run before particle tracking begins.
- **Linear history scaling:** Moving from `100k` to `1,000k` neutrons (`+900,000` histories) adds `2.403 s` (`~2.67 µs` per history at `2.5 MeV` with zero `(n,2n)` secondaries).
- **Particle conservation:** Every run satisfies `Absorbed + Transmitted + Reflected == numNeutrons + Spawned Secondaries`.

## High-Energy Secondary Production (`14.0 MeV` on $^{56}\text{Fe}$, `100,000` Primaries, `-O2`)

At `14.0 MeV` (`1.4e+07 eV`, $\sigma_s = 1.1777\text{ b}$, $\Sigma_s = 0.11777\text{ cm}^{-1}$), incident energy exceeds the $^{56}\text{Fe}$ `(n,2n)` threshold (`MT=16`), opening neutron multiplication and `MF=6` energy-angle sampling:

| Metric | `2.5 MeV` (`100k` Primaries, `-O2`) | `14.0 MeV` (`100k` Primaries, `-O2`) |
| :--- | :--- | :--- |
| **Wall-Clock Time** | `1.262 s` (`1262.2 ms`) | `5.811 s` (`5810.6 ms`) |
| **$\sigma_s$ / $\Sigma_s$ at Initial $E$** | `2.0523 b` / `0.20523 cm^-1` | `1.1777 b` / `0.11777 cm^-1` |
| **Spawned Secondaries** | `0` | `25,764` |
| **Total Processed Histories** | `100,000` | `125,764` |
| **Absorbed Count** | `185` | `87` |
| **Transmitted Count** | `51,711` | `61,238` |
| **Reflected Count** | `48,104` | `64,439` |
| **Total Bin Energy (`energy_mev` sum)** | — | `879.2206 MeV` |

### High-Energy Takeaways

- **Increased runtime (`5.811 s` vs. `1.262 s`):** Spawning `25,764` secondary neutrons raises total tracked histories to `125,764` and activates higher-energy channels (`MT=16`, `MT=51`, `MT=91`, `MT=4`, and `MF=6` energy-angle sampling).
- **Exact history conservation:** `87 (Absorbed) + 61,238 (Transmitted) + 64,439 (Reflected) = 125,764`, matching `100,000` initial neutrons + `25,764` spawned secondaries.
- **Modest local absorption deposit (`879.2206 MeV`):** Because only `87` neutrons are absorbed within the `10.0 cm` slab while most escape via transmission (`61,238`) or reflection (`64,439`), total energy tallied across all `10` depth bins is `879.2206 MeV`.

# Benchmarks & Scaling

## Slab Thickness Sweep (2.0 cm - 20.0 cm, `-O2`)

| Slab Thickness (cm) | Wall-Clock Time (s) | Spawned Secondaries | Absorbed | Transmitted | Reflected | Total Deposited (MeV) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 2.0 | 1.471 | 0 | 36 | 84,056 | 15,908 | 85.5707 |
| 5.0 | 1.099 | 0 | 74 | 67,997 | 31,929 | 164.6690 |
| 10.0 | 1.153 | 0 | 173 | 52,186 | 47,641 | 351.3376 |
| 20.0 | 1.296 | 0 | 293 | 37,341 | 62,366 | 544.5680 |

![Exit Counts and Deposited Energy Across Slab Thicknesses](screenshots/thickness-sweep.png)