# Which change hurt the wave?

[Download the wave guide](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Wave-Diagnostics.html) · [Design](PLAN.md) · [Measurements](results/groups.tsv) · [Paired differences](results/contrasts.tsv) · [Decision table](results/screen.tsv) · [Prediction at new depths](mode/README.md)

**Keep the existing water step.** The [enclosed-tank trial](../vortex/README.md) helped velocity in a full box but sometimes made the height of a small standing wave less accurate. We separated the changes in an isolated build. Extrapolating the position alone damped one component of the wave. Updating both velocity and its local slopes removed much of that effect. Other discrepancies remained. None of eight alternatives met all the criteria for further validation.

## What we measured

Start with a level waterline, push the liquid one way, repeat with the opposite push, then leave it at rest. A genuine response to the small push should reverse with it. A bias due to the initial placement of markers can affect both launches in the same direction.

* The [original 36 settings](../vortex/waves/PLAN.md) cover a 1 cm tank, 16 and 24 cells along its length, depths of half the length and half a cell deeper, gravity, surface tension and both together. Each combination has one lattice and two stratified layouts with seeds 15787 and 437879. The inviscid wave amplitude is 0.005 times tank length. Viscosity is off and pressure settings are tighter than the ordinary water preset.
* Each setting has three launches, nine schemes and 64 observations per launch over one linear period. That gives **972 trajectories and 62,208 records**. The [patch](components.diff) applies to a temporary copy of v1.2.3 with [research hooks](../vortex/probes.diff). We never run `EnclosedFlow` on these partial tanks.
* Height is the change from the starting first surface moment, divided by the nominal wave amplitude. We compare against the [nonlinear reference](../vortex/nonlinear/README.md) and also score [linear theory, equation 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf#page=1). The main score is RMS over both nonzero launches and all 64 times. The rest launch stays separate.
* The reversing part is half the difference between launches. The common part is half their sum. Subtract the positive reference from the reversing part. The two mean squared errors add to the total mean squared error in each group. The [scorer](scores/main.blood) checks this identity, initial and sampling conditions, residuals and travel limits. The endpoint replays match all 13,824 original records. Rescoring the endpoint height and velocity moments reproduces the previous RMS values within 2 × 10⁻¹³.

## Height discrepancy

Each cell gives the median as a percentage of amplitude, then the number of **strict improvements over v1.2.3** out of twelve. Lower error is better. The order of the rows matters. The [design](PLAN.md) describes the exact comparisons.

| Method | Change | Gravity | Surface tension | Both |
| --- | --- | ---: | ---: | ---: |
| release | Original step | 3.402% | 3.520% | 2.224% |
| support | Release with prior interior support and extension of missing faces | 3.402% · 0 | 3.520% · 0 | 2.224% · 0 |
| drift | Move first, keep the ordinary mask, solve and gather at the new position | 3.309% · 11 | 3.471% · 10 | 2.227% · 9 |
| ab | Also extrapolate the position after startup | 3.257% · 4 | 3.677% · 2 | 2.718% · 1 |
| velocity | Also combine the last two velocities and shorten the grid interval | 3.287% · 8 | 3.914% · 3 | 2.871% · 4 |
| affine | Also combine the APIC slopes | 3.280% · 8 | 3.416% · 5 | 2.518% · 6 |
| history | Also apply prior interior support and extension | 3.280% · 8 | 3.416% · 5 | 2.518% · 6 |
| fixed | Release without the volume displacement | 2.728% · 3 | 3.710% · 3 | 2.094% · 2 |
| unshifted | History without the volume displacement | 2.698% · 6 | 3.505% · 4 | 2.270% · 1 |

We required lower medians for both total and reversing height error, at least seven paired improvements in total height, and no increase in median peak speed from rest, for **each** force group. A lower median can hide frequent losses. For example, removing the volume displacement from the release lowered the combined-force median while improving only two pairs.

The drift step came closest by count. However, the median gravity-only reversing error rose from 1.134% to 1.326%, and the combined-force median total error also rose. The increase in median speed from rest with surface tension alone was only 5.7 × 10⁻⁹ m/s. We kept the [predefined comparison](results/screen.tsv) and attach little physical significance to that tiny difference.

## What changed with both forces?

1. **Interior support had no measured effect.** After removing the method label, every saved field matched for release versus support and for affine versus history. That finding covers these quiet pools. A breaking surface could behave differently.
2. **Extrapolating position on its own lost height.** From drift to ab, height error rose in eleven pairs. Median reversing error rose from 1.205% to 1.872% and common error fell slightly, from 1.664% to 1.651%. The sine coefficient of the reversing residual decreased in all twelve pairs. Its median went from −0.835% to −2.196%. The cosine coefficient moved from −1.188% to −0.940%. These projections use the prescribed linear frequency. We checked a possible cause on [new depths and time steps](mode/README.md).
3. **The grid update and slopes matter together.** From ab to velocity the median height error rose, while the median of the individual differences was −0.028 percentage points. That step changes both deposited velocity and the effective time interval. Adding the slope history then improved ten pairs with a median difference of −0.294 percentage points. The complete trial still had six wins and a median paired change of +0.008 points against the release.
4. **Velocity tells a different story.** Across all three forces the complete trial lowered both full-field velocity error against linear theory and peak motion from rest in all 36 pairs. Only 19 improved in height. The [sampling check](../vortex/waves/SAMPLING.md) explains why velocity at the recorded clock can be misleading. It cannot settle how well the liquid moved.

These changes depend on the order in which we introduced them. They cannot separate every interaction. Adjacent depths, grids and seeds are related, and one weak mode over one period is a limited test of a free surface.

## Reproduce

Use the [pinned Blood 0.0.22 toolchain](../../README.md#getting-started) for byte comparisons. The first command checks the plans and compressed observations, rebuilds the scorer, then verifies all six tables and the [wave chart](mode/results/oscillator.svg). Open `$out/saved/wave-comparison.html` to compare measurements and predictions offline. Full replay also needs v1.2.3 available to Git. It checks the release and history signals against the original records.

Linux ARM64 on the same host also reproduced the six tables and chart with 0.0.22. With the same stored observations on macOS, Blood 0.0.26 reproduced the three main tables, SVG, offline HTML and every decision. It changed some final digits in the three oscillator tables. The largest absolute difference was below 1.81 × 10⁻¹⁶, in a median fractional error. The exact file check still fails on those differences.

```sh
r=research/wave-components
out=$(mktemp -d)
sh "$r/report.sh" tables "$out/saved"
sh "$r/build.sh" "$out/bin"
JOBS=3 sh "$r/run.sh" "$out/bin" "$out/waves"
sh "$r/build.sh" "$out/mode-bin" mode
JOBS=3 sh "$r/mode/run.sh" "$out/mode-bin" "$out/mode"
sh "$r/report.sh" "$out/waves" "$out/replay" "$out/mode/observations.tsv.gz"
diff -qr "$out/saved" "$out/replay"
```

For the original nine schemes alone, omit the mode build and run, and omit the final argument to the replay report. The two endpoint signals live in the [original study](../vortex/results/observations/waves.tsv.gz). This directory retains the [other seven](results/observations/) and the [new clock and depth runs](mode/results/observations.tsv.gz). In both studies `layers` or `half_layers` counts **half** cells of depth. The checksums identify the inputs used here. They cannot establish independent replication.
