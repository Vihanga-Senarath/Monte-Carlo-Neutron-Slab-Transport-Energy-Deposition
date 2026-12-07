# MF=4 & MF=6 Angular and Energy-Angle Distributions

## Test Setup & Configuration

All toggle runs below were executed on $^{56}\text{Fe}$ (`endf_files/n-026_Fe_056.endf`, `targetMassA = 55.935`, `numberDensityCm3 = 1e23` $\text{atoms/cm}^3$, `slabThickness = 10.0 cm`, `numBins = 10`, `maxSecondaryNeutrons = 2000000`) in multi-channel ENDF mode (`pureAbsorptionMode = false`) with `numNeutrons = 100,000` initial primary neutrons, compiled with `-O2` in Windows PowerShell (`Measure-Command`).

- **Loaded MF=3 channels:** `MT=2` (`15151` pts), `MT=4` (`14965` pts), `MT=5` (`60` pts), `MT=16` (`44` pts), `MT=51` (`2768` pts), `MT=91` (`81` pts), `MT=102` (`15151` pts)
- **Available MF=4 / MF=6 channels when enabled:** `2` MF=4 angular channels, `3` MF=6 energy-angle channels

## Toggle Matrix at `2.5 MeV` (`100,000` Primaries, `-O2`)

| `MF=4` | `MF=6` | Loaded (`MF=4` / `MF=6`) | Wall-Clock Time | Spawned Secondaries | Total Histories | Absorbed | Transmitted | Reflected |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `false` | `false` | `0` / `0` | `0.456 s` (`455.6 ms`) | `0` | `100,000` | `172` | `34,684` | `65,144` |
| `true` | `false` | `2` / `0` | `0.611 s` (`610.6 ms`) | `0` | `100,000` | `169` | `52,224` | `47,607` |
| `false` | `true` | `0` / `3` | `1.086 s` (`1085.9 ms`) | `0` | `100,000` | `194` | `34,818` | `64,988` |
| `true` | `true` | `2` / `3` | `1.195 s` (`1194.9 ms`) | `0` | `100,000` | `166` | `52,391` | `47,443` |

## Toggle Matrix at `14.0 MeV` (`100,000` Primaries, `-O2`)

| `MF=4` | `MF=6` | Loaded (`MF=4` / `MF=6`) | Wall-Clock Time | Spawned Secondaries | Total Histories | Absorbed | Transmitted | Reflected |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `false` | `false` | `0` / `0` | `0.458 s` (`458.1 ms`) | `18,795` | `118,795` | `3,676` | `43,827` | `71,292` |
| `true` | `false` | `2` / `0` | `0.624 s` (`624.2 ms`) | `23,933` | `123,933` | `4,452` | `57,891` | `61,590` |
| `false` | `true` | `0` / `3` | `4.515 s` (`4515.2 ms`) | `20,150` | `120,150` | `97` | `47,044` | `73,009` |
| `true` | `true` | `2` / `3` | `5.579 s` (`5578.9 ms`) | `25,662` | `125,662` | `102` | `61,641` | `63,919` |

![Fe-56 Slab Outcomes Across MF=4 and MF=6 Toggles](screenshots/mf4-mf6-outcomes.png)
![MF=4 and MF=6 Runtime and 14 MeV Spawned Secondaries](screenshots/mf4-mf6-runtime-secondaries.png)

## Key Physics & Performance Takeaways

- **Exact conservation across all 8 runs:** Every configuration satisfies `Absorbed + Transmitted + Reflected == numNeutrons + Spawned Secondaries`.
- **Forward angular bias from `MF=4`:** At both `2.5 MeV` and `14.0 MeV`, enabling `MF=4` increases `Transmitted` counts and reduces `Reflected` counts because forward-peaked angular distributions push neutrons deeper through the `10.0 cm` slab. At `14.0 MeV`, deeper penetration also raises `(n,2n)` (`MT=16`) secondary production (`18,795` $\rightarrow$ `23,933` with `MF=6=false`; `20,150` $\rightarrow$ `25,662` with `MF=6=true`).
- **Energy-spectrum shift from `MF=6` at `14.0 MeV`:** Enabling `MF=6` at `14.0 MeV` reduces `Absorbed Count` sharply (`3,676` $\rightarrow$ `97` with `MF=4=false`; `4,452` $\rightarrow$ `102` with `MF=4=true`) as correlated energy-angle emission alters outgoing neutron energies and escape probabilities relative to the baseline fallback.
- **Energy-dependent `MF=6` runtime cost:** At `2.5 MeV` (`0` secondaries), toggling `MF=6` adds ~`0.58-0.63 s` and produces only minor statistical differences in tallies. At `14.0 MeV` (`MT=16` active and ~`18.8k-25.7k` secondaries), enabling `MF=6` adds ~`4.06-4.95 s` due to active correlated energy-angle sampling across primary and secondary histories.