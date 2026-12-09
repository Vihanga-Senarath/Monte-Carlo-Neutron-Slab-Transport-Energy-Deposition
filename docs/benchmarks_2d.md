# 2D Transport Benchmarks

## Configuration & Environment

* **Language & Compiler:** C++17 via `g++ -std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp`
* **Target & Geometry:** $^{56}\text{Fe}$ (`endf_files/n-026_Fe_056.endf`, `targetMassA = 55.935`, `numberDensityCm3 = 1e23` $\text{atoms/cm}^3$), fixed depth `slabThickness = 10.0` cm, swept lateral width `slabWidth` from 2.0 cm to 50.0 cm
* **Transport Physics:** Multi-channel ENDF mode (`pureAbsorptionMode = false`, `MF=4` angular distributions and `MF=6` correlated energy-angle distributions active)
* **Timing Protocol:** 1 warm-up execution followed by 3 measured runs per configuration (reporting median and minimum wall-clock time)

---

## Lateral Width Sweep at 10,000 Primaries (`-O2`)

| Beam Energy (MeV) | Lateral Width (cm) | Median Time (s) | Min Time (s) | Spawned Secondaries | Total Histories | Absorbed | Transmitted | Reflected | Leaked | Leaked (%) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 2.5 | 2.0 | 0.7953 | 0.7845 | 0 | 10,000 | 7 | 2,029 | 2,068 | 5,896 | 58.96% |
| 2.5 | 5.0 | 0.7973 | 0.7779 | 0 | 10,000 | 16 | 2,951 | 2,913 | 4,120 | 41.20% |
| 2.5 | 10.0 | 0.8047 | 0.7894 | 0 | 10,000 | 16 | 3,851 | 3,688 | 2,445 | 24.45% |
| 2.5 | 20.0 | 0.8437 | 0.8341 | 0 | 10,000 | 17 | 4,640 | 4,332 | 1,011 | 10.11% |
| 2.5 | 50.0 | 0.7803 | 0.5945 | 0 | 10,000 | 19 | 5,111 | 4,749 | 121 | 1.21% |
| 14.0 | 2.0 | 1.1523 | 1.0976 | 1,949 | 11,949 | 5 | 2,424 | 2,620 | 6,900 | 57.75% |
| 14.0 | 5.0 | 1.1543 | 1.1367 | 2,249 | 12,249 | 3 | 3,254 | 3,620 | 5,372 | 43.86% |
| 14.0 | 10.0 | 1.2789 | 1.2378 | 2,680 | 12,680 | 11 | 4,305 | 4,720 | 3,644 | 28.74% |
| 14.0 | 20.0 | 1.2942 | 1.2852 | 2,833 | 12,833 | 11 | 5,333 | 5,881 | 1,608 | 12.53% |
| 14.0 | 50.0 | 1.3425 | 1.3074 | 2,903 | 12,903 | 19 | 6,118 | 6,623 | 143 | 1.11% |

---

## Lateral Width Sweep at 100,000 Primaries (`-O2`)

| Beam Energy (MeV) | Lateral Width (cm) | Median Time (s) | Min Time (s) | Spawned Secondaries | Total Histories | Absorbed | Transmitted | Reflected | Leaked | Leaked (%) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 2.5 | 2.0 | 0.9596 | 0.9512 | 0 | 100,000 | 101 | 20,643 | 20,529 | 58,727 | 58.73% |
| 2.5 | 5.0 | 1.0110 | 1.0083 | 0 | 100,000 | 120 | 30,176 | 28,956 | 40,748 | 40.75% |
| 2.5 | 10.0 | 1.1283 | 1.0821 | 0 | 100,000 | 171 | 38,835 | 36,505 | 24,489 | 24.49% |
| 2.5 | 20.0 | 1.0974 | 1.0911 | 0 | 100,000 | 229 | 46,204 | 43,668 | 9,899 | 9.90% |
| 2.5 | 50.0 | 1.1278 | 1.1191 | 0 | 100,000 | 264 | 50,799 | 47,863 | 1,074 | 1.07% |
| 14.0 | 2.0 | 4.7058 | 4.6571 | 20,247 | 120,247 | 52 | 24,063 | 26,525 | 69,607 | 57.89% |
| 14.0 | 5.0 | 5.7687 | 5.2737 | 23,788 | 123,788 | 64 | 32,338 | 36,749 | 54,637 | 44.14% |
| 14.0 | 10.0 | 6.9972 | 6.5990 | 26,013 | 126,013 | 122 | 42,572 | 47,274 | 36,045 | 28.60% |
| 14.0 | 20.0 | 8.8923 | 8.5230 | 27,571 | 127,571 | 111 | 53,091 | 58,878 | 15,491 | 12.14% |
| 14.0 | 50.0 | 9.2448 | 8.8639 | 28,188 | 128,188 | 142 | 60,903 | 65,724 | 1,419 | 1.11% |

![2D Fe-56 Lateral Width Sweep: Exit vs. Side Leakage](screenshots/2d-width-sweep-outcomes.png)

![2D Fe-56 Runtime Scaling and Secondary Yield](screenshots/2d-runtime-secondaries.png)

---

## Key Takeaways

* **Exact 2D history conservation:** All 20 configurations satisfy $\text{Absorbed} + \text{Transmitted} + \text{Reflected} + \text{Leaked} = \text{numNeutrons} + \text{Spawned Secondaries}$.
* **Lateral confinement & 1D limit convergence:** Increasing `slabWidth` from 2.0 cm to 50.0 cm cuts lateral escape (`Leaked`) from ~58.7% down to ~1.1% at both 2.5 MeV and 14.0 MeV. At `slabWidth = 50.0` cm and 100,000 primaries, the 2D exit split (`Transmitted = 50,799`, `Reflected = 47,863` at 2.5 MeV; `Transmitted = 60,903`, `Reflected = 65,724` at 14.0 MeV) closely approaches the infinite-slab 1D reference baselines (`51,711` / `48,104` at 2.5 MeV and `61,238` / `64,439` at 14.0 MeV).
* **High-energy `(n,2n)` multiplication & track-length runtime growth:** At 14.0 MeV, wider slabs keep fast neutrons inside the target longer before side escape, increasing `MT=16` `(n,2n)` secondaries from 20,247 (`2.0 cm`) to 28,188 (`50.0 cm`) at 100,000 primaries and raising median wall-clock time from 4.7058 s to 9.2448 s.