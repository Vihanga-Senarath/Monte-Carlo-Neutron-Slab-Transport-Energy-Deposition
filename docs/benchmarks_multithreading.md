# Multi-Threading Scaling Benchmarks

## Setup

* **Build:** C++17 via MinGW-W64 `g++` (`-std=c++17 -O2 -Isrc src/main.cpp src/transport.cpp src/io.cpp`) on Windows PowerShell.

* **Parallel Model:** `std::thread` workers (`chooseThreadCount`) with per-thread `std::mt19937_64` RNGs, local secondary queues, and per-thread tallies merged after `join()`.

* **Harness:** `scripts/benchmark_mt_matrix.py` (`--runs 2`, discarding run 1 as warm-up) and `scripts/plot_mt_benchmarks.py`.

* **Baseline:** $^{56}\text{Fe}$ (`endf_files/n-026_Fe_056.endf`, A = 55.935), density = 1e23 atoms/cm³, multi-channel ENDF transport, max secondaries = 2,000,000.

## Thread Scaling (N = 500,000, L = 10.0 cm)

| Threads | Transport (ms) | Wall Time (ms) | Speedup (T1/Tp) | 
| ----- | ----- | ----- | ----- | 
| 1 | 1475.450 | 2338.158 | 1.00x | 
| 2 | 712.632 | 1485.008 | 2.07x | 
| 4 | 353.474 | 1134.109 | 4.17x | 
| 8 | 234.496 | 994.854 | 6.29x | 
| 16 | 168.499 | 962.909 | 8.76x | 

![Thread Scaling and Speedup](screenshots/mt_thread_scaling.png)

* Transport scales strongly up to 4 threads (4.17x) and reaches 8.76x at 16 threads.

* Serial ENDF loading and CSV output keep wall-clock speedup lower (2.43x at 16 threads).

## Slab Thickness Scaling (N = 500,000, 1 vs. 16 Threads)

| Thickness (cm) | 1T Transport (ms) | 1T Wall (ms) | 16T Transport (ms) | 16T Wall (ms) | Speedup | 
| ----- | ----- | ----- | ----- | ----- | ----- | 
| 2.0 | 429.702 | 1192.188 | 68.886 | 837.265 | 6.24x | 
| 5.0 | 942.085 | 1704.171 | 115.017 | 884.005 | 8.19x | 
| 10.0 | 1452.460 | 2233.724 | 166.401 | 933.404 | 8.73x | 
| 20.0 | 1791.360 | 2563.689 | 212.834 | 964.794 | 8.42x | 

![Slab Thickness Scaling](screenshots/mt_thickness_scaling.png)

* Thicker slabs increase collision counts and single-thread transport time (429.7 ms to 1791.4 ms), while 16 threads stays within 68.9–212.8 ms.

## Neutron Count Scaling (L = 10.0 cm, 1 vs. 16 Threads)

| Neutrons | 1T Transport (ms) | 1T Wall (ms) | 16T Transport (ms) | 16T Wall (ms) | Speedup | 
| ----- | ----- | ----- | ----- | ----- | ----- | 
| 100,000 | 297.880 | 1067.539 | 57.775 | 838.350 | 5.16x | 
| 1,000,000 | 2896.110 | 3661.043 | 332.649 | 1097.128 | 8.71x | 

![Neutron Count Scaling](screenshots/mt_neutrons_scaling.png)

* Larger particle counts amortize startup and I/O overhead, yielding 8.71x transport speedup and 3.34x wall-clock speedup at 1,000,000 neutrons.