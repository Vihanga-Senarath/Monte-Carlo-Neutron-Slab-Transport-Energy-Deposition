import csv
from pathlib import Path
import matplotlib.pyplot as plt

repo_root = Path(__file__).resolve().parent.parent

csv_file = repo_root / "energy_deposit_profile.csv";
csv_path = csv_file if csv_file.exists() else None
if csv_path is None:
    raise FileNotFoundError("Could not find deposit CSV \n")

starts = []
energies = []

with csv_path.open(newline="") as f:
    reader = csv.DictReader(f)
    for row in reader:
        starts.append(float(row["bin_start_cm"]))
        energies.append(float(row["energy_mev"]))

width = (starts[1] - starts[0]) if len(starts) > 1 else 1.0
plt.bar(starts, energies, width=width, align="edge", edgecolor="black")
plt.xlabel("Depth in Slab (cm)")
plt.ylabel("Deposited Energy (MeV)")
plt.title(f"1D Neutron Energy Deposition")
plt.show()