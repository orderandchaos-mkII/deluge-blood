# Reproduce the surface balance study

[Results](../../docs/BALANCE.md) · [Methods and sources](METHODS.md) · [Run record](RECORD.md) · [Paired measurements](results/summary.tsv) · [Release archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.3/Deluge-v1.2.3-Surface-Balance.zip)

The simulator, probes, independent reference, analysis and figure generators are written in Blood. Shell scripts build isolated workspaces and schedule measurements. This directory is outside both library packages. All examples below start at the repository root or the top level of the unpacked research archive. Use **Blood 0.0.22** with its native toolchain and a new destination for each run.

## Rebuild from the saved measurements

```sh
mkdir -p .work
sh research/balance/report.sh tables .work/balance-report
cmp research/balance/results/summary.tsv .work/balance-report/summary.tsv
cmp docs/balance.svg .work/balance-report/balance.svg
cmp docs/mixed-waves.svg .work/balance-report/mixed-waves.svg
```

This takes no simulation time and requires no historical checkout. It decompresses the 24 [observation tables](results/observations), adds the [previous square controls](../damping/results/square.tsv), checks [SHA-256](results/SHA256SUMS) and builds a standalone [analysis program](analysis/). It validates designs and reference values, runs unit tests and reproduces 697 comparisons and two figures. It uses `gzip` and either `sha256sum` or `shasum`. For example, to inspect the original half-fill row directly, run

```sh
gzip -dc research/balance/results/observations/baseline-sweep.tsv.gz |
    awk 'NR == 1 || ($2 == 10 && $3 == 8 && $4 == 2 && $5 == "apic" && $6 == "forward" && $7 == 0)'
```

## Check the solver in this checkout

```sh
mkdir -p .work
sh research/balance/report.sh release .work/live
```

This is the release check. It also works in a shallow checkout. It runs ten guarded driver tests and generates **fresh** `sweep.tsv` and `shelf.tsv` files. The `checkout` build uses the solver, wave demo and compiler launcher from this tree. Both tables go through the [ordered case reader](analysis/read.blood) and [numerical checks](analysis/pressure.blood). The historical report still comes from the saved measurements.

For the 2,064 surface crossings, horizontal and vertical face speed, maximum marker speed and reported RMS residual must each be below $5\times10^{-5}$ of a gravity step. The maximum pressure head error must be below $10^{-4}$ cell. For the 336 level and stepped surfaces, the measured RMS and maximum net face velocities must be below $10^{-6}$ and $10^{-5}$ m/s respectively. These are regression limits chosen after the experiments. They allow for floating-point differences between builds.

## Impose a uniform boundary pressure

The [supplementary experiment](METHODS.md#uniform-boundary-pressure) compares the same short cuts with and without relative pressure. Both builds prescribe a constant boundary value in temporary copies of the solver. The command needs `patch` for the control. The `tables` mode reanalyses the saved pair without compiling a solver.

```sh
mkdir -p .work
sh research/balance/offsets.sh tables .work/offset-summary
cmp research/balance/results/offsets/summary.tsv .work/offset-summary/summary.tsv
sh research/balance/offsets.sh run .work/offsets
```

Each mode checks 180 ordered pairs and produces two observation tables and a [42-row comparison](results/offsets/summary.tsv) separately from the main study. `ratio` is the imposed jump divided by $g\Delta t$. `shifted` counts rows using relative pressure. `face_max` covers all faces of pressure cells. It, marker speed and both residuals use $g\Delta t$ as the unit. The regression limits in [the analysis](offsets/summary.blood) are $10^{-4}$ for face speed, marker speed and measured RMS and $2\times10^{-4}$ cell for head error. With a nonzero jump the shifted count must equal the number of wet samples at the crossing. All recorded diagnostics must agree between arms when no row is shifted.

## Repeat one pressure comparison

Use the v1.2.3 checkout with the v1.2.2 tag available or the archive with the baseline files included. The [build script](build.sh) checks the baseline commit, copies the same wave demo and adds the [diagnostics](inspect.blood) and [drivers](driver/) in a temporary directory. It uses the locked `verify` test dependency from the package cache, or fetches it if absent. The library in your checkout is untouched.

```sh
mkdir -p .work/drivers
for arm in baseline current; do
    sh research/balance/build.sh ".work/drivers/$arm" "$arm"
    ".work/drivers/$arm" sweep 8 10 2 apic > ".work/$arm-edge.tsv"
    ".work/drivers/$arm" mix 1 plus 16 apic ordinary 45007 192 > ".work/$arm-wave.tsv"
done
cmp .work/baseline-wave.tsv .work/current-wave.tsv
```

The two edge tables should differ. Each includes 43 offsets in both orders. The two wave tables were identical on the study machine. The mixed driver runs the particle calculation first, then evaluates the separate potential-flow reference.

## Repeat all measurements

After the baseline and current builds above, build the three rejected variants. The patches require `patch`. The first two use the original solver as their starting point. The third removes the relative pressure calculation from the current implementation.

```sh
for arm in threshold volume absolute; do
    sh research/balance/build.sh ".work/drivers/$arm" "$arm"
done
sh research/balance/replay.sh .work/drivers .work/replay 4
sh research/balance/report.sh .work/replay/raw .work/replayed
cmp research/balance/results/summary.tsv .work/replayed/summary.tsv
```

The last argument to [replay.sh](replay.sh) is the worker count. Use 1 for serial jobs. Allow hours for this run. Each group keeps its executable, [worker](worker.sh), ordered job list, individual TSVs and assembled table in a new directory. A failed job cannot silently remove a difficult case. Partial files never enter a complete table. The separate `raw` directory contains the 24 inputs needed for analysis. The historical control table is read from its original location. A fresh analysis validates the data independently of the published file digests. Rounding, architecture and compiler changes can affect trajectories. Investigate a difference before interpreting it as a solver effect.

For a single complete group, use e.g. `sh research/balance/run.sh turn .work/drivers/current .work/turn 4`. [jobs.sh](jobs.sh) lists every command. To measure runtime separately on an otherwise idle machine, use

```sh
sh research/balance/timing.sh .work/drivers .work/timing
sh research/balance/cost.sh .work/timing/times.tsv .work/cost
```

The schedule covers 128 fresh processes. The six serial gravity-wave commands repeat the [earlier timing inputs](../../docs/ACCURACY.md#serial-waves), and two more per block cover a half-layer pressure test. The timed commands include diagnostics and process startup. The second script pairs user and elapsed seconds by round. To check the [published timing results](results/cost.tsv) separately, run

```sh
mkdir -p .work
sh research/balance/cost.sh research/balance/results/times.tsv .work/cost-report
cmp research/balance/results/cost.tsv .work/cost-report/cost.tsv
sh research/balance/cost.sh research/balance/results/times-repeat.tsv .work/repeat-report
cmp research/balance/results/cost-repeat.tsv .work/repeat-report/cost.tsv
```

We repeated the entire schedule once because the first series showed large timing swings. The [first series](results/times.tsv) and [second series](results/times-repeat.tsv) are separate, with no discarded observations. See the [run record](RECORD.md#timing-and-instruction-counts) for conditions.

### Hardware counters

The [separate counter measurements](results/counters.tsv) use the same commands, in two passes per block. The second pass interchanges the solvers at each position. Each command runs twice per solver, giving 32 more processes. Count collection requires macOS with instruction counts enabled in `/usr/bin/time -l`. To repeat it, run

```sh
sh research/balance/timing.sh .work/drivers .work/counters --counters
diff -rq .work/timing/outputs .work/counters/outputs
```

On either supported platform, you can check the [paired counts](results/counter-cost.tsv) from the supplied table.

```sh
mkdir -p .work
sh research/balance/cost.sh research/balance/results/counters.tsv .work/count-report
cmp research/balance/results/counter-cost.tsv .work/count-report/cost.tsv
```

## Compare compiler versions

This is a separate test of the current wave demo. Use the same source tree and hardware throughout. No dependency fetch is needed. Build the first driver with the release compiler selected.

```sh
mkdir -p .work
tools/blood --version
sh research/balance/compiler.sh build .work/wave-22
```

Select 0.0.26 for the second build. Check the version printed by the launcher. Each driver is a standalone binary. The comparison step uses both and needs no active toolchain.

```sh
tools/blood --version
sh research/balance/compiler.sh build .work/wave-26
sh research/balance/compiler.sh compare .work/wave-22 .work/wave-26 .work/compiler-test
```

The [script](compiler.sh) runs five commands four ways. For each command `a` and `b` use their own initial conditions. In `a-on-b` compiler B's solver reads compiler A's initial checkpoint. The reverse run uses `b-on-a`. The [probe](compiler.blood) confirms that the only initial state differences come from the two launch velocity components. The test compares uncompressed final checkpoint bytes with the run that wrote the starting state. It leaves the diagnostics (`wave.csv`), trigonometric samples, initial checkpoints and final payloads for inspection. Allow several minutes. See the [comparison record](RECORD.md#same-starting-state) for what the test covers.

## Reading the tables

A file name gives the solver or variant first, then the group. Each solver table follows the same [design](analysis/design.blood). Units are SI except for lengths explicitly expressed in cells and dimensionless quantities.

| Group | Rows per arm | Measurement |
| --- | ---: | --- |
| `rest` | 2,400 | One pool per row. `q` is the number of strata per axis. `depth8` is eight times the depth in cells. Head errors and drift are in cells. Speeds are m/s. `steps` distinguishes first steps from the 448 longer controls. |
| `turn` | 84 | Three runs per row. `a` is (2,1), `b` is (1,2) on the original cloud and `r` rotates the full initial state. Period and speed ratios use linear theory. Final position errors are in cells. |
| `mixref` | 256, baseline only | Four signs/pair combinations, four refinements, eight endpoints and two modes. Suffixed harmonics use the particle sampling rate. |
| `mix`, `double`, `held` | 1,792, 768, 512 | Two modes at each of eight endpoints in 112, 48 and 32 trajectories. `peak` is cumulative m/s. `clock_error` is in fundamental periods. Errors use matched-rate reference coefficients. |
| `sweep`, `scale` | 2,064, 432 | One step. Speeds and residual are divided by $g\Delta t$. `upper` counts wet pressure samples at the crossing. `offset` is measured from the nominal half layer in cells. |
| `limit`, `partial` | 120, 224 | Half layers with two pressure preconditioners and forces, then the broader depth series. `input` is $A/L$. `drift` is the largest absolute vertical centre-of-volume change in cells. |
| `shelf` | 336 | `rise2` is twice the signed step in cells. `reported` and `measured` are RMS residuals in m/s. `maximum` is the largest absolute measured cell residual. |

The [summary](results/summary.tsv) reports the minimum, median and maximum of each arm and the **paired** change. `lower`, `same` and `higher` count the direction of B relative to A. `above` uses the strict threshold on the stated change, either subtraction or ratio minus one. A dash means no threshold. A decrease is helpful for absolute errors, while other fields need interpretation. A percentage point of amplitude corresponds to 0.01 in the tables.

* `base-fixed` and `base-mirrored` compare ordinary placement with each experimental placement on v1.2.2. The corresponding `patch` rows repeat this on v1.2.3. `q2` and `q4` give 8 and 64 markers per full cell. `period` uses only 192-step runs.
* `rotation` compares the gap on the same cloud with the gap after rotating everything. `published` compares v1.2.1 square controls with the v1.2.2 replay. `reference` shows absolute differences from the finest reference or the magnitude of a diagnostic relative to zero.
* `mix-layout` and `double-layout` pair ordinary with mirrored placement on v1.2.2. A label like `2-filtered-3` means the pair (2,3), fully filtered FLIP and measured mode 3. `resolved` is the post hoc amplitude screen described in the [record](RECORD.md).
* `threshold`, `volume` and `absolute` compare v1.2.2 with the named rejected alternative. All other comparisons pair v1.2.2 with v1.2.3. `partial` and `volume` summaries exclude half fills already covered by `limit`. The original tables retain those rows.
