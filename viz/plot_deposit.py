import csv
from pathlib import Path
import matplotlib.pyplot as plt
import numpy as np

repo_root = Path(__file__).resolve().parent.parent

# 1D depth profile plot
csv_1d_path = repo_root / "energy_deposit_profile.csv"
if not csv_1d_path.exists():
    raise FileNotFoundError(f"Could not find 1D deposit CSV at {csv_1d_path}\n")

starts = []
energies_1d = []

with csv_1d_path.open(newline="") as f:
    reader = csv.DictReader(f)
    for row in reader:
        starts.append(float(row["bin_start_cm"]))
        energies_1d.append(float(row["energy_mev"]))

width = (starts[1] - starts[0]) if len(starts) > 1 else 1.0
plt.figure()
plt.bar(starts, energies_1d, width=width, align="edge", edgecolor="black")
plt.xlabel("Depth in Slab (cm)")
plt.ylabel("Deposited Energy (MeV)")
plt.title("1D Neutron Energy Deposition")
plt.tight_layout()

# 2D (x, y) heatmap plot
csv_2d_path = repo_root / "energy_deposit_2d.csv"
if not csv_2d_path.exists():
    raise FileNotFoundError(f"Could not find 2D deposit CSV at {csv_2d_path}\n")

rows_2d = []
with csv_2d_path.open(newline="") as f:
    reader = csv.DictReader(f)
    for row in reader:
        rows_2d.append(
            (
                int(row["ix"]),
                int(row["iy"]),
                float(row["x_min_cm"]),
                float(row["x_max_cm"]),
                float(row["y_min_cm"]),
                float(row["y_max_cm"]),
                float(row["energy_mev"]),
            )
        )

if rows_2d:
    nx = max(r[0] for r in rows_2d) + 1
    ny = max(r[1] for r in rows_2d) + 1
    x_min = min(r[2] for r in rows_2d)
    x_max = max(r[3] for r in rows_2d)
    y_min = min(r[4] for r in rows_2d)
    y_max = max(r[5] for r in rows_2d)

    # grid_2d[iy, ix] -> rows are y (lateral), columns are x (depth)
    grid_2d = np.zeros((ny, nx), dtype=float)
    for ix, iy, _, _, _, _, e_mev in rows_2d:
        grid_2d[iy, ix] = e_mev

    plt.figure()
    im = plt.imshow(
        grid_2d,
        origin="lower",
        aspect="auto",
        extent=[x_min, x_max, y_min, y_max],
    )
    plt.colorbar(im, label="Deposited Energy (MeV)")
    plt.xlabel("Depth x in Target (cm)")
    plt.ylabel("Lateral Position y in Target (cm)")
    plt.title("2D Neutron Energy Deposition")
    plt.tight_layout()

plt.show()