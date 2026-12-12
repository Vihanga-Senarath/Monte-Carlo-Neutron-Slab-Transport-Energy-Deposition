# 3D Neutron Slab Transport Benchmarks

## Setup & Environment

* Build: C++17 via g++ (-std=c++17 -O2 -Isrc) on $^{56}\text{Fe}$ (endf_files/n-026_Fe_056.endf, A = 55.935, density = $10^{23}\text{ atoms/cm}^3$).

* Geometry & Tallies: 3D volume $[0, L_x] \times [0, L_y] \times [0, L_z]$ with 3D unit direction vectors, y/z side leakage, (n, 2n) secondary stacks, and `numBinsX * numBinsY * numBinsZ` energy grids.

* CSV Outputs: build/bench_3d_lateral.csv, build/bench_3d_threads.csv, build/sweep_3d_thickness.csv, build/sweep_3d_asymmetric.csv, build/sweep_3d_energy_mf.csv, and build/sweep_3d_grid_bins.csv.

## 3D Lateral Size Sweep (N = 100,000, L_x = 10.0 cm, 16 Threads)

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

![3D Lateral Size Sweep](screenshots/lateral_sweep_3d.png)

* Widening $L_y = L_z$ from 4.0 cm to 50.0 cm sharply lowers side leakage across all four lateral faces at both 2.5 MeV and 14.0 MeV.

* 14.0 MeV runs take longer and leak more than 2.5 MeV runs due to higher-energy multi-channel interactions and spawned (n, 2n) secondaries.

## 3D Multi-Threading Scaling (N = 500,000, L_x = 10.0 cm, L_y = L_z = 20.0 cm, 14.0 MeV)

| Threads | Transport Time (ms) | Wall Time (ms) | Spawned Secondaries | Speedup (T_1 / T_p) | 
| ----- | ----- | ----- | ----- | ----- | 
| 1 | 31198.90 | 32003.33 | 145,122 | 1.00x | 
| 2 | 18775.20 | 19573.36 | 145,096 | 1.66x | 
| 4 | 16890.60 | 17742.21 | 145,135 | 1.85x | 
| 8 | 14641.30 | 15599.88 | 145,440 | 2.13x | 
| 16 | 18615.30 | 19897.51 | 145,427 | 1.68x | 

![3D Multi-Threading Scaling](screenshots/thread_scaling_3d.png)

* Transport time improves up to 8 threads (14641.30 ms, 2.13x speedup), then slows at 16 threads (18615.30 ms) under higher thread/memory contention while secondary yields stay stable (\~145k).

## Slab Thickness Sweep (N = 30,000, $L_y = L_z = 20.0\text{ cm}$, particle_diff = 0)

| Energy (MeV) | $L_x$ (cm) | Absorbed | Transmitted | Reflected | Leaked | Secondaries | Deposited (MeV) | Transport (ms) | 
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | 
| 2.5 | 2.0 | 13 | 25,188 | 4,641 | 158 | 0 | 30.1516 | 29.1472 | 
| 2.5 | 5.0 | 45 | 19,648 | 9,039 | 1,268 | 0 | 97.9765 | 70.3186 | 
| 2.5 | 10.0 | 77 | 13,240 | 12,676 | 4,007 | 0 | 150.94 | 105.454 | 
| 2.5 | 20.0 | 104 | 7,564 | 14,768 | 7,564 | 0 | 183.88 | 141.639 | 
| 14.0 | 2.0 | 9 | 26,162 | 6,241 | 159 | 2,571 | 110.641 | 498.659 | 
| 14.0 | 5.0 | 23 | 21,609 | 12,544 | 1,713 | 5,889 | 236.786 | 1102.5 | 
| 14.0 | 10.0 | 40 | 14,816 | 16,859 | 6,838 | 8,553 | 305.519 | 2102.24 | 
| 14.0 | 20.0 | 69 | 6,345 | 18,692 | 15,215 | 10,321 | 452.124 | 2545.63 | 

![3D Thickness Sweep](screenshots/sweep_3d_thickness.png)

* Increasing $L_x$ from 2.0 cm to 20.0 cm reduces transmission and raises side leakage (158 to 7,564 at 2.5 MeV; 159 to 15,215 at 14.0 MeV) as neutrons undergo more collisions inside the slab.

## Asymmetric Lateral Sweep (N = 30,000, $L_x = 10.0\text{ cm}$, $L_y = 20.0\text{ cm}$, 14.0 MeV, particle_diff = 0)

| $L_z$ (cm) | Absorbed | Transmitted | Reflected | Leaked | Secondaries | Deposited (MeV) | Transport (ms) | 
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | 
| 4.0 | 29 | 8,592 | 10,036 | 18,598 | 7,255 | 286.91 | 1426.05 | 
| 10.0 | 35 | 12,029 | 14,227 | 11,991 | 8,282 | 361.18 | 1546.46 | 
| 20.0 | 45 | 14,698 | 17,083 | 6,903 | 8,729 | 383.069 | 2019.76 | 
| 50.0 | 45 | 16,164 | 17,960 | 4,558 | 8,727 | 365.402 | 1899.52 | 

![3D Asymmetric Sweep](screenshots/sweep_3d_asymmetric.png)

* Expanding $L_z$ from 4.0 cm to 50.0 cm while holding $L_y = 20.0\text{ cm}$ fixed cuts leakage from 18,598 to 4,558 and increases both transmitted and reflected counts.

## Energy & MF=4/MF=6 Sweep (N = 30,000, $L_x = 10.0\text{ cm}$, $L_y = L_z = 20.0\text{ cm}$, particle_diff = 0)

| Energy (MeV) | MF=4/6 | Absorbed | Transmitted | Reflected | Leaked | Secondaries | Deposited (MeV) | Transport (ms) | 
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | ----- | 
| 0.5 | OFF | 7 | 29,993 | 0 | 0 | 0 | 3.5 | 6.3887 | 
| 0.5 | ON | 6 | 29,994 | 0 | 0 | 0 | 3 | 4.9311 | 
| 2.5 | OFF | 60 | 8,832 | 18,142 | 2,966 | 0 | 103.797 | 87.9323 | 
| 2.5 | ON | 81 | 13,000 | 12,936 | 3,983 | 0 | 153.602 | 119.207 | 
| 12.0 | OFF | 457 | 7,164 | 18,030 | 4,745 | 396 | 5044.2 | 119.088 | 
| 12.0 | ON | 27 | 10,341 | 14,467 | 5,785 | 620 | 262.696 | 709.23 | 
| 14.0 | OFF | 1,324 | 9,596 | 19,554 | 5,805 | 6,279 | 17464.1 | 145.873 | 
| 14.0 | ON | 36 | 15,047 | 16,855 | 6,714 | 8,652 | 249.961 | 1924.74 | 
| 15.0 | OFF | 2,186 | 10,936 | 20,068 | 6,496 | 9,686 | 31112.6 | 148.028 | 
| 15.0 | ON | 46 | 16,998 | 18,366 | 7,407 | 12,817 | 414.503 | 3344.88 | 

![3D Energy and MF Sweep](screenshots/sweep_3d_energy_mf.png)

* Above 12.0 MeV, (n, 2n) secondaries increase with energy, and enabling MF=4/MF=6 boosts transmission, side leakage, and secondary counts while lowering absorbed energy deposition and increasing transport runtime.

## 3D Grid Resolution Sweep (N = 30,000, 14.0 MeV, $10 \times 20 \times 20\text{ cm}$)

| Bins per Axis | Total Voxels | Transport (ms) | 3D CSV Write (ms) | Deposited (MeV) | 
| ----- | ----- | ----- | ----- | ----- | 
| 8 | 512 | 2048.72 | 2.4749 | 503.393 | 
| 16 | 4,096 | 3352.73 | 26.6893 | 495.786 | 
| 24 | 13,824 | 2567.6 | 52.6355 | 349.746 | 
| 32 | 32,768 | 2707.16 | 181.381 | 353.741 | 

![3D Grid Resolution Sweep](screenshots/sweep_3d_grid_bins.png)

* 3D CSV export time rises steadily from 2.4749 ms at $8^3$ (512 voxels) to 181.381 ms at $32^3$ (32,768 voxels), while transport runtime remains in the ~2.0–3.4 s range.