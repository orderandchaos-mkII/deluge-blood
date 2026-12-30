# What was checked

[Results](README.md) · [Run the tests](REPRODUCE.md) · [Methods](METHODS.md) · [Inputs](inputs.sh)

## Order of decisions

These are local research notes dated 30 December 2026. The [first plan](PLAN.md) describes development grids and reserved grids. The [selection log](DEVELOPMENT.md) includes failed changes to the pressure mask, velocity transfer and support rule. We chose one combination and saved the [confirmation protocol](CONFIRMATION.md) and [fingerprints](FROZEN.sha256) before opening the reserved results. The checksums detect subsequent differences relative to a list. They cannot establish external preregistration.

The [cube](cube/PLAN.md), [tracking](paths/PLAN.md), [no-shift control](paths/CONTROL.md), [passive dye](paths/dye/PLAN.md) and [waves](waves/PLAN.md) extend the selected method. We increased the Fourier truncation after the first reference calculation fell short. We retained the lower orders and checked agreement before using the reference. The [clock](waves/CLOCK.md), [sampling](waves/SAMPLING.md) and [interpolation](cube/BLEND.md) analyses respond to weaknesses found in those results. The [large grids](REFINEMENT.md) extend the one-roll case. The [settings analysis](SETTINGS.md) reuses observations. Its [follow-up](steps/PLAN.md) uses v1.2.3 alone. None of these controls changes the original selection.

## Implementation and replay

We built v1.2.3 from commit `a8f4591673dee9df46d514628acce81c1624a735` in fresh workspaces. The [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22) build on Apple silicon passed 236 guarded native tests in the trial workspace and 229 in the pristine workspace. The longer path and passive tracer programs also ran their own guarded tests. Separate driver patches enable the comparisons against the original library. The pristine workspace never patches `fluid/`.

Every recorded baseline field from the instrumented workspace matched its pristine counterpart byte for byte. The comparison covers 7,412 rows in 206 trajectories. The independent release interpolation replay matched 24 of 24 rows. The control, tracer, standing-wave and clock replays also matched the saved observations exactly.

We changed a shell launcher during early replays. Shell processes already reading that file returned errors after assembling their final tables. A completed table on its own was insufficient evidence that its runner succeeded. We repeated the checks from fixed copies. The final full replay exited successfully. All eight groups matched byte for byte on the same machine, covering 850 solver trajectories, 23,248 observations and eight additional reference checks.

The [settings follow-up](steps/PLAN.md) added 352 trajectories with the unmodified library. The original 2,304 standing-wave samples and eight rotating observations shared between the studies matched exactly. After seeing the results we added two descriptive comparisons to show all six pairings of the four rotating settings. We verified that the original 96 summary rows, all decisions and all individual results were unchanged.

Across the main study, settings follow-up, interpolation check and two largest grids we saved 41,992 observations from 1,222 trajectories plus eight reference checks. These counts include deliberate repeats such as the shared lattice runs. They exclude the separate replay and benchmarking executions. The [reproduction notes](REPRODUCE.md#run-the-simulations) break down the groups.

## Cross-checking the report

We compiled the analysis with Blood 0.0.22 on macOS arm64 and Ubuntu 24.04 arm64 (8172ba85, clang 18.1.3). Both builds passed lint and 11 guarded native tests. With the same observations, all 26 report files including both charts matched byte for byte. This compares the analysis on two systems. The Deluge simulations and timers ran on macOS.

The [negative tests](negative.sh) bypassed the checksum check and changed one measurement at a time. Both builds rejected all 15 cases, including a swapped wave sign, a different initial speed, a failed reference check, a passive tracer changing the main solution and a mislabelled timing. After restoring the observations we recovered identical reports. The macOS 0.0.26 analysis also passed these tests against its own output.

The [reference sensitivity check](nonlinear/PLAN.md) followed a near tie in the step comparison. We then added a [second-harmonic check](nonlinear/README.md#a-check-on-a-different-harmonic) of the reference. All five supplementary tables matched byte for byte between macOS and Linux with Blood 0.0.22. On macOS with 0.0.26 every ranking, count and criterion agreed. The largest absolute difference across numeric fields of the [individual scores](nonlinear/results/pairs.tsv) was below 4.41 × 10⁻¹⁶. The ratio of small errors in the second-harmonic check differed by less than 4.53 × 10⁻⁸. One ranking changed when switching from linear to nonlinear theory with either compiler.

The [guide](guide/main.blood) reads the checked rotation and standing-wave tables. We tested it with JavaScript disabled, checked the 16 combinations of flow and placement and the 24 combinations of force, placement and reference against all 160 displayed rows, and inspected layouts from 320 to 1,250 pixels wide. Blood 0.0.22 and 0.0.26 produced identical HTML on macOS. The wave panel displays extra digits for changes small enough to look like a tie.

## Blood 0.0.26 check

We also tested a separate macOS arm64 copy of [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) (26b18274, store vintage 33f2e756). The archive matched SHA-256 `d057a989731a975d68da322a5cee546b72dff5a0553ae9a7df0bf3cdbe2bf028`. In the isolated solver workspace we updated the test dependency to `verify` at `5e39bf1df33b6f948a10ad29dc8060682bf0233d`. No source was migrated.

The preview command `blood rewrite --to 0.0.26 --from 0.0.22` proposed no edits for the analysis, trial drivers, path or dye workspace. It noted a change to `std.Tape` in an existing property test. That file contains no calls to `reject` or `assume`. Frozen lint found no project issues. The 236 guarded solver tests, the path and dye checks and the analysis tests passed.

We compared all fields in the following samples from 0.0.26 with the results of 0.0.22. The last column is a bound rounded upwards on the largest absolute change across numeric entries in each file. Rows with a textual difference are counted even if the change was tiny.

| Sample | Rows differing / checked | Largest change below |
| --- | ---: | ---: |
| Rotating boxes at 24 cells, h/4, lattice and seed 8209, four flows, release and trial | 64 / 64 | 1.12 × 10⁻¹⁶ |
| Independent cube reference checks at all widths and times | 8 / 8 | 5.56 × 10⁻¹⁷ |
| 16-cell cube at both times, all layouts, release and trial | 16 / 18 | 1.12 × 10⁻¹⁶ |
| 16-cell path and dye control, all layouts, all times | 48 / 48 | 1.69 × 10⁻¹⁴ |
| 16-cell waves, both depths, three forces, lattice and seed 15787, all signs and both solvers | 3,868 / 4,608 | 2.23 × 10⁻¹⁴ |

The largest absolute difference was in a normalized height observation. Every nonnumeric field agreed. This is a sample of the measurements, including a fresh computation of the independent cube reference. It cannot establish equality of the complete evolving solver state, cross-platform bitwise identity or compatibility of every library feature.

### Reprocessing the saved data

Running the newer compiler on **the same stored observations** is a different check. Both SVGs, decisions and comparison counts agreed. Nine wave-related files changed numerically. The maximum change in the detailed wave or clock comparisons was below 2.67 × 10⁻¹⁶. A derived ratio was more sensitive. For the two regular capillary cases with the waterline at a cell face, the median paired reduction in the forward-shift slope discrepancy changed by less than 8.57 × 10⁻⁹ around a value of −704.99. Its tiny baseline makes the ratio a poor measure of practical importance. The [wave summary](results/wave-summary.tsv) includes the original discrepancies in the row labelled `capillary`, `regular`, `face`, `slope_forward`.
