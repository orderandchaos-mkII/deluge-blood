# Reproduce the vortex study

[Results](README.md) · [Numerical methods](METHODS.md) · [Observation checksums](results/observations/SHA256SUMS)

Run the commands from the repository root or the extracted research packet. Use a fresh output path for each command that creates a directory. The scripts refuse to overwrite results. They stage the library, compiler launcher and clients in temporary workspaces. Keep the study files unchanged while a replay is running.

## Check the saved results

```sh
mkdir -p .work
sh research/vortex/report.sh tables .work/vortex-report
sh research/vortex/guide.sh .work/vortex-report .work/vortex.html
```

This is the short check. It needs [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22) and its native tools, a POSIX shell, gzip and either shasum or sha256sum. It does not fetch dependencies or run Deluge. It verifies the frozen inputs, decompresses and checksums the observations, builds and tests the [independent analysis](analysis/), validates the cases and recomputes the tables, decisions and charts. The output must match the saved report byte for byte. The test is deliberately strict. Changes in the compiler, floating-point evaluation or formatting can cause a mismatch. Inspect the numerical differences before drawing conclusions.

The short check also runs [15 tests with damaged inputs](negative.sh) after the checksums pass. Each test changes a copy of one observation and calls the analyzer directly. It must reject that change. After all the original files are restored, the full report must match again. This tests numerical and structural checks independently of file integrity.

The short check also computes the [nonlinear wave reference](nonlinear/README.md) in a separate workspace and verifies its five tables. These remain in [nonlinear/results](nonlinear/results/) alongside the reference code. The main output directory contains the 26 original tables and charts. The raw-directory replay below keeps the original linear targets. To repeat the supplemental check separately, run `sh research/vortex/nonlinear/report.sh .work/vortex-nonlinear` from the repository root.

The short check builds a temporary copy of the guide. Use the second command above to save the guide as a self-contained HTML file. Its [Blood generator](guide/main.blood) checks the linear height values against the stored reference comparison before displaying both targets. Use the guide with the saved report. Its native form controls use CSS to show the measured cases. No scripts, server or network access are required to view it.

The study was run on an Apple M2 Max with 32 GiB unified memory, macOS 14.6.1 arm64, Apple clang 16.0.0 and Blood 0.0.22 (609f4152). We used the tagged compiler launcher. It invokes the Blood toolchain with the repository's Darwin workaround where applicable. The numerical methods, clients, reference and reductions are written in Blood. Shell scripts arrange input files, schedule processes and collect measurements.

## Run the simulations

The checkout needs Git commit `a8f4591673dee9df46d514628acce81c1624a735`, tagged `v1.2.3`. The extracted packet instead includes the tagged inputs and an `ARCHIVE-SOURCE.sha256` manifest. The [source loader](source.sh) verifies these before staging them. Building the clients requires patch and the release's pinned `verify` test dependency. A previously fetched copy in `.blood/pkgs` is reused. Otherwise Blood needs access to its package source. Analysis of the saved results does not require that dependency.

```sh
study=research/vortex
run=.work/vortex-replay
mkdir -p "$run"
sh "$study/build.sh" "$run/trial"
sh "$study/build.sh" "$run/release" pristine
JOBS=4 sh "$study/run.sh" "$run/trial" all "$run/raw"
JOBS=4 sh "$study/run.sh" "$run/release" pristine "$run/original"
sh "$study/compare.sh" "$run/raw" "$run/original"
sh "$study/cube/blend.sh" "$run/release" "$run/raw/blend.tsv"
JOBS=4 sh "$study/steps/run.sh" "$run/release" "$run/steps"
cp "$run/steps/steps-rotation.tsv" "$run/steps/steps-water.tsv" "$run/raw/"
sh "$study/report.sh" "$run/raw" "$run/report"
```

The main replay is substantial. Each process advances one solver serially. `JOBS` controls how many different cases run together. Reduce it to 1 for lower memory use. The [runner](run.sh) assembles results in manifest order regardless of completion order. Include `all` for the eight groups below. A single group name in its place reruns only that group. For example, `JOBS=2 sh research/vortex/run.sh .work/vortex-replay/trial cube .work/cube-only` regenerates the independent field checks and all 3D observations. The intermediate binary reference fields are discarded after use.

| Input | Solver trajectories | Observations | What is recorded |
| --- | ---: | ---: | --- |
| [Development](cases/development) | 226 | 904 | Integration, transfer and pressure alternatives |
| [Reserved](cases/reserved) | 240 | 960 | 60 four-way comparisons |
| [Cube](cube/cases) | 24 | 72 | Two times, with two release snapshots per target |
| [Paths](paths/cases) | 18 | 288 | Long runs through model time 8 |
| [Control](paths/control) | 9 | 144 | Position correction off |
| [Dye](paths/dye/PLAN.md) | 9 | 144 | Unchanged trial plus passive points |
| [Waves](waves/cases) | 216 | 13,824 | 36 setups, two solvers and three signs |
| [Clock](waves/clock) | 108 | 6,912 | Same launches with a full-interval position correction |

The eight groups contain 850 trajectories and 23,248 observations. The `pristine` build adapts the [rotation, cube and path clients](pristine.diff) and the [wave client](waves/pristine.diff). It installs nothing in the tagged `fluid` package. The [comparison script](compare.sh) checks every recorded field in 7,412 baseline rows from 206 trajectories. It omits development runs that intentionally supply a different pressure mask or transfer. The two high resolutions below use this unmodified library directly for the release. The trial builds also exercise the underlying library tests and the extra numerical controls.

The [cube interpolation check](cube/BLEND.md) repeats 12 release trajectories with a [separate measurement client](cube/blend.diff) and adds 24 rows. Its output is required for the report. The [paired table](results/blend-pairs.csv) lists both endpoints, the measured midpoint, the optimal fraction and its error for each norm.

The [follow-up on existing settings](steps/PLAN.md) also needs the release build. It adds 64 rotating trajectories (256 observations) and 288 standing-wave trajectories (18,432 observations). The release library stays unchanged. The [wave client adjustment](steps/half.diff) doubles the number of time steps in the second arm. Keep both files for the report. Some original lattice cases recur as reproducibility checks.

## Extra resolutions and timing

These steps are separate so that time and memory measurements can be rerun on a particular host. Continue from the preceding commands. Do not run a timing benchmark alongside the other jobs.

```sh
JOBS=2 sh "$study/refine.sh" "$run/release" "$run/trial" "$run/fine"
cp "$run/fine/refinement.tsv" "$run/raw/"
sh "$study/timing.sh" "$run/trial/vortex" "$run/raw/development.tsv" "$run/raw/timing.tsv"
sh "$study/steps/time.sh" "$run/release" "$run/raw/steps-rotation.tsv" "$run/raw/steps-cost.tsv"
sh "$study/report.sh" "$run/raw" "$run/complete-report"
```

[Refinement](REFINEMENT.md) adds eight trajectories and 32 observations. On macOS, prefix the `refine.sh` command with `MEASURE_RSS=1` to request peak resident set sizes from `/usr/bin/time -l`. Copy the resulting `rss.tsv` into `"$run/raw/"` beside `refinement.tsv` for the memory column. This option requires access to the host's resource counters. Do not compare wall times from overlapping jobs. Linux resource units can differ. The optional memory logger is specific to Darwin.

[Timing](timing.sh) uses four pairs at each of two widths and two placements. It reverses order within each group and measures complete executions with `/usr/bin/time -p`. Each execution must reproduce its complete development trajectory before its timing is accepted. Startup, seeding and measurement costs are included. All timing comparisons use one experimental binary containing both methods. The saved elapsed times and memory figures are observations from this machine. New measurements should differ.

The [step cost comparison](steps/time.sh) uses four settings from the separate release study, all with seed 42 and one inviscid roll. Four rounds put each setting in each position once. The script checks all four observations from every timed run. These timings include startup, seeding and diagnostics. The [results](results/steps-cost.tsv) show the median and range in seconds alongside the errors for that exact command. Repeated timings of the same calculation do not give extra samples of accuracy. Solver and renderer runtimes in applications can differ.

After seeing the results we completed the table of six possible pairings for the cost comparison. The two additions compare 32 cells at h/16 with 32 and 48 cells at h/4. Both reuse the saved measurements. They change none of the [planned decisions](steps/PLAN.md).

## Reading the data

* [Observation files](results/observations/) are tab separated with a header. The checksum file covers the **uncompressed** tables. For example, `gzip -dc research/vortex/results/observations/reserved.tsv.gz | head` displays the start of the confirmation measurements. The order of arguments and labels is defined by the manifests. In the two separate intervention tables, `control` and `clock`, the method column still says `history`. The file selects which single change is active.
* In [pairs.csv](results/pairs.csv), `base` always denotes `release volume`. The `method` column identifies the comparator. Select `history laplace` for the full trial. The [summary](results/summary.tsv) uses `all` and 0 for pooled fields. The remaining summaries use the same convention. The zero seed denotes a regular lattice, including in individual observations.
* Relative errors, kinetic energy ratios, paired reductions and normalized displacements are stored as fractions. Multiply them by 100 for percentages. Peak speeds in the wave tables are in m/s. Residuals are in velocity units. Maximum errors of vectors or faces are absolute. An absent paired reduction is written as a dash if any baseline denominator is zero.
* A lower or higher count excludes exact ties. A paired reduction is the median of $1-e_{trial}/e_{base}$. The separate medians use the ordinary average of the two central entries for an even number of cases. Rows with different resolutions get equal weight. There are no confidence intervals or significance claims.
* [Cube pairs](results/cube-pairs.csv) include both release projections. [Paths](results/paths.csv) records all observation times. The [wave summary](results/wave-summary.tsv) uses the original and trial solvers. The [clock summary](results/clock-summary.tsv) compares the original trial to the changed correction. [Clock pairs](results/clock-pairs.csv) give all three methods together. [Sampling](results/sampling.tsv) states which samples were compared, including the shifted release and nominal trial.
* [Checksums of the inputs](FROZEN.sha256) cover the original study and candidate before opening the reserved cases. The cube, tracks, dye, wave and refinement follow-ups have their own plans and manifests. The [inputs check](inputs.sh) verifies all of them. These local artifacts document the order of work, without an independent timestamp. The code that summarizes results was developed after the runs.

The [settings table](results/settings.tsv) uses the primary comparisons. The follow-up tables give all [rotations](results/steps-rotation.csv) and [waves](results/steps-water.csv), their [rotation summary](results/steps-rotation.tsv), [wave summary](results/steps-water.tsv) and [group decisions](results/steps-decisions.tsv). In these summaries, `lower` counts pairs where the metric on the right is smaller. A row comparing a lattice with a jitter median uses one paired value per tank configuration. The `seed42` subset also contributes to `jitter` and `all`. Rotation labels such as `32_h/8` specify 32 cells and a step of one eighth of the cell width at unit speed. The `half_steps` column in the wave data counts steps when using half the time interval per step.

## Portable packet

From the Git checkout, `sh research/vortex/package.sh output/research` writes `Deluge-v1.2.3-Vortex-Accuracy.zip` if the destination exists and the archive does not. The packet contains the original library, checksums, research clients, study notes and measured results. It leaves out binaries, build caches and transient field arrays. From the extracted packet use `shasum -a 256 -c SHA256SUMS` on macOS or `sha256sum -c SHA256SUMS` on Linux, then run the short check above.
