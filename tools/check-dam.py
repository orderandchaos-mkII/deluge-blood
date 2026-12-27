#!/usr/bin/env python3
"""Run the Martin and Moyce fixture, independently reduce the CSVs and compare pooled output."""

import argparse
import csv
import math
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
STATIONS = (1.44, 3.00, 4.11)
REFERENCE = (1.320, 2.140, 0.806, 0.500)
SAMPLES = 120


def require(condition, message):
    if not condition:
        raise ValueError(message)


def crossing(rows, station):
    for a, b in zip(rows, rows[1:]):
        if a["Z_tip"] < station <= b["Z_tip"]:
            f = (station - a["Z_tip"]) / (b["Z_tip"] - a["Z_tip"])
            return a["T"] + f * (b["T"] - a["T"])
    raise ValueError(f"front never reached Z = {station}")


def reduce_trace(path, cells):
    with path.open(newline="", encoding="utf-8") as csvfile:
        rows = [{k: float(v) for k, v in r.items()} for r in csv.DictReader(csvfile)]
    require(len(rows) == SAMPLES + 1, f"{path} has {len(rows)} samples")
    for i, row in enumerate(rows):
        label = f"{path.name} sample {i}"
        require(all(map(math.isfinite, row.values())), f"{label} has a nonfinite value")
        require(row["cells_per_a"] == cells and row["markers"] == 128 * cells**2,
                f"{label} has incorrect geometry or marker count")
        require(row["volume_m3"] == rows[0]["volume_m3"] > 0, f"{label} changed marker volume")
        require(row["tau"] == i / 40 and math.isclose(row["T"], math.sqrt(2) * i / 40),
                f"{label} has incorrect dimensionless time")
        require(math.isclose(row["t_s"], row["tau"] * math.sqrt(0.05715 / 9.81), abs_tol=2e-8),
                f"{label} missed its sampling time")
        require(0 < row["energy_ratio"] < 1.01, f"{label} has unexpected energy")
        tolerance = max(1e-7, row["initial_rms"] * 1e-4)
        require(0 <= row["final_rms"] <= tolerance * 1.001, f"{label} missed the PCG tolerance")
        row.pop("elapsed_ms")
    t0, t1, t2 = (crossing(rows, z) for z in STATIONS)
    stats = (t1 - t0, t2 - t0, rows[40]["H"], rows[80]["H"])
    return rows, stats


def run_fixture(directory, transfer, cells, pooled, reuse):
    mode = "pool" if pooled else "serial"
    path = directory / f"{transfer}-{cells}-{mode}.csv"
    if not reuse:
        command = [str(directory / "measure"), str(cells), str(SAMPLES), transfer, "summary"]
        if pooled:
            command.append("pool")
        with path.open("w", encoding="utf-8") as output:
            summary = subprocess.run(command, stdout=output, stderr=subprocess.PIPE,
                                     text=True, check=True).stderr
    rows, values = reduce_trace(path, cells)
    if not reuse:
        # Blood reduces full-precision f32 values. CSV decimal conversion
        # can introduce a one-unit difference in the last printed place.
        fields = summary.strip().strip("|").split("|")
        require(len(fields) == 7 and all(abs(float(x) - y) < 0.000501
                                        for x, y in zip(fields[-4:], values)),
                f"{path} and the Blood station summary disagree")
    return rows, values


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--full", action="store_true", help="include the 48-cell case")
    parser.add_argument("--reuse", action="store_true", help="analyse existing CSV files")
    parser.add_argument("--dir", type=Path, default=ROOT / ".work" / "dam")
    args = parser.parse_args()
    directory = args.dir.resolve()
    if not args.reuse:
        directory.mkdir(parents=True, exist_ok=True)
        subprocess.run([str(ROOT / "tools" / "blood"), "build", "dam.main",
                        "--opt", "3", "-o", str(directory / "measure")], check=True, cwd=ROOT)
    print("Transfer     n     ΔT(3)    ΔT(4.11)      H(1)      H(2)    signed errors vs experiment")
    for transfer in ("0.98", "apic"):
        for cells in ((12, 24, 48) if args.full else (12, 24)):
            serial, values = run_fixture(directory, transfer, cells, False, args.reuse)
            pooled, _ = run_fixture(directory, transfer, cells, True, args.reuse)
            for i, (a, b) in enumerate(zip(serial, pooled)):
                different = [k for k in a if a[k] != b[k]]
                require(not different, f"{transfer} {cells} sample {i} pool mismatch in {different}")
            errors = [v / ref - 1 for v, ref in zip(values, REFERENCE)]
            print(f"{transfer:>8}   {cells:3}" + "".join(f"{v:10.6f}" for v in values)
                  + "    " + " ".join(f"{e:+7.3%}" for e in errors), flush=True)
            # This is a regression ceiling, separate from experimental uncertainty.
            require(max(map(abs, errors)) < 0.08, f"{transfer} {cells} exceeded 8% regression ceiling")


if __name__ == "__main__":
    main()
