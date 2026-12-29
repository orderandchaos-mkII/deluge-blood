# Reproduce the standing-wave study

[Findings](../../docs/DAMPING.md) · [Sources and equations](METHODS.md) · [Run record](RECORD.md) · [Original plan](PLAN.md) · [Velocity transport](TRANSPORT.md) · [Pressure experiment](HEIGHT.md) · [Column depths](COLUMN.md) · [Static test](NOISE.md) · [Paired offsets](PAIRS.md) · [Comparison tables](DETAILS.md)

The simulator, instrumentation, reference, table reader, paired statistics and plot generator are Blood. Shell scripts isolate builds, queue independent processes and compare files. Everything here is research code. This directory is outside the shipping [workspace](../../workspace.blood).

## Read the results without running the solver

| File | Rows | What one row contains |
| --- | ---: | --- |
| [Observations](results/observations.tsv) | 328 | One main trajectory, including the budgets, pressure mask and interior divergence |
| [Velocity experiment](results/transport.tsv) | 64 | One trajectory with the Jacobian update |
| [Pressure experiment](results/surface.tsv) | 96 | One trajectory on a fresh seed, with the ordinary or modified surface coefficient |
| [Column experiment](results/column.tsv) | 80 | One trial with an integrated depth or its unmodified reserved control |
| [Still water](results/balance.tsv) | 20 | Both policies on one initially motionless layout |
| [Square tanks](results/square.tsv) | 96 | Both policies on one two-period tank mode |
| [Waves with paired offsets](results/seeding.tsv) | 16 | One 32-cell, 40-period trajectory with the released pressure and paired initialization |
| [Initial surface](results/static.tsv) | 1,536 | One assessment of an undisturbed layout with the original seeding |
| [Initial surface with paired offsets](results/paired.tsv) | 1,536 | The same seeded cases with opposite horizontal offsets in each vertical pair |
| [Still water with paired offsets](results/paired-balance.tsv) | 20 | Both pressure estimates using the modified placement |
| [Nonlinear reference](results/reference.tsv) | 48 | One amplitude and resolution, with endpoint and worst sampled drifts |
| [Paired summaries](results/summary.tsv) | 1,051 | One statistic across matched trajectories |
| [Short controls](results/controls.tsv) | 154 | A speed or error comparison in one control group |
| [Predicted noise](results/noise.tsv) | 12 | A variance calculation and measurement over 128 layouts |
| [Predicted noise with paired offsets](results/paired-noise.tsv) | 12 | The prediction for opposite offsets and comparisons by common seed |
| [Still-water comparisons](results/layout.tsv) | 18 | Changes after pairing or switching pressure estimates |

To regenerate the summaries, [wave plot](../../docs/damping.svg) and [depth plot](../../docs/depth-noise.svg) from the first eleven input tables, run the following from the repository root. Use [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22) and the [usual compiler setup](../../README.md#getting-started). The command requires a new destination.

```sh
mkdir -p .work
sh research/damping/report.sh tables .work/replot
for file in summary controls noise paired-noise layout
do
    cmp "research/damping/results/$file.tsv" ".work/replot/$file.tsv" || exit 1
done
cmp docs/damping.svg .work/replot/damping.svg
cmp docs/depth-noise.svg .work/replot/depth-noise.svg
```

The reader checks pressure coverage, the complete case design and the energy and mode identities at the retained endpoints. It recomputes the contrasts from the individual runs. This is a check of the reduction and plot, independent of a solver run.

## Repeat the simulations

Use a Git checkout with both solver tags available locally. The build checks both commit IDs, stages the tagged solver in a private temporary directory and uses the [locked test dependency](package.lock). The first build needs access to Blood's `verify` package if it is absent from the local package cache. The standalone library ZIP lacks the Git history and the research drivers.

| Source | Pinned commit |
| --- | --- |
| [v1.2.1](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.2.1) | `9da4b756ff0fbac4ce547fc2a93025d01415a5b2` |
| [v1.2.0](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.2.0) | `12e8f06b4102c54589eca3ff5d5b6410df01572f` |

The example starts with one 32-cell APIC case at $A/h=0.48$. It runs both position rules, the unmodified v1.2.1 driver, the zero-defect control, both velocity variants and all four reference resolutions. The last argument is the worker count. It defaults to one. Use `sh`, `awk`, `patch`, `git`, `tar` and an `xargs` with `-P`. Choose an unused output directory for each run.

```sh
mkdir -p .work
sh research/damping/run.sh sample .work/wave-sample 2
```

For the complete panel allow several hours. The [main cases](cases.txt), [independent pressure cases](height.txt) and [reserved channel cases](reserved.txt) contain one row per layout and setting, with the fields `panel n seed method intervals A_over_L zero_control`. The following counts include controls. Layouts recur across comparisons.

- **772 long particle runs** of 40 periods each. Of these, 188 compare the original driver fields. The other 584 supply the channel tables.
- **80 still-water runs** and **192 square-tank runs**. The still-water tests include 40 repeats using the new placement, eight with no jitter. Each square-tank invocation executes four modes. Thus 900 particle jobs produce 1,044 trajectories.
- **48 potential-flow references** spanning 12 amplitudes and four resolutions.
- **3,072 static measurements** in two additional processes, half with the original offsets and half with paired offsets. Each takes a single step to retrieve the pre-advection inputs to the pressure solve. The static study uses 128 seeds across 12 configurations.

```sh
sh research/damping/run.sh full .work/wave-study 4
for file in observations transport surface column seeding balance square static paired paired-balance reference summary controls noise paired-noise layout
do
    cmp "research/damping/results/$file.tsv" ".work/wave-study/report/$file.tsv" || exit 1
done
cmp docs/damping.svg .work/wave-study/report/damping.svg
cmp docs/depth-noise.svg .work/wave-study/report/depth-noise.svg
```

The run creates `bin`, `workers`, `cases.txt`, `jobs`, `references`, per-window CSVs in `data` and the derived tables in `report`. The raw channel files have one row per period, the still-water files have one per run and the square-tank files have four modes per case. The one-step inputs are in `data/static.tsv` and `data/paired.tsv`. The full report also contains `damping.svg` and `depth-noise.svg`. The sample run only reports its available comparisons. The scripts reject an incomplete case list, unfinished trajectory, existing target file or mismatched control. Worker scripts are copied once before the run. Do not modify a live run directory. Results from different compilers or processors can differ in final digits or diverge over long trajectories. A byte comparison is meaningful on a matching build. For other systems compare the signs, ranges and scale of paired effects as well.

### Verify the archived control

Optionally supply the unpacked [v1.2.1 measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) to the report script. Its ZIP has SHA-256 `7e15062105c3851b1f74c4fe20edb5b27fb423b9b4d3dca06599e232c53614fb`. The long-run comparison reads `bench/motion/pressure` and `bench/motion/updated`. The first directory uses the prior position rule with the v1.2.1 pressure heights. The second uses both current rules.

```sh
sh research/damping/report.sh .work/wave-study .work/checked \
  .work/Deluge-v1.2.1-Measurements
```

The [study record](RECORD.md#identifying-the-raw-files) also gives a checksum for the combined data. The 25 release fields, including their decimal representations, must agree in every window. Additional archived velocity diagnostics lie beyond those fields. All main current trajectories are also checked against the uninstrumented release. Each ordinary pressure-experiment run is checked against a clean build of the corresponding rule. The optional check also compares the 24 square-tank control files with the archive’s `updated/mode-*.csv` files byte for byte.

## Reading the columns

All TSVs have a header. In the channel tables, values with a shared `panel`, `cells`, `seed`, `method`, `intervals` and `A_over_L` form one matched case. `cells` counts cells along the tank. `A_over_h` is the nominal amplitude in grid cells. `rule` is `prior`, `current` or `zero`. The `variant` identifies the experiment. `base` means the observed solver and `transport` adds the velocity update. `trace` measures pressure depth without modifying it. `unit` and `nominal` target one surface coefficient. `column` uses the depth over the whole column. `stock` identifies the unchanged v1.2.1 driver in the reserved set. Its five unmeasured diagnostics are `NA`. The `seeded` variant uses the original pressure solver with paired horizontal offsets. Its rows stop at `height_drift`.

| Fields | Meaning |
| --- | --- |
| `steps` | Solver steps through the last sampled window |
| `h1`, `h10`, `h20`, `h30`, `h40` | Harmonic displacement amplitude in each indicated window, percent of the initial target |
| `half_range`, `phase` | Final sampled half-range in percent and unwrapped phase in cycles, positive for lead |
| `peak`, `fast` | Maximum speed in units of $A\omega$ and largest simultaneous count above twice that unit |
| `transverse_rms`, `height_drift` | Largest transverse RMS speed in the same units and largest absolute drift of mean marker height in cells |
| `H`, `V`, `mode_change` | Endpoint projections and change in $H^2+V^2$ |
| `K`, `affine`, `total` | Endpoint translational and affine energies, then change including gravity, all relative to initial kinetic energy |
| `scatter` through `direct_height`, `incoming` through `direct` | Cumulative [operation budgets](METHODS.md#kinetic-and-gravitational-accounting) and same-input contrasts |
| `closure`, `mode_closure` | Maximum absolute residual over all step prefixes |
| `changed_velocity` | Marker-steps with a stored velocity different in either shifted branch from the no-shift branch |
| `columns` through `bulk_rms` | [Pressure occupancy and marker support](METHODS.md#geometry-and-divergence) accumulated before movement |
| `interior`, `skipped`, `centre`, `linear`, `spline` | Sampled and excluded cell-times, then three RMS divergences in inverse seconds |
| `added_K`, `peak_increment`, `skipped` in the transport table | Cumulative normalized kinetic change of the velocity update alone, maximum proposed increment in units of $A\omega$, skipped marker-steps |
| `gain`, `unit_work`, `nominal_work` | Untapered pressure gain and the two [linear work estimates](HEIGHT.md), using the actual applied cut |
| `columns`, `resolved`, `clipped` in the surface table | Column-times, subset available for correction and subset clipped |
| `peak_cut`, `rms_residual`, `max_residual` | Largest applied change of a cut and discrepancies between requested and realized first coefficient, in cells |
| `columns` through `mean_drift` in the column table | Column-times, resolved subset, clipped subset, largest change of cut, largest change of mean depth from rounding and clipping in cells |
| `max_level`, `max_energy_drift` | Largest absolute mean level in units of $L$ and absolute departure of the reference energy ratio from unity at period ends |

In [summary.tsv](results/summary.tsv), `from` is the starting policy and `to` the comparison. The default metric is **to minus from**, calculated before sorting. `error_h`, `error_a` and `error_p` difference the absolute errors in harmonic, half-range and phase against the fine reference. Negative means closer. `abs_gap` takes the magnitude of the harmonic difference. `gap_change` compares that magnitude under an intervention with its paired value under the ordinary pressure rule and velocity update. Negative means the two position policies agree more closely. `prior_h`, `current_h` and names ending in `_start` or `_end` give individual endpoints. `off` and `turnover` are percentages of all column-times. `ratio_end` is linear RMS divergence divided by spline RMS divergence.

`stagger` and `harmonic_square` are [time-sampling checks](METHODS.md#sensitivity-to-sampling-time). `direct` averages the two trajectory sums. `history` subtracts this average from the difference of the mode changes. `history_margin` compares their magnitudes. `work_miss` is the absolute difference between the paired changes in $J$ and the nominal work estimate. `original` selects the original 32-cell archive cases. `gap48_minus_gap72` and `abs48_minus_abs72` compare the two heights within a fixed seed, grid and transfer. `largest_drop` uses adjacent absolute gaps in the specified scan, with `drop_ends_at` giving the upper amplitude of that interval. The scan spacing is uneven. `steepest_ends_at` repeats the comparison after dividing by interval width. Both use the first maximum if tied.

For even counts the median averages the two central observations. Signs use unrounded values. The same seeds recur across the design. A sign count describes the sample, without assigning a probability to a new solver, grid or scene.

### Short controls and static noise

[Still water](results/balance.tsv) and [square tanks](results/square.tsv) store the release (`base-`) and the whole-column intervention (`new-`) in each row. Both use the current position rule. Deluge initializes each case once per variant with the same layout. The last five fields describe the new estimate. The tests use the [release drivers](../../demos/waves/).

| Field | Units and meaning |
| --- | --- |
| `head_rms_cells`, `head_max_cells` | RMS and maximum absolute error from a hydrostatic head of half a cell after the first projection, in cells |
| `first_speed`, `peak_speed`, `peak_step`, `peak_sideways` | First and largest marker speeds, the step at the peak and the largest transverse speed. Speeds are in m/s |
| `peak_rms`, `mean_rms`, `last_rms` | Peak, step mean and final RMS over marker speeds, in m/s |
| `depth_quarters`, `mx`, `my` | Square-tank depth in quarters of the side length and horizontal cosine orders |
| `period_seconds`, `crossings`, `period_ratio` | Linear period in seconds, number of the first three zero crossings found, and measured period relative to linear |
| `harmonic_amplitude`, `phase_cycles`, `max_speed_ratio` | Final-window strength divided by target, phase relative to linear and largest speed divided by the predicted maximum for the mode |

In [controls.tsv](results/controls.tsv), square-tank period and harmonic metrics are **absolute deviations from one multiplied by 100**. Phase is absolute in cycles. Other metrics keep their original units. `base_median` and `new_median` use the two sets of values. The min, median, max and sign counts use the within-pair changes. A run with fewer than three crossings has no valid period. `missing` counts those pairs and `n` counts used pairs. The period and [timing model](../../docs/ACCURACY.md#how-much-of-the-amplitude-change-follows-from-timing) require both periods. The other observables are kept. Subgroups overlap.

The extra square-tank diagnostics use percentage points. `harmonic_points` gives the signed change in the measured harmonic, `timing_points` the change expected for two lossless sines with the measured period ratios and the same initial velocity. `residual_points` subtracts predicted from observed amplitude within each arm and compares the residuals. `abs_miss` takes the absolute value of that last paired difference. It has no single-arm value, so both arm medians read `NA`.

[Static rows](results/static.tsv) give the local and modified mean biases in cells and spatial means of products in cells squared. `local_ms` and `new_ms` remove each plane's mean. `deposit_ms` and `retained_ms` measure the two components of the modified field. `cross` is their product averaged over the plane. `max_residual` is the largest pointwise discrepancy from their sum in cells. The [noise table](results/noise.tsv) uses the [derived prediction](NOISE.md#calculation) with `deviation_percent` equal to $100(\mathrm{deposit\ RMS}/\mathrm{prediction}-1)$. `ms_residual` checks the average squared error including twice the covariance. `increases` counts higher centred mean-square error than the local estimate on the same seeded plane.

### Paired marker placement

[Paired surfaces](results/paired.tsv) have the static schema plus `horizontal_pairs`, the number of vertical pairs in one trial. Each pair shares a horizontal subcell centre. The [placement](pairing.blood) changes the upper marker's horizontal offsets once, immediately after seeding. The [new noise table](results/paired-noise.tsv) adds `deposit_lower`, `local_lower` and `new_lower`. They count layouts with a smaller squared deviation for each estimate than with the original placement on that same seed. The `increases` field still compares the modified and local estimates **within** a layout.

[Paired still water](results/paired-balance.tsv) has the same schema and case order as [the original control](results/balance.tsv). The report checks agreement on all four regular comparisons. In [layout.tsv](results/layout.tsv) each contrast uses the 16 jittered pairs. The labels `original` and `paired` denote the initial offsets, `local` and `column` the pressure heights. Reported changes are **to minus from** in the original units. Head errors are in cells and speeds are in m/s. Given the same seed, compare the two placement methods within each pressure rule, then compare the two pressure rules on the paired layout.

The [moving test](results/seeding.tsv) calls the same [initial velocity function](../../demos/waves/main.blood) twice, first on the original positions and then on the [paired positions](paired_wave.blood). The extra step occurs only at initialization in the private driver. Compare `base-current` with `seeded-current` at 32 cells in [summary.tsv](results/summary.tsv). The four regular controls check all 25 original fields in each of the 40 periods. They have zero jitter, so changing the offset rule should make no difference.
