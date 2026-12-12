# Multi-Threading Scaling Benchmarks

## Setup

- **Build:** C++17 via MinGW-W64 `g++` (`-std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp`) on Windows PowerShell.

- **Parallel Model:** `std::thread` workers (`chooseThreadCount`) with per-thread `std::mt19937_64` RNGs, local secondary queues, and per-thread tallies merged after `join()`.

- **Harness:** `scripts/benchmark_mt_matrix.py` (`--runs 2`, discarding run 1 as warm-up), `scripts/plot_mt_benchmarks.py`, and 3D sweep harness (`3d_lateral.py` / `plot_3d_benchmarks.py`).

- **Baseline:** $^{56}\text{Fe}$ (`endf_files/n-026_Fe_056.endf`, $A = 55.935$), density = $10^{23}\text{ atoms/cm}^3$, multi-channel ENDF transport, max secondaries = $2{,}000{,}000$.

## Thread Scaling ($N = 500{,}000$, $L = 10.0\text{ cm}$)

| Threads | Transport (ms) | Wall Time (ms) | Speedup (T1/Tp) | 
| ----- | ----- | ----- | ----- | 
| 1 | 1475.450 | 2338.158 | 1.00x | 
| 2 | 712.632 | 1485.008 | 2.07x | 
| 4 | 353.474 | 1134.109 | 4.17x | 
| 8 | 234.496 | 994.854 | 6.29x | 
| 16 | 168.499 | 962.909 | 8.76x | 

![Thread Scaling and Speedup](screenshots/mt_thread_scaling.png)

- Transport scales strongly up to 4 threads (4.17x) and reaches 8.76x at 16 threads.

- Serial ENDF loading and CSV output keep wall-clock speedup lower (2.43x at 16 threads).

## Slab Thickness Scaling ($N = 500{,}000$, 1 vs. 16 Threads)

| Thickness (cm) | 1T Transport (ms) | 1T Wall (ms) | 16T Transport (ms) | 16T Wall (ms) | Speedup | 
| ----- | ----- | ----- | ----- | ----- | ----- | 
| 2.0 | 429.702 | 1192.188 | 68.886 | 837.265 | 6.24x | 
| 5.0 | 942.085 | 1704.171 | 115.017 | 884.005 | 8.19x | 
| 10.0 | 1452.460 | 2233.724 | 166.401 | 933.404 | 8.73x | 
| 20.0 | 1791.360 | 2563.689 | 212.834 | 964.794 | 8.42x | 

![Slab Thickness Scaling](screenshots/mt_thickness_scaling.png)

- Thicker slabs increase collision counts and single-thread transport time (429.7 ms to 1791.4 ms), while 16 threads stays within 68.9–212.8 ms.

## Neutron Count Scaling ($L = 10.0\text{ cm}$, 1 vs. 16 Threads)

| Neutrons | 1T Transport (ms) | 1T Wall (ms) | 16T Transport (ms) | 16T Wall (ms) | Speedup | 
| ----- | ----- | ----- | ----- | ----- | ----- | 
| 100,000 | 297.880 | 1067.539 | 57.775 | 838.350 | 5.16x | 
| 1,000,000 | 2896.110 | 3661.043 | 332.649 | 1097.128 | 8.71x | 

![Neutron Count Scaling](screenshots/mt_neutrons_scaling.png)

- Larger particle counts amortize startup and I/O overhead, yielding 8.71x transport speedup and 3.34x wall-clock speedup at 1,000,000 neutrons.

## 3D Lateral Size Sweep ($N = 100{,}000$, $L_x = 10.0\text{ cm}$, 16 Threads)

| Energy (MeV) | $L_y = L_z$ (cm) | Leaked Neutrons | Transport Time (ms) |
| ----- | ----- | ----- | ----- |
| 2.5 | 4.0 | 56,322 | 25.60 |
| 2.5 | 10.0 | 32,564 | 41.40 |
| 2.5 | 20.0 | 13,396 | 58.23 |
| 2.5 | 50.0 | 1,304 | 62.02 |
| 14.0 | 4.0 | 70,646 | 790.83 |
| 14.0 | 10.0 | 48,488 | 1029.01 |
| 14.0 | 20.0 | 22,847 | 1228.81 |
| 14.0 | 50.0 | 2,046 | 1294.73 |

- Widening $L_y = L_z$ from 4.0 cm to 50.0 cm cuts side leakage sharply at both 2.5 MeV (56,322 to 1,304) and 14.0 MeV (70,646 to 2,046).
- Higher incident energy (14.0 MeV) increases both side leakage and transport time (790.83–1294.73 ms vs. 25.60–62.02 ms at 2.5 MeV) due to multi-channel reactions and secondary neutrons.

## 3D Multi-Threading Scaling ($N = 500{,}000$, $L_x = 10.0\text{ cm}$, $L_y = L_z = 20.0\text{ cm}$, $14.0\text{ MeV}$)

| Threads | Transport Time (ms) | Wall Time (ms) | Spawned Secondaries | Speedup (T1/Tp) |
| ----- | ----- | ----- | ----- | ----- |
| 1 | 31198.90 | 32003.33 | 145,122 | 1.00x |
| 2 | 18775.20 | 19573.36 | 145,096 | 1.66x |
| 4 | 16890.60 | 17742.21 | 145,135 | 1.85x |
| 8 | 14641.30 | 15599.88 | 145,440 | 2.13x |
| 16 | 18615.30 | 19897.51 | 145,427 | 1.68x |

![Lateral Sweep 3D](screenshots/lateral_sweep_3d.png)
![Thread Scaling 3D](screenshots/thread_scaling_3d.png)

- In this 3D 14.0 MeV workload (~145k secondaries), transport time improves from 31,198.90 ms (1 thread) to 14,641.30 ms (8 threads, 2.13x speedup), then rises to 18,615.30 ms at 16 threads.