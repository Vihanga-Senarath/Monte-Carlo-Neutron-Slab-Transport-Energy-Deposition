# Pure-Absorption Analytical Verification

## Test Setup & Analytical Model

To verify path-length sampling, slab boundary handling, particle conservation, and depth-binned energy deposition independently of scattering or secondary multiplication, the engine is run in pure-absorption mode ($\Sigma_s = 0$, zero secondaries) on a 1D slab of thickness $L = 10.0\text{ cm}$ with normal-incidence neutrons (`position = 0.0`, `direction = +1`) at initial energy $E_0 = 2.5\text{ MeV}$:

- **Total & absorption macroscopic cross sections:** $\Sigma_t = \Sigma_a = 0.1\text{ cm}^{-1}$
- **Optical depth:** $\Sigma_a L = 1.0$
- **Primary histories:** $N_0 = 100{,}000$ across $10$ depth bins ($1.0\text{ cm}$ bin width)

Analytical expectations for pure exponential attenuation:

$$T_{\text{exact}} = e^{-\Sigma_a L} = e^{-1.0} \approx 0.36788 \quad (\approx 36{,}788\text{ neutrons})$$

$$A_{\text{exact}} = 1 - e^{-\Sigma_a L} = 1 - e^{-1.0} \approx 0.63212 \quad (\approx 63{,}212\text{ neutrons})$$

$$R_{\text{exact}} = 0$$

$$\text{SE}(T) = \sqrt{\frac{T_{\text{exact}}(1 - T_{\text{exact}})}{N_0}} \approx 0.00152 \quad (\approx \pm 152\text{ counts at } 1\sigma)$$

## Outcome Counts & Conservation

| Metric | Simulated ($N_0 = 100{,}000$) | Analytical Expected | Notes |
| :--- | :--- | :--- | :--- |
| **Absorbed Count** | `63,462` ($0.63462$) | `~63,212` ($0.63212$) | Within $\sim 1.6\sigma$ of expectation |
| **Transmitted Count** | `36,538` ($0.36538$) | `~36,788` ($0.36788$) | Within $\sim 1.6\sigma$ ($\pm 152$ per $\sigma$) |
| **Reflected Count** | `0` | `0` | Zero scattering and forward incidence |
| **Spawned Secondaries** | `0` | `0` | Pure-absorption check |
| **Total Accounted** | `100,000` | `100,000` | Exact particle conservation |

## Spatial Energy Deposition Profile (`energy_deposit_profile.csv`)

Each absorbed neutron deposits its full $2.5\text{ MeV}$ in the bin containing its absorption coordinate:

- **Total deposited energy check:** $63{,}462 \times 2.5\text{ MeV} = 158{,}655.0\text{ MeV}$, matching the sum across all $10$ depth bins (`158,655.0 MeV`).

| Bin Index | Depth Range (`cm`) | Deposited Energy (`MeV`) |
| :--- | :--- | :--- |
| `0` | `[0, 1)` | `23240` |
| `1` | `[1, 2)` | `21577.5` |
| `2` | `[2, 3)` | `19680` |
| `3` | `[3, 4)` | `17835` |
| `4` | `[4, 5)` | `15957.5` |
| `5` | `[5, 6)` | `14690` |
| `6` | `[6, 7)` | `13242.5` |
| `7` | `[7, 8)` | `11975` |
| `8` | `[8, 9)` | `10630` |
| `9` | `[9, 10)` | `9827.5` |

## Multi-Channel Conservation & Depth Profile Check (`14.0 MeV` $^{56}\text{Fe}$)

For the multi-channel $^{56}\text{Fe}$ run (`pureAbsorptionMode = false`, `100,000` primaries, `14.0 MeV`, `-O2`), total particle conservation and depth-bin accumulation were also verified:

- **Particle conservation:** `87 (Absorbed) + 61,238 (Transmitted) + 64,439 (Reflected) = 125,764` total exits, equal to `100,000` primary neutrons + `25,764` spawned `(n,2n)` secondaries.
- **Total bin energy (`energy_mev` sum):** `879.2206 MeV` across the `10` bins (`139.321 + 113.086 + 97.0182 + 139.891 + 68.8551 + 61.4843 + 68.4108 + 46.6793 + 82.7999 + 59.2652`).