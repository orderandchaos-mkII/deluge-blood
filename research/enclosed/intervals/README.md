# How often can the time step change?

[Plan and exact velocity](PLAN.md) · [Reset controls](RESETS.md) · [Measurements](results/observations.tsv) · [Reproduce](#reproduce)

**Prefer a fixed interval that respects the transport bound.** In this horizontal roll, switching between a short and a long interval on every step raised both marker and grid velocity errors in all 24 matched cases, whichever interval came first. Switching every eight steps also raised both errors in 18 cases. The other six had the highest viscosity. There the blocks improved both errors on both grids.

The [full-box solver](../../../fluid/enclosed.blood) uses two time levels for marker motion, velocity and affine transfer. It starts again with one time level whenever the interval changes. The regular free-surface solver follows a different update. These observations apply to filled tanks with free-slip walls and the tested schedules.

## Why energy can mislead

Consider 32 cells across and viscosity 1/256 m²/s. The exact flow retains **73.46%** of its starting kinetic energy at two seconds. Taking eight short steps followed by eight long steps brings the energy close to that target but increases both velocity errors. Each entry below is a separate median across a lattice and two stratified layouts. Starts include the first step.

| Schedule | Starts in 256 steps | Energy left | Absolute gap, points | Marker error | Face error |
| --- | ---: | ---: | ---: | ---: | ---: |
| Fixed | 1 | 74.46% | 1.00 | 1.17% | 1.26% |
| Blocks, short first | 32 | 73.49% | 0.04 | 1.33% | 1.34% |
| Blocks, long first | 32 | 73.51% | 0.06 | 1.32% | 1.33% |
| Alternating, short first | 256 | 69.87% | 3.59 | 4.46% | 4.52% |
| Alternating, long first | 256 | 69.89% | 3.57 | 4.45% | 4.51% |

Energy left divides the mean of half the squared marker speed by its initial value. Its absolute gap is taken **before** combining layouts. A median absolute gap can differ from the difference of the displayed medians. We measure vector errors on the markers at their current positions and independently on all interior grid faces. The [probe](probe.blood.in) also records separate contributions from speed and direction, checks that their squares sum to the squared marker error and samples the analytic field at the simulated positions. Energy cannot detect a reversal of direction.

## Holding the step count and final time fixed

Use the analytic Taylor–Green velocity from [Lowery and Reynolds, equations 4-5a–c](https://web.stanford.edu/group/tfsa/TF_reports/TF-026_Lowery.pdf#page=70), on a half wavelength between free-slip walls. The [derivation](PLAN.md) gives the exact decay for this setting. At zero viscosity the reference is steady Euler flow. Increasing viscosity changes the target.

The [fixed-step results](results/medians.tsv) show why a single energy value cannot characterise the solver. At viscosity 1/256, refining the grid cut both velocity errors even though the absolute energy gap grew. These cases use a different rotation plane, grids and layouts from the [15-case comparison](../README.md#does-retained-energy-measure-velocity-accuracy).

| Viscosity, m²/s | Target | 16 cells, energy | 32 cells, energy | 16 cells, marker error | 32 cells, marker error |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0 | 100.00% | 95.82% | 99.34% | 2.16% | 0.45% |
| 1/1024 | 92.58% | 89.61% | 92.43% | 1.84% | 0.51% |
| 1/256 | 73.46% | 73.35% | 74.46% | 1.84% | 1.17% |
| 1/128 | 53.96% | 56.16% | 55.71% | 3.18% | 2.07% |

All five schedules cover two seconds in 128 steps on the smaller grid and 256 on the larger one. The four variable schedules use equal counts of steps at 50% and 150% of the fixed interval. All intervals and observation times have exact binary representations. The [paired counts](results/comparisons.tsv) use all 24 combinations of grid, viscosity and layout at time 2. Reversing the short and long order changed none of the win or loss signs. For each order, the blocks had a smaller energy gap in nine cases, three of which had larger marker errors. Alternating had a smaller gap in three cases, all with larger marker errors. These are related comparisons on one smooth flow.

## Is the cost coming from the interval change?

We repeated the experiment at a constant interval with [two separate controls](RESETS.md) in a temporary build. Reset forced the same startup path used on an interval change. This removed the two-step prediction and affine history from that update, restored a full projection interval and omitted one pending volume correction. No shift kept the two-step update and zeroed only that pending displacement. All 96 Fixed observations matched in the control build.

The [differences](results/control-pairs.tsv) below are **means of signed changes in percentage points** over the same 24 combinations at time 2. Positive means a larger error. Counts in parentheses give the number of cases with a larger error. Each line compares a control with Fixed.

| Intervention at constant interval | Marker error | Face error | Absolute energy gap |
| --- | ---: | ---: | ---: |
| Reset every eight steps | +0.514 (18) | +0.444 (17) | +0.678 (15) |
| No shift every eight steps | −0.006 (6) | −0.010 (5) | +0.012 (15) |
| Reset every step | +4.159 (24) | +4.230 (24) | +4.749 (21) |
| No shift every step | −0.015 (9) | −0.058 (9) | +0.361 (19) |

On average, forcing a startup every step raised marker error by **4.159 points**. Alternating the interval as well added another 1.073 points starting short and 1.038 points starting long, with the same reset count. Changing the interval made the errors worse even relative to the forced startup in every one of those cases. Suppressing the displacement alone did little to the average velocity errors. The controls cannot separate extrapolation, affine transfer and projection interval from one another.

For the 32-cell, 1/256 example, [median marker error](results/control-medians.tsv) went from 1.17% to 3.69% with resets every step and to 4.46% with alternating steps starting short. This comparison uses the same physical duration and particle count throughout.

## Can we keep the history when the interval changes?

**The trial failed its acceptance criteria and remains outside the library.** We integrated a linear velocity predictor over the actual interval. For the velocity and affine update we used the variable-step backward difference coefficients from [Li and Liao, equation 1.4](https://arxiv.org/pdf/2201.00527#page=2). The [plan](RATIOS.md) shows how the coefficients enter the particle and affine update. A stability result for the underlying time formula does not establish stability for Deluge.

Both arms now run the same short and long intervals. The public solver restarts at a change. The trial retains history and adjusts the coefficients. In addition to the 3:1 schedules above we tested a milder [5:3 ratio](mild.diff) using 75% and 125% of the mean interval. Each schedule must improve **both** marker and grid velocity in at least 18 of 24 pairs for blocks or all 24 for alternating intervals. No within-viscosity median velocity error ratio may exceed 1.05.

The [paired ratios](results/ratio-comparison.tsv) divide trial error by public error on each matched case, then take the median. Lower than one means smaller error. Worst group is the largest of eight medians, one for each velocity measure at each viscosity with six combinations of grid and marker layout. The [decision table](results/ratio-gates.tsv) shows the outcomes. The [analysis](ratio-scores.blood.in) applies thresholds before rounding.

| Long / short | Schedule | Both lower | Marker ratio | Grid ratio | Energy gap lower | Worst group | Passed |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| 3:1 | Blocks, short first | 18/24 | 0.632 | 0.637 | 15/24 | 1.131 | No |
| 3:1 | Blocks, long first | 18/24 | 0.655 | 0.662 | 15/24 | 1.116 | No |
| 3:1 | Alternating, short first | 24/24 | 0.224 | 0.200 | 21/24 | 0.599 | Yes |
| 3:1 | Alternating, long first | 24/24 | 0.217 | 0.192 | 21/24 | 0.608 | Yes |
| 5:3 | Blocks, short first | 18/24 | 0.664 | 0.676 | 15/24 | 1.121 | No |
| 5:3 | Blocks, long first | 18/24 | 0.678 | 0.685 | 15/24 | 1.113 | No |
| 5:3 | Alternating, short first | 24/24 | 0.241 | 0.218 | 21/24 | 0.708 | Yes |
| 5:3 | Alternating, long first | 24/24 | 0.236 | 0.213 | 21/24 | 0.721 | Yes |

The variable coefficients improved both velocity measures in all **96 alternating pairs**. On the blocks, both errors fell in 72 of 96 pairs. All [24 exceptions](results/ratio-losses.tsv) were at 1/128 m²/s. The large group differences persisted with the milder change. The numbers give no basis for assuming that resetting less often always improves this solver.

On the 32-cell grid at seed 99191 and viscosity 1/128, taking blocks of short steps first at 3:1 raised marker error from 1.81% to 2.07% and grid error from 1.91% to 2.20%. Changing only the schedule to alternating intervals, the candidate reduced marker error from 3.25% to 2.03%. Its absolute energy gap still grew from 1.03 to 1.70 points in that example.

The largest **ratio** of energy gaps was 33.83. This compares a gap of just 0.029 points with 0.992 points on the 32-cell grid at seed 73019, 1/256 viscosity and 3:1 blocks starting short. Read the actual errors as well as ratios with small denominators.

All steps completed. Each trial repeated all 96 fixed observations exactly. Inspect the [3:1 candidate](results/trial3.tsv) against the [original arm](results/observations.tsv), and the [5:3 candidate](results/trial5.tsv) against the [matching public arm](results/public5.tsv). The full experiment uses preselected sequences of intervals, with no adaptive controller. It says little about irregular time steps, long-term stability, other flow families or turbulence.

## Reproduce

Run from the repository root with [the pinned tools](../../../API.md#installing-in-a-blood-project). The short check reads the stored observations and re-creates the summary tables without simulating fluid. Use a separate output directory for each step.

```sh
r=research/enclosed/intervals
out=$(mktemp -d)
sh "$r/report.sh" tables "$out/tables"

# Three groups of runs, each using an isolated build.
export JOBS=3
sh "$r/run.sh" "$out/main"
sh "$r/controls.sh" "$out/control"
sh "$r/ratio.sh" "$out/ratios"
sh "$r/report.sh" "$out/main" "$out/fresh" "$out/control" "$out/ratios"
for name in medians comparisons control-medians control-pairs ratio-comparison ratio-losses ratio-gates
do
    cmp "$out/tables/$name.tsv" "$out/fresh/$name.tsv"
done
```

Each client uses the serial solver. `JOBS` runs independent groups concurrently. The [measurement plan](PLAN.md), [reset plan](RESETS.md) and [coefficient plan](RATIOS.md) came in that order. Each later experiment used knowledge of the preceding results. The [controls](controls.diff) call a [temporary helper](restart.blood.in) and the [coefficient trial](ratio.diff) changes only copied sources. The original [input hashes](PLAN.sha256) cover the enclosed integrator and the main solver file. The other library files come from the checkout. To reproduce this study use the same revision as the report.

On an M2 Max with Blood 0.0.22 we ran all five sets twice. All 2,400 observation rows were byte-identical on repeat. Each set contains the same 96 fixed controls from 24 cases sampled at four times. The remaining 1,920 rows cover the variable schedules and the experimental controls. The repeats check consistency and do not add independent statistical samples. Across platforms and compiler versions, review any differences before interpreting a checksum mismatch.

Recomputing the seven summary tables and the guide from the same observations with Blood 0.0.26 on this Mac produced identical bytes to 0.0.22. This check uses the same recorded simulations.

The [offline guide](../../vortex/REPRODUCE.md#check-the-saved-results) displays the primary measurements under **Step changes**. Its bars compare marker or face errors on a common 0–12% scale. The v1.2.3 standalone archive has only the four sections that can be regenerated from the original experiment.
