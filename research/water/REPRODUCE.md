# Reproduce the water study

[Findings](README.md) · [Methods](METHODS.md) · [First impulse](impulse/README.md) · [Run record](RECORD.md)

Start at the top of this repository or the unpacked research supplement. Use [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22) and its native build tools. The simulation, controls, reference calculation, reductions and figures are written in Blood. Shell scripts select the pinned files, build temporary workspaces, launch processes, verify hashes and assemble outputs. Each script writes to a fresh destination. The drivers use no GPU or scene assets.

## Predictions without observations

```sh
mkdir -p .work
sh research/water/report.sh predict .work/water-prediction
cmp research/water/results/predictions.tsv .work/water-prediction/predictions.tsv
```

This mode reads no measurement files. It evaluates [the linearized calculation](analysis/linear.blood) for the two additional modes in double precision. `cmp` is a strict check for identical environments. Last-bit differences between native math libraries can matter to a byte comparison.

## Check the saved measurements

```sh
mkdir -p .work
sh research/water/report.sh tables .work/water-report
```

This is also the water-study step of `tools/verify-release.sh`. It needs `gzip` and `sha256sum` or `shasum`. It uses the compiler launcher, [paired statistics](../balance/analysis/stats.blood) and local analyzer. It needs neither Git history nor external Blood packages.

The script verifies the hashes of 13 main tables, two [public API tables](#public-api-addendum) and the [motion traces](#first-crossing) after decompression, checks and lints the analyzer, runs guarded tests, validates the experimental order and numerical identities, and regenerates the reports. Tables of direct reductions and all three SVGs must match exactly. For three prediction tables and the four reference-dependent crossing columns only, [the numerical check](analysis/check.blood) allows an absolute difference of $10^{-10}(1+|a|+|b|)$ in calculated floating-point columns. Identifiers, decisions and directly measured columns still have to match. A failed check leaves no report directory.

## Full replay

This section covers the main study. Run the [public API addendum](#public-api-addendum) separately.

In a source checkout this needs Git commit `a8f4591673dee9df46d514628acce81c1624a735` (v1.2.3). In a shallow clone that lacks it, fetch the tag with `git fetch origin tag v1.2.3`. The standalone packet contains the exact sources and [a loader](source.sh) that checks their manifest before copying them. The full run also needs `patch` and the pinned [`verify` test dependency](../damping/package.lock). A cached copy from `.blood/pkgs` is used when present. Otherwise Blood fetches it. Six workers are optional. A serial run uses one.

```sh
mkdir -p .work
sh research/water/replay.sh .work/water-run 6
sh research/water/report.sh .work/water-run/raw .work/water-recomputed
```

Inspect `.work/water-run/log` for the build logs and ordered job lists. Solvers advance serially. Parallel workers run separate processes, with results assembled in design order. [`build.sh`](build.sh) and [`impulse/run.sh`](impulse/run.sh) build in temporary directories. The variant patches never touch the working copy. Only the full replay executes all the experimental builds. The release check uses the fixed observations.

Reanalysis of a raw directory deliberately checks the design and identities without requiring byte equality to the archived results. To test for identical output on the reference platform, also run

```sh
(
    cd .work/water-run/raw
    if command -v sha256sum >/dev/null; then
        sha256sum -c ../../../research/water/results/SHA256SUMS
    else
        shasum -a 256 -c ../../../research/water/results/SHA256SUMS
    fi
)
```

For a shorter check, build a single study driver or just the additional pressure cases.

```sh
mkdir -p .work
sh research/water/build.sh base .work/water-probe
.work/water-probe matrix 42
.work/water-probe reversal 42 plain both 5
sh research/water/impulse/run.sh .work/water-modes modes
```

For a wave, the last argument `5` means $A/L=0.005$ and `15` means 0.015. Pass `0 lattice` for the unjittered control. [`measure.sh`](measure.sh) enumerates the remaining settings and checks line counts before combining files. The modes and impulses use the same source revision and separate entry points.

## Public API addendum

The [public test](public/README.md) uses a separate client of the tagged, unmodified solver. It has the same toolchain and dependency requirements as the full replay. The first command runs 320 planned and 480 follow-up triplets. The second independently reduces them and checks the four overlaps against the main study. No results from the public client enter the main analysis or the pressure predictions.

```sh
mkdir -p .work
sh research/water/public/run.sh .work/face-run
sh research/water/report.sh public .work/face-run .work/face-report
cmp .work/face-run/groups.tsv .work/face-report/groups.tsv
cmp .work/face-run/settings.tsv .work/face-report/settings.tsv
```

On a matching machine check the observations against the archived hashes. On another native toolchain the final digits can differ. Inspect the measured values and changes before drawing conclusions.

```sh
(
    cd .work/face-run
    if command -v sha256sum >/dev/null; then
        sha256sum -c ../../research/water/public/results/SHA256SUMS
    else
        shasum -a 256 -c ../../research/water/public/results/SHA256SUMS
    fi
)
for f in groups settings pooled sensitivity; do
    cmp ".work/face-report/$f.tsv" "research/water/public/results/$f.tsv"
done
```

[Public observations and units](public/README.md#data-and-limits) are separate from the 3,572 main rows. The raw-directory analysis checks both sign identities, the reference velocity at the chosen height, the pressure-cell counts, all matched controls and the original four overlaps. The `tables` command also verifies all three data manifests and regenerates the four public first-step reports and two [first crossing](#first-crossing) reports and their displacement figure. The `predict` command reads no observations.

## First crossing

A [short follow-up](public/CROSSING.md) continues selected displaced launches through the step nearest one quarter of the linear period. Each of six optional workers runs one signed trajectory at a time. Omit the worker count for a serial run.

```sh
mkdir -p .work
sh research/water/public/run.sh .work/quarter motion 6
sh research/water/report.sh motion .work/quarter .work/quarter-report
```

The second command checks the initial faces against the saved one-step tables and the station times against the prescribed period. It reproduces [the twelve signed comparisons](public/results/crossings.tsv) and [five paired decisions](public/results/motion-pairs.tsv). To repeat the strict machine-specific check, compare the uncompressed traces against the archived checksum.

```sh
(
    cd .work/quarter
    if command -v sha256sum >/dev/null; then
        sha256sum -c ../../research/water/public/results/MOTION.sha256
    else
        shasum -a 256 -c ../../research/water/public/results/MOTION.sha256
    fi
)
cmp .work/quarter-report/crossing.svg research/water/public/results/crossing.svg
for f in crossings motion-pairs; do
    cmp ".work/quarter-report/$f.tsv" "research/water/public/results/$f.tsv"
done
```

## What each file contains

The [main observations](results/observations/) store summary metrics at the precision printed by the solver. The separate [first-crossing data](public/results/motion.tsv.gz) also include sampled particle moments. Run the drivers to recalculate the metrics from trajectories. The impulse rows combine two signs. The reversal rows combine three launches. Successive cycle rows describe overlapping windows.

| Raw table stem | Rows | Unit of observation |
| --- | ---: | --- |
| `base`, `no-jump`, `no-limit`, `no-shift` | 180 each | One rest run with a given fill, particle layout and physics |
| `placement` | 98 | Rest after different initial placements |
| `transfer` | 228 | Additional tanks, seeds, depths and step counts |
| `response` | 1,176 | Four cycle readings for each of 294 waves |
| `reversal` | 102 | One positive, one negative and one zero-velocity launch |
| `refine` | 864 | Four cycle readings for each of 216 reserved wave tests |
| `impulse-base`, `impulse-inner`, `impulse-local` | 108 each | Opposite displacements or prescribed jumps, modes 1 and 2 |
| `impulse-modes` | 60 | Opposite displacements or prescribed jumps, modes 3 and 5 |

These **3,572 rows** include repeated controls, repeated launches and multiple readings from a single run. Do not count them as independent samples. The hashes in [SHA256SUMS](results/SHA256SUMS) refer to uncompressed data with a single header and Unix line endings.

| Generated file | Interpretation |
| --- | --- |
| [pressure.tsv](results/pressure.tsv) | Matched pressure settings, grid imbalance ratios and largest relative particle RMS change |
| [rest.tsv](results/rest.tsv) | Rest limits applied to each layout by tank, depth and step count |
| [waves.tsv](results/waves.tsv) | Final wave decisions, worst seed identifiers and largest increases within pairs |
| [signs.tsv](results/signs.tsv) | Opposite-launch medians, even fraction, velocity errors and counts helped by subtraction |
| [summary.tsv](results/summary.tsv) | All paired comparisons with both arm ranges and the distribution of within-pair changes |
| [scales.tsv](results/scales.tsv) | Paired pressure jumps and first face velocities at all three smoothing settings |
| [predictions.tsv](results/predictions.tsv) | Dimensionless linear predictions made before running the additional modes |
| [extra-modes.tsv](results/extra-modes.tsv) | Predicted and observed values and discrepancies at both additional displacements |
| [linear.tsv](results/linear.tsv) | Largest differences by variant and displacement map, with threshold counts |
| [background.svg](results/background.svg), [impulse.svg](results/impulse.svg) | Figures regenerated from the measurements |

For a group name, `n` is the length in cells, `h` the number of half-cell layers and `r` the time subdivision. In the methods, the mathematical symbol $h$ denotes grid spacing. For a lattice comparison `seeds` counts jittered runs and `controls` is one. The common value is used in each difference. The layout labels `plain` and `jitter` refer to the same initial stratified placement. `fit4` means four simultaneous updates, with analogous labels for the other counts.

In `summary.tsv`, `a` is the reference and `b` the test. `d_median` is the median change of matched pairs. Subtract the two arm medians for the wave decisions. The two quantities can disagree. A relative change is `b/a−1`. A count of lower values is favourable only when lower is physically preferable. The largest values of the two arms can occur on different seeds. `-` in a prescribed control denotes an inapplicable marker measurement.

## Make a portable packet

From a Git checkout with `zip` and `unzip` installed, the following creates a research ZIP in a new directory. The supplement includes the solver sources, license, older reference documents, drivers, observed tables and analysis. No compiler, dependency cache or rendered media is included.

```sh
mkdir .work/water-packet
sh research/water/package.sh .work/water-packet
```
