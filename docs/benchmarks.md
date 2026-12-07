# Runtime & Scaling Benchmarks

## Configuration & Environment

- **Language & Compiler:** C++17 via `g++` on Windows PowerShell (`-Isrc src/main.cpp src/transport.cpp src/io.cpp`)
- **Transport Mode:** Multi-channel ENDF mode (`pureAbsorptionMode = false`) using `endf_files/n-026_Fe_056.endf` ($^{56}\text{Fe}$, `targetMassA = 55.935`, `numberDensityCm3 = 1e23` $\text{atoms/cm}^3$, `slabThickness = 10.0 cm`, `numBins = 10`)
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
- **Fixed initialization & ENDF parsing overhead (~`0.9–1.0 s`):** Increasing `numNeutrons` from `10k` to `100k` (`10×`) adds only `~0.25 s` because parsing the $^{56}\text{Fe}$ MF=3, MF=4, and MF=6 tables occurs once per run before particle tracking begins.
- **Linear history scaling:** Moving from `100k` to `1,000k` neutrons (`+900,000` histories) adds `2.403 s` (`~2.67 µs` per history at `2.5 MeV` with zero `(n,2n)` secondaries).
- **Particle conservation:** Every run satisfies `Absorbed + Transmitted + Reflected == numNeutrons + Spawned Secondaries`.