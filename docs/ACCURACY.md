# Wave accuracy and still water

[Interactive comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Comparison.html) · [Measurements, code and checks](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) · [Run the tests](#reproduction) · [Previous release](TRANSFER.md)

The measurements below describe v1.2.1. See the [surface balance study](BALANCE.md) for the v1.2.3 change to very short distances at the waterline.

Deluge 1.2.1 changes how the solver estimates the liquid level for pressure and how it responds to small local volume errors near air. Both changes use the existing `ghost_surface` option, enabled by `Options.water()`. Separately, the optional FLIP velocity fit now reuses data across adjacent planes. The public options and their defaults are unchanged.

[![Phase and amplitude of a gravity wave with regular APIC at 32 cells over 100 periods](accuracy.svg)](#gravity-waves)

The methods below combine published work with derivations specific to this implementation. We give the assumptions next to the formulas and compare them with measurements. The long-wave coefficients, response to carried particle velocity, taper rule and volume correction are engineering work in Deluge. We have no independent replication or priority claim for them.

**Where to start.** For water use APIC and stratified sampling. With subcell pressure enabled, check both amplitude and local speed through the whole shot. For a long gravity wave, try filtered FLIP as well. Unfiltered 100% FLIP gave large speed spikes. Rebuild simulation caches when switching between releases.

| Question | Result in this study |
| --- | --- |
| [Does a level surface stay quieter?](#still-water) | Peak speeds fell in all 16 reserved pairs. The final RMS speed rose in ten. |
| [Do the waves arrive on time?](#waves-after-40-periods) | Median absolute phase error fell from 0.1332 to 0.0220 cycles. Final amplitude error increased in 20 of 28 pairs. |
| [Does this carry over to a square tank?](#square-tank) | Period errors fell in 87 of 96 comparisons. Harmonic amplitude errors fell in only 14. |
| [Can particles move too fast?](#fast-particles-with-flip) | Yes. In a 32-cell regular gravity wave, the fastest reached 7.09 times the reference speed with 100% unfiltered FLIP. With 98% FLIP it reached 1.30. |
| [How close are the experimental results?](#collapsing-column) | All 18 water configurations met the engineering tolerances. Four of six inviscid controls missed the height targets. |

[Gravity waves](#gravity-waves) · [Surface tension](#waves-with-surface-tension) · [Vortex](#rotating-tank) · [Drops](#drops-and-cavities) · [Splash](#splash-renders) · [CPU cost](#cost-of-the-velocity-fit) · [Model checking](#model-checking) · [Nonlinear reference](#how-much-lag-is-physical) · [Derivation](#why-a-pressure-filter-changes-the-period) · [Filter](#estimating-a-level-from-moving-markers)

## What was tested

The comparison uses [v1.2.0](https://github.com/orderandchaos-mkII/deluge-blood/tree/12e8f06b4102c54589eca3ff5d5b6410df01572f) and v1.2.1 with the same drivers, marker positions, step rules and measurement windows. In the channel and square tank, **APIC** carries affine velocity gradients. **98% FLIP** blends 98% of the particle update with 2% of the interpolated grid velocity. **Filtered FLIP** uses 100% FLIP with the local velocity fit at full strength. This is an explicit opt-in. The [transfer study](TRANSFER.md#the-velocity-filter) describes the fit and its limitations.

* **Development.** We used the previous release measurements, regular layouts, six jitter seeds and trial implementations to choose a single rule. No reference period, seed, resolution or scene identifier enters the surface estimator.
* **Held out.** We set aside eight new jitter seeds, two transfer methods and 44 paired channel runs. We also reserved 96 square-tank comparisons with a different geometry. We recorded the solver and driver digests before examining those results. Those transfer paths stayed fixed throughout the study. The archive includes the local design record, `design.md`, and `frozen.sha256`. This is an internal holdout, with no externally registered protocol.
* **Follow-up on FLIP.** Unfiltered FLIP showed high local speeds in the development runs. We [compared two further pressure rules](#which-pressure-rule-did-we-choose) on those runs. We fixed their sources, selection criteria and 12 new channel cases before looking at any of the latter. We selected the method on the development results. This change applies only to the part of FLIP velocity carried without the fit. The archive preserves the first candidate, both alternatives and their separate records under `bench/response/extension/`.
* **Checks outside that design.** The Taylor–Green vortex, rotating marker tests, capillary shapes, splash renders, collapsing column and timing runs answer separate questions. Only the column compares against a physical experiment here.

The units and reference differ between tests. The channel velocity scale is the maximum **vertical surface** velocity of the linear wave. In the square tank we use the maximum **total** speed of the linear mode. In both studies a single sample can exceed the ideal speed because of interface motion, nonlinearity and discretization. A smaller peak alone can also reflect damping.

For each paired comparison, count strict reductions in a stated error or magnitude. Medians describe the deterministic cases in that table. Repeated transfers and amplitudes share seed positions. They are correlated, so the counts do not estimate a population probability. `statistics.csv` gives all ranges, ties, median paired changes and identifiers for the largest results and changes. A lower raw amplitude or signed phase need not be an improvement.

## Held-out channel tests

The channel is 10 mm long, 1.25 mm across and half full. Each initially full cell contains eight equal-volume markers. Stratified sampling perturbs their positions with jitter 0.72. Both versions use midpoint advection, the multigrid preconditioner, subcell pressure boundaries and a step ceiling of $P/192$. Here $P$ is the linear gravity period. The [drivers](../demos/waves/) check the marker count throughout. Total marker volume stays fixed. Local sampling and the shape of the reconstructed liquid can change.

At 32 cells we used seeds 271828, 314159, 57721, 141421, 161803 and 173205. At 48 cells we used 223607 and 244949. We started each case separately from rest and from the velocity of the [standing wave](#initial-condition-and-measurement). The wave amplitudes were 1.5% and 2.5% of the length at 32 cells and 1.5% at 48. Each pair used the same number of steps at every reported endpoint.

### Still water

The [balance test](../demos/waves/balance.blood) measures the first pressure solve against the hydrostatic head of half a cell at the original top row. Over one period it measures the fastest marker and, at each step, the root mean square speed across all markers. The last sample is the first whole step reaching the end of the period, step 193 in these runs. Speeds below are in **mm/s**. Head errors are in thousandths of a cell. Values are median [minimum, maximum] across 16 pairs.

| Quantity | v1.2.0 | v1.2.1 | Lower in v1.2.1 |
| --- | ---: | ---: | ---: |
| Initial RMS head error | 11.61 [9.99, 14.62] | 8.51 [6.52, 9.37] | 16/16 |
| Initial maximum head error | 33.44 [30.40, 38.93] | 22.83 [20.15, 29.46] | 16/16 |
| Peak speed | 2.221 [1.981, 3.668] | 1.591 [1.298, 1.996] | 16/16 |
| Peak RMS speed | 0.1952 [0.1357, 0.2287] | 0.1440 [0.1045, 0.1678] | 16/16 |
| Mean of the step RMS speeds | 0.0946 [0.0578, 0.1145] | 0.0803 [0.0529, 0.1046] | 16/16 |
| Final RMS speed | 0.0540 [0.0375, 0.0760] | 0.0572 [0.0381, 0.0821] | 6/16 |

The initial disturbance is smaller. The final speed can be higher. The two regular 32-cell controls in v1.2.1 peaked below $1.9\times10^{-7}$ m/s. The jittered cloud represents a level surface only in a statistical sense. A method that forced every such sample to stay still might also suppress small real waves.

### Waves after 40 periods

The frequency of a finite-amplitude gravity wave differs from its linear value. We report both linear time and an [independent nonlinear solution](#how-much-lag-is-physical). Phase is measured in cycles. Amplitude is half the sampled range in the final period, expressed as a percentage of the initial target. Amplitude errors are absolute differences in percentage points. Speed units are $A\omega$. Each entry gives the median [minimum, maximum] across 28 pairs.

| Quantity | v1.2.0 | v1.2.1 | Lower in v1.2.1 |
| --- | ---: | ---: | ---: |
| Absolute phase vs. linear | 0.1468 [0.0775, 0.1908] | 0.0346 [0.0100, 0.0802] | 28/28 |
| Absolute phase error vs. nonlinear | 0.1332 [0.0690, 0.1671] | 0.0220 [0.0014, 0.0565] | 28/28 |
| Amplitude (%) | 95.81 [91.63, 108.51] | 91.93 [78.64, 102.33] | 19/28 |
| Amplitude error vs. linear | 5.62 [1.16, 8.51] | 8.07 [0.81, 21.36] | 9/28 |
| Amplitude error vs. nonlinear | 5.59 [1.12, 8.55] | 7.96 [0.77, 21.32] | 8/28 |
| First harmonic amplitude error vs. nonlinear | 5.69 [1.21, 8.59] | 7.93 [0.72, 21.33] | 8/28 |
| Peak speed | 1.304 [1.200, 1.375] | 1.223 [1.139, 1.490] | 23/28 |
| Peak absolute sideways speed | 0.131 [0.080, 0.260] | 0.115 [0.072, 0.340] | 18/28 |
| Peak RMS sideways speed | 0.00667 [0.00459, 0.01119] | 0.00571 [0.00398, 0.01181] | 26/28 |
| Largest absolute mean height change (cells) | 0.00541 [0.00316, 0.01045] | 0.00534 [0.00312, 0.01019] | 27/28 |

Every final phase lagged linear time. We found no phase wrap crossings between successive windows. The harmonic integral splits a step at the exact window boundary. Peaks, troughs and speed extrema use samples through the first step reaching each boundary, ending on step 7,681 in both versions. No particle exceeded twice the vertical surface speed in this set.

The largest amplitude loss was in the 32-cell filtered run with seed 161803 and $A/L=0.015$. Its final half-range was **78.64%**. In that case the [energy diagnostic](../demos/waves/sustained.blood) fell as low as 0.036 times the initial kinetic energy. The diagnostic includes the signed change of gravitational potential from the initial cloud. Small vertical shifts of the entire cloud can have a large effect in a low-energy wave. It is sensitive to both amplitude and volume redistribution, and omits surface energy. Across runs the median of the minima fell from 0.686 to 0.569. The highest recorded value fell from 1.196 to 1.133.

The breakdown shows why one resolution or one wave height is insufficient. Each column gives medians, with v1.2.0 first. The phase error below uses the nonlinear reference.

| Cells | A/L | Transfer | Pairs | Amplitude (%) | Absolute phase error |
| ---: | ---: | --- | ---: | ---: | ---: |
| 32 | 0.015 | APIC | 6 | 106.37 → 88.62 | 0.0972 → 0.0174 |
| 32 | 0.015 | Filtered FLIP | 6 | 96.63 → 81.27 | 0.1342 → 0.0149 |
| 32 | 0.025 | APIC | 6 | 92.61 → 92.64 | 0.1340 → 0.0220 |
| 32 | 0.025 | Filtered FLIP | 6 | 95.18 → 94.37 | 0.1648 → 0.0497 |
| 48 | 0.015 | APIC | 2 | 96.07 → 98.61 | 0.0713 → 0.0264 |
| 48 | 0.015 | Filtered FLIP | 2 | 96.95 → 102.28 | 0.0905 → 0.0206 |

The 48-cell runs use different seeds. This table alone cannot establish convergence.

### Comparing timing and amplitude together

We added the following diagnostic **after** seeing the tradeoff. In each full window take the two Fourier coefficients of the measured and reference signals. Write their magnitudes as $b,b_*$ and their phase difference in cycles as $\delta$. Orthogonality gives the relative $L^2$ error of the first-harmonic reconstructions over all 40 windows,

$$
E_1^2=\frac{\sum [(b-b_*)^2+4 b b_*\sin^2(\pi\delta)]}{\sum b_*^2}.
$$

The first term measures magnitude and the second measures angular separation. The median $E_1$ fell from **46.14% to 10.37%**, with lower error in 28/28 pairs. The magnitude component alone, taking the square root after summing, rose from 3.60% to 5.19% at the median. This diagnostic excludes higher harmonics, changes in the mean and motion away from the measured mode.

### Separating height and position corrections

These comparisons were added **after** the first paired results. We kept both rules fixed. In temporary builds we used just the new pressure-height construction or just the new response to local volume errors in the position update. The latter leaves velocity untouched during that correction, but moving a marker changes later transfers and pressures. Both mixed builds use the new schedule for the optional velocity fit.

For each amplitude use the 12 cases at 32 cells, six seeds and two transfers. These are medians. Errors use the nonlinear reference. Peak speed spans all 40 periods.

| $A/L$ | Change | Final amplitude (%) | Phase error (cycles) | Amplitude error (points) | Peak speed / $A\omega$ | $E_1$ |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 0.015 | v1.2.0 | 100.45 | 0.1148 | 6.03 | 1.246 | 0.4059 |
| 0.015 | Height only | 98.80 | 0.0165 | 3.81 | 1.192 | 0.0647 |
| 0.015 | Position only | 85.36 | 0.1187 | 14.60 | 1.232 | 0.4077 |
| 0.015 | Both | 84.71 | 0.0167 | 15.25 | 1.186 | 0.1127 |
| 0.025 | v1.2.0 | 93.53 | 0.1491 | 6.35 | 1.338 | 0.5129 |
| 0.025 | Height only | 95.76 | 0.0461 | 4.12 | 1.291 | 0.1613 |
| 0.025 | Position only | 90.88 | 0.1307 | 9.01 | 1.364 | 0.4647 |
| 0.025 | Both | 93.83 | 0.0366 | 6.05 | 1.281 | 0.1328 |

The height change alone reduced the final absolute phase error in **24/24** pairs and the amplitude error in **19/24**. Adding the position change to it lowered the absolute phase error in 18 and the peak speed in 17. It increased the amplitude error in **all 24**. The combined first-harmonic error $E_1$ rose in all 12 of the smaller waves and fell in all 12 of the larger ones, compared with the height-only build.

We also compared height alone with both changes on six **100-period** development runs at $A/L=0.02$. These used both layouts at 32 cells and regular markers at 48, with APIC and filtered FLIP. Peak speeds were lower with both changes in all six. The height-only filtered amplitudes were **114.47%, 108.18% and 117.82%**, compared with **99.94%, 100.66% and 107.71%** using both. In regular APIC at 48 cells the amplitude fell from 85.02% to 80.02%, while phase error fell from 0.0515 to 0.0428 cycles. These runs show why we do not infer a general gain in amplitude accuracy from the filter.

With smaller waves again, the result changed direction. At $A/L=0.005$ adding the position response **lowered** final phase and amplitude errors and $E_1$ in all 12 jittered development cases at 32 cells. Median $E_1$ fell from 0.279 to 0.247. Both regular cases had identical histories. For the same 14 layouts and transfers starting at rest, first-step speeds and head errors matched for the two versions of the position correction. The peak RMS speed with both changes was lower once, identical twice and higher eleven times. In the four-cell capillary channel the position change raised peaks at 32 and 48 cells, from 1.458 to 1.471 and 1.536 to 1.581.

The archive's `bench/effects` includes the separate builds and all 36 additional controls. With the schedule change alone the 24 original 32-cell histories matched v1.2.0 byte for byte. Twelve of these used the velocity fit and twelve used APIC, which skips the fit.

### Is the lost amplitude visible in velocity?

Yes. In a follow-up on the two position policies we kept the pressure method fixed and instrumented a copy of the driver. In addition to the displacement harmonic $H$ we measured

$$
V=-\frac{\pi}{A\omega}\operatorname{mean}_p\left(v_{y,p}\sin(\pi y_p/L)\right),
\qquad B_K=\sqrt{2\overline{K}/K_0}.
$$

With exact material motion $V$ is the derivative of the normalized displacement with respect to $\omega t$. Position correction and advection using grid velocities break this identity. We took the magnitude of the first temporal harmonic of $V$, integrating exactly the same way as for displacement. Separately, $K$ is the sum of squared marker speeds with equal masses, $K_0$ its initial value and the bar the mean over the final period. Integrate the piecewise linear signal with the endpoints split at exact period boundaries. A linear standing wave gives unit amplitude in all three measures. The kinetic measure includes all three velocity components but omits the affine motion within a particle and all potential energy.

Each entry is a **median paired change** in percentage points at period 40, adding the position change to the new heights. A loss here is relative to the other solver. It can reduce an overshoot.

| Grid and $A/L$ | Cases | Displacement | Velocity | $B_K$ |
| --- | ---: | ---: | ---: | ---: |
| 32, 0.015 | 12 | −15.63 | −15.46 | −15.40 |
| 32, 0.025 | 12 | −1.93 | −1.95 | −2.39 |
| 48, 0.015 | 4 | −2.50 | −2.49 | −2.46 |
| Additional scale controls | 12 | −10.23 | −10.22 | −10.19 |

Both displacement and velocity amplitudes fell in 39 of 40 pairs. The exception was 32-cell APIC with seed 223607 and $A/L=0.0225$ (+0.05 and +0.07 points). The changes agreed within 0.20 points in all 40 cases. Both mean and peak kinetic energy in the final window fell in every pair. The change in $B_K$ tracked displacement within 0.73 points. This shows a difference in motion. It cannot locate energy loss within a step.

The scale controls used the same two seeds and both transfers at two nominal amplitudes in **cell widths**. Four runs of each policy overlap the 48-cell group. Each row below has four pairs per column.

| Cells | $A/h=0.48$ | Displacement change | $A/h=0.72$ | Displacement change |
| ---: | ---: | ---: | ---: | ---: |
| 32 | $A/L=0.015$ | −15.69 | $A/L=0.0225$ | −2.20 |
| 48 | $A/L=0.010$ | −10.23 | $A/L=0.015$ | −2.50 |

At fixed resolution the drop was larger at 0.48 cells in all eight matched comparisons. At fixed $A/L=0.015$ it was also larger on the 32-cell grid in all four comparisons. A half-cell separates the resting surface from the next pressure sample. These results suggest checking actual row changes and marker support on either side of this distance. They do not establish a threshold. Even smaller waves gave a different result above.

The `bench/motion` directory includes the plan, instrument and 80 histories. Where ordinary histories were already available, all 25 original fields matched in all 52 files.

The [follow-up study](DAMPING.md) replays these cases, samples the pressure domain at each step and separates the immediate effect of a marker shift from its effect on later steps. It also tests two ways of estimating pressure depth.

### Offsets in a larger tank

The earlier [pool tests](../demos/waves/pool.blood) provide two development controls. In a metre cube with the surface at a half-cell cut, regular APIC markers and no tension, the hydrostatic results were byte-identical between versions. At 8, 16 and 32 cells the centre, edge and corner head ratios were within $3.1\times10^{-6}$ of one with the subcell surface and of two without it at steps 1 and 32. Plain projection places zero pressure at the air centre. A small velocity alone can miss that factor of two.

For a 16-cell cube with the water preset and five jitter seeds, move the seeding plane through the marker lattice. This changes the partial-cell population. Run 128 steps and measure speeds in units of $\sqrt{gh}$. Moving the plane changes the answer substantially.

| Shift from half full (cells) | Median peak speed | Median peak RMS |
| ---: | ---: | ---: |
| −0.375 | 0.11244 → 0.11305 | 0.0127 → 0.0134 |
| 0 | 0.03823 → 0.02518 | 0.0047 → 0.0036 |
| +0.375 | 0.07720 → 0.06979 | 0.0090 → 0.0097 |

The aligned improvement does not extend to all cuts. More seed-plane offsets and independently specified partially filled cells would help separate the initial sampling error from pressure noise.

## Gravity waves

These are development cases. Start a wave with $A/L=0.02$ in the same channel, use a maximum step of $P/192$ and run for **100 linear periods**. The jittered layout uses seed 93871. Arrows run from v1.2.0 to v1.2.1. The amplitude is the last half-range, the phase is relative to linear time and the speed is the largest over the whole run. The [nonlinear reference](#how-much-lag-is-physical) ends at **−0.03833 cycles**.

| Cells | Transfer | Layout | Amplitude (%) | Phase (cycles) | Peak speed / $A\omega$ |
| ---: | --- | --- | ---: | ---: | ---: |
| 32 | APIC | Regular | 77.45 → 85.75 | −0.4217 → −0.1825 | 1.371 → 1.206 |
| 32 | APIC | Jitter | 89.70 → 99.82 | −0.3594 → −0.1285 | 1.275 → 1.193 |
| 48 | APIC | Regular | 80.04 → 80.02 | −0.2123 → −0.0811 | 1.307 → 1.228 |
| 48 | APIC | Jitter | 83.61 → 91.63 | −0.2091 → −0.0633 | 1.184 → 1.170 |
| 64 | APIC | Regular | 72.31 → 82.01 | −0.1313 → −0.0517 | 1.262 → 1.197 |
| 64 | APIC | Jitter | 75.03 → 83.29 | −0.1236 → −0.0382 | 1.974 → 1.153 |
| 32 | Filtered FLIP | Regular | 97.63 → 99.94 | −0.4646 → −0.2208 | 1.333 → 1.299 |
| 32 | Filtered FLIP | Jitter | 85.58 → 100.66 | −0.3204 → −0.1777 | 1.289 → 1.273 |
| 48 | Filtered FLIP | Regular | 92.70 → 107.71 | −0.2395 → −0.1268 | 1.264 → 1.295 |
| 48 | Filtered FLIP | Jitter | 101.83 → 111.96 | −0.2438 → −0.1109 | 1.198 → 1.327 |
| 64 | Filtered FLIP | Regular | 99.22 → 89.02 | −0.1725 → −0.0606 | 1.231 → 1.212 |
| 64 | Filtered FLIP | Jitter | 100.70 → 94.95 | −0.1715 → −0.0654 | 1.153 → 1.292 |
| 32 | 98% FLIP | Regular | 31.83 → 42.64 | −0.2394 → −0.0330 | 1.508 → 1.302 |
| 32 | 98% FLIP | Jitter | 43.16 → 38.75 | −0.2336 → 0.1242 | 1.841 → 1.419 |
| 48 | 98% FLIP | Regular | 69.94 → 64.56 | −0.2542 → −0.1444 | 1.327 → 1.995 |
| 48 | 98% FLIP | Jitter | 73.44 → 73.95 | −0.2387 → −0.0939 | 1.392 → 1.468 |
| 64 | 98% FLIP | Regular | 78.12 → 76.53 | −0.1492 → −0.0661 | 1.690 → 1.354 |
| 64 | 98% FLIP | Jitter | 74.93 → 79.97 | −0.1538 → −0.0452 | 1.658 → 1.369 |

In all 18 pairs the absolute phase error relative to the nonlinear reference fell. The final amplitude error fell in five of six APIC pairs, two of six filtered pairs and three of six 98% FLIP pairs. The [first-harmonic error](#comparing-timing-and-amplitude-together) across all 100 periods fell in all 18 pairs. The median of that error for APIC went from 55.12% to 13.32%. Individual markers can move quickly even with a good first harmonic. With 98% FLIP the 32-cell jittered run now leads linear time despite losing over half its target height.

At 64 cells the filtered results that were close to target amplitude in v1.2.0 now lose height. At 48 cells they overshoot. The regular APIC run at 64 cells improved in both phase and amplitude, but the peak RMS sideways speed grew from $0.00392 A\omega$ to $0.0084 A\omega$. There is no monotone convergence result for all observables.

### Seed, amplitude and step sensitivity

Use 32 cells and 40 periods for these tests. With $A/L=0.02$ the six jitter seeds 519, 3307, 27331, 88807, 93871 and 424081 gave the following medians. For seed 93871 we use the first 40 periods of each long run.

| Transfer | Amplitude (%) | Phase vs. linear | Peak speed / $A\omega$ |
| --- | ---: | ---: | ---: |
| APIC | 97.88 → 100.21 | −0.1403 → −0.0484 | 1.255 → 1.191 |
| Filtered FLIP | 94.92 → 101.05 | −0.1378 → −0.0678 | 1.277 → 1.236 |
| 98% FLIP | 71.89 → 80.22 | −0.1015 → −0.0293 | 1.894 → 1.508 |

At $A/L=0.005$ all 14 small waves (regular and the same six jitter seeds, APIC and filtered) changed from lagging to **leading** linear time. Their absolute phase error relative to the nonlinear reference improved in eight cases. For jittered APIC the median error increased from 0.0258 to 0.0617 cycles. For jittered filtered FLIP it decreased from 0.1023 to 0.0357. Final amplitude error and peak speed improved in all 14 comparisons. Even so, no final amplitude in this group reached 83% of target. A single correction cannot account for changing sampling and wave slope.

With regular markers the v1.2.1 amplitude at $A/L=0.01$ reached 80.35% for APIC and 67.13% for filtered FLIP. Increasing $A/L$ to 0.03 gave 93.52% and 87.80%. Halving the step ceiling twice at $A/L=0.02$ gave the following results. Each entry is amplitude (%), phase (cycles) and peak speed in units of $A\omega$.

| Transfer | $P/96$ | $P/192$ | $P/384$ |
| --- | ---: | ---: | ---: |
| APIC | 90.05, −0.0405, 1.420 | 97.70, −0.0817, 1.177 | 97.84, −0.0738, 1.142 |
| Filtered FLIP | 96.20, −0.0842, 1.245 | 103.97, −0.0924, 1.207 | 110.42, −0.0817, 1.256 |
| 98% FLIP | 85.17, −0.0557, 1.487 | 84.24, −0.0530, 1.302 | 64.71, −0.0296, 1.166 |

The PIC blend and velocity fit are applied once per step. Taking more steps therefore changes the repeated transfers as well as the time integration. On the 32-cell APIC test over the first three zero crossings, increasing the step count per period from 96 to 768 lowered the peak speed from 1.120 to 1.093 but raised the first-period RMS signal error from 0.00353 to 0.00425.

### Fast particles with FLIP

The 98% blend in v1.2.1 stayed below $2A\omega$ in all six 100-period gravity comparisons. Its peak was higher than v1.2.0 in both 48-cell layouts. Its worst case reached $1.9955A\omega$ in the regular 48-cell run. These numbers apply to this particular amplitude, step size and grid.

The first candidate had a problem that motivated a second study. With the same 98% blend, the peak rose in **all six** comparisons against v1.2.0. At 64 cells with regular markers, one marker reached $3.736 A\omega$ in period 25. Up to 17 of 131,072 markers exceeded $2A\omega$ at the same step. At least one did so in 47 of 100 periods. No exceedance went deeper than 1.57 cells below the still level. The jittered run had up to 18 simultaneous exceedances and 63 affected periods.

Removing the PIC blend remains risky even with the final pressure rule. At 32 cells, unfiltered 100% FLIP reached $7.09 A\omega$ on the lattice and $6.79 A\omega$ with seed 93871 in 40 periods. The deepest exceedances were 11.25 and 15.28 cells below the still surface. Final half-ranges fell to 42.98% and 21.62%. With the fit at half strength and the same fraction the peaks fell to 1.30 and 1.26, and the amplitudes reached 104.36% and 102.58%.

#### Which change gave fast particles?

In the original six long runs with 98% FLIP, turning on the first candidate's pressure reconstruction alone gave peaks above $2A\omega$ in **all six**. Changing only the position response did this once. For example, with regular markers at 64 cells the peaks were 1.690 in v1.2.0, 3.634 with just the pressure change, 1.596 with just the position change and 3.736 with both. Turning on the full velocity fit at the **same 98% fraction** reduced the peak to 1.187. The final amplitude then reached 77.69%, compared with 47.92% before enabling the fit and 78.12% in v1.2.0. Across all six layouts that fit gave peaks from 1.092 to 1.187. It did not restore the lost amplitude at 32 cells.

We used two 48-cell, 40-period development tests to isolate the response. Keep the fraction at 98%, fit off and $A/L=0.02$. Require a peak below two, lower absolute phase error and no increase in $E_1$ against v1.2.0 on both layouts to go further. The phase of the nonlinear reference is −0.0152 cycles. Each speed column shows the peak total marker speed and maximum sideways RMS, both in units of $A\omega$. The jittered layout uses seed 93871.

| Pressure rule | Regular % and phase | Speeds | $E_1$ | Jittered % and phase | Speeds | $E_1$ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| v1.2.0 | 84.96, −0.0851 | 1.327, 0.0065 | 0.2701 | 88.29, −0.0884 | 1.392, 0.0086 | 0.2691 |
| First candidate | 75.35, −0.0784 | 3.032, 0.0294 | 0.2291 | 73.35, −0.0546 | 2.777, 0.0384 | 0.1925 |
| Same slope as APIC | 73.35, −0.0971 | 2.809, 0.0314 | 0.2809 | 74.38, −0.0816 | 3.029, 0.0391 | 0.2535 |
| No quadratic term | 69.26, −0.1236 | 2.675, 0.0270 | 0.3902 | 72.94, −0.1097 | 3.069, 0.0396 | 0.3235 |
| No inward residual | 75.80, −0.0839 | 2.670, 0.0283 | 0.2373 | 72.53, −0.0605 | 2.992, 0.0388 | 0.2097 |
| Local side cuts | 73.14, −0.0808 | 3.138, 0.0370 | 0.2304 | 73.99, −0.0648 | 3.587, 0.0366 | 0.2090 |
| No local fraction | 67.60, −0.0869 | 2.985, 0.0400 | 0.2761 | 66.34, −0.0815 | 3.263, 0.0415 | 0.2837 |
| Two passes, no compensation | 83.53, −0.0919 | 1.446, 0.0044 | 0.2827 | 88.57, −0.0814 | 1.411, 0.0093 | 0.2489 |
| Half local | 88.19, −0.0475 | 1.505, 0.0055 | 0.1414 | 92.40, −0.0312 | 1.504, 0.0107 | 0.0840 |
| Two passes + compensation | 78.33, −0.0610 | 1.620, 0.0092 | 0.2021 | 88.64, −0.0318 | 1.379, 0.0093 | 0.0914 |

Dropping either or both terms of the long-wave correction left high speeds. Changing the inward term or the cut on a side face did too. The final four variants change short-wave response. Of those, the last two retain the derived slope at zero and meet the three criteria. Their peak simultaneous fast counts were zero, compared with 16 and 9 in the first candidate. Simply removing the local contribution gave 25 and 17. The two-pass rule without compensation also avoided fast particles, but lost timing accuracy on the regular lattice.

The archive contains the source changes and outputs in `bench/peaks` and `bench/response`. We extended the two qualifying rules to intermediate transfers by weighting the change by the unfitted carry $a=f(1-b)$. This leaves APIC and the full-fit path unchanged. Both rules were fixed before opening a second set of held-out measurements. The screening runs above use the endpoint rules. A 98% blend in the extension uses 98% of the change, so even the first 40 periods can differ.

#### Which pressure rule did we choose?

We took both rules back to the six development channels. To qualify, a rule had to reduce the median and worst peak speed and the median final amplitude error, with no increase in median $E_1$ against the first candidate. It also had to beat v1.2.0 on median phase error and $E_1$. We ruled out an increase over the first candidate in the peaks of **both** unfiltered 100% FLIP capillary controls. We wrote down these conditions before opening the new 40-cell results.

The table shows median absolute phase error in cycles, median absolute final amplitude error in percentage points, median $E_1$, median and maximum peak speed and number of runs with any speed over $2A\omega$. The last column gives the two three-period capillary peaks at 32 and 48 cells. Speeds are in units of $A\omega$ for the respective wave.

| Method | Phase | Amplitude | $E_1$ | Median peak | Worst peak | Over 2 | Capillary peaks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| v1.2.0 | 0.1978 | 28.23 | 0.6361 | 1.583 | 1.8411 | 0/6 | 2.153 / 2.372 |
| First candidate | 0.0796 | 51.69 | 0.3914 | 2.904 | 3.7361 | 5/6 | 2.977 / 3.276 |
| Two passes + compensation | 0.0417 | 30.67 | 0.2862 | 1.394 | 1.9955 | 0/6 | 2.672 / 3.248 |
| Half local | 0.0451 | 24.83 | 0.2278 | 1.500 | 1.7922 | 0/6 | 3.961 / 4.741 |

The half-local rule retained height and tracked the gravity wave better on these medians. It also gave the highest capillary speeds in **both** controls. Only the two-pass rule with compensation (`carry` in the archive) qualified. It is used in v1.2.1. Even then, both capillary peaks and the median gravity amplitude error exceed v1.2.0. The regular 48-cell gravity peak is just 0.23% below the threshold. Two is a diagnostic level chosen for these tests, with no safety margin or physical significance.

The [derivation](#pressure-and-the-flip-residual) explains how we preserve the same leading correction for long waves. The selection does not establish that the unfitted velocity fraction is the best interpolation parameter.

#### What happened at the fastest particles?

[Ding, Shinar and Schroeder](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf#page=2) discuss velocities that survive on particles without contributing to the grid. To see where the speed actually resides in this solver, we instrumented 23 reruns. In every window the first 25 output fields matched the ordinary drivers byte for byte.

Let $g_0$ and $g_1$ be the samples of grid velocity at the marker before and after the grid update. Let $u$ be the incoming velocity after the optional fit. With FLIP fraction $f$ and no drag, the predicted velocity is $g_1+r$ for $r=f(u-g_0)$. We compared this to the stored velocity $v$. The residual $r$ includes interpolation errors and resolved motion. It does not isolate a null-space mode. Norms do not add, so we give the signed projection $v\cdot r/\|v\|^2$ as well.

| Run | Peak | Grid sample | Residual | Projection | Fast observations | Also fast on grid |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 48 cells, v1.2.0 | 1.327 | 1.165 | 0.248 | 13.2% | 0 | 0 |
| 48 cells, first candidate | 3.032 | 1.823 | 1.271 | 40.7% | 990 | 0 |
| 48 cells, v1.2.1 | 1.995 | 1.468 | 0.542 | 26.6% | 0 | 0 |
| 64 cells, v1.2.0 | 1.690 | 0.935 | 0.874 | 48.1% | 0 | 0 |
| 64 cells, first candidate | 3.736 | 2.661 | 1.092 | 28.9% | 4,276 | 86 |
| 64 cells, v1.2.1 | 1.354 | 1.004 | 0.360 | 26.1% | 0 | 0 |

Here the windows cover 40 gravity periods with regular markers and the 98% blend. All three speeds refer to the same marker and step, in units of $A\omega$. We count every marker at every step with $\|v\|>2A\omega$ and, in the last column, those with $\|g_1\|>2A\omega$ too. The first candidate's largest 64-cell event included a high grid speed. The 48-cell events crossed the threshold only when the carried velocity was added. For all 23 histories the residual of the predicted update was at most $10^{-5}A\omega$ on every fast observation.

The three-period, 48-cell pure FLIP capillary control illustrates why a peak alone is insufficient. With 55,296 markers and 5,894 steps in each version, v1.2.0 gave **3,770** fast observations, the first candidate **8,760**, v1.2.1 **16,430** and the half-local alternative **90,049**. Those are 11.6, 26.9, 50.4 and 276.3 per million observations. The same marker can occur many times. Even though v1.2.1 reduced the first candidate's peak slightly, 4,580 fast observations also exceeded the threshold on the grid, up from zero. See `bench/partition.csv` for the other runs.

#### Twelve new FLIP cases

The follow-up changed both the length in cells and the physical aspect ratio. We took a 40-cell channel at widths of four and eight cells, using three new jitter seeds (331663, 360555, 412311) and two transfer settings. Each entry shows the median across the three seeds, from v1.2.0 to v1.2.1. All runs used $A/L=0.02$, jitter 0.72, a $P/192$ step ceiling and 40 periods. Timing and amplitude are absolute errors against the nonlinear solution. Speeds are in units of $A\omega$.

| FLIP settings | Width | Phase (cycles) | Amplitude (points) | $E_1$ | Peak speed | Peak sideways RMS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 98%, fit off | 4 | 0.1370 → 0.0103 | 16.03 → 13.00 | 0.4689 → 0.0927 | 1.565 → 1.435 | 0.00922 → 0.00966 |
| 98%, fit off | 8 | 0.1393 → 0.0144 | 15.41 → 11.87 | 0.4678 → 0.0957 | 1.577 → 1.589 | 0.01003 → 0.01042 |
| 100%, half fit | 4 | 0.1473 → 0.0289 | 4.84 → 2.92 | 0.5036 → 0.1136 | 1.473 → 1.281 | 0.00619 → 0.00533 |
| 100%, half fit | 8 | 0.1435 → 0.0303 | 4.59 → 3.07 | 0.4827 → 0.1185 | 1.500 → 1.319 | 0.00727 → 0.00673 |

In all 12 pairs the final phase and amplitude errors and $E_1$ fell. Peak speed fell in 11. Peak sideways RMS rose in **five of six** unfiltered pairs. The 100% blend with a half-strength fit changed from losing height to overshooting in these medians. The two settings give quite different results for the comparison with the earlier candidates.

* **98%, fit off.** The first candidate exceeded $2A\omega$ in all six runs, reaching $3.109A\omega$. Neither v1.2.0 nor the two alternatives crossed that threshold in any of them. Median $E_1$ was 0.4683 in v1.2.0, 0.2241 in the first candidate, 0.0942 with the selected rule and 0.0987 with the half-local rule.
* **100%, half fit.** The first candidate gave a lower final phase error than the selected method on every seed and width. The medians were 0.0298 and 0.0301 cycles. The half-local method gave a smaller final amplitude error than the selected one in five pairs. All four methods stayed below the speed threshold.

These cases were kept separate from selection. We made no adjustments based on them. The offline report includes all four versions in the **FLIP trials** panel. `bench/response/comparison.csv` in the archive records the 48 histories alongside the earlier screens and development comparisons.

## Square tank

The [square test](../demos/waves/modes.blood) holds the horizontal dimensions at 10 mm by 10 mm. Use depths $L/4$, $L/2$ and $3L/4$, two resolutions, both transfers, regular markers and seed 6791 with jitter 0.72. The modes $(0,1)$, $(1,1)$, $(2,1)$ and $(1,2)$ give 96 comparisons in all. With coordinates measured from a corner, replace the channel cosine by $\cos(k_x x)\cos(k_y y)$, where $k_i=m_i\pi/L$ and $k^2=k_x^2+k_y^2$. Each wave starts at zero elevation with the corresponding potential-flow velocity and $A/L=0.005$.

Divide the time between the first and third zero crossings by the linear period $P$. All cases had three crossings. The other wave measurements use the second window and the speed maximum over both windows. The speed unit is

$$
U_{\max}=A\omega\max(1,\max(k_x,k_y)/(k\tanh(kD))).
$$

The maximum occurs at the surface. There the squared speed is bilinear in the two squared cosines, attaining its maximum at a corner of their unit square. The driver also handles the mode with $k_x=0$.

| Quantity, median [range] | v1.2.0 | v1.2.1 | Lower |
| --- | ---: | ---: | ---: |
| Absolute relative period error (%) | 1.786 [0.048, 10.075] | 0.312 [0.001, 6.207] | 87/96 |
| Absolute phase error (cycles) | 0.02329 [0.00036, 0.12473] | 0.00658 [0.00002, 0.07877] | 86/96 |
| Harmonic amplitude error (percentage points) | 2.13 [0.04, 32.99] | 3.86 [0.00, 33.59] | 14/96 |
| Peak speed divided by $U_{\max}$ | 1.048 [0.888, 2.293] | 1.013 [0.888, 1.505] | 68/96 |
| Absolute departure of this ratio from one | 0.111 [0.002, 1.293] | 0.079 [0.002, 0.505] | 52/96 |
| Follow-up $E_1$, second window only (%) | 14.61 [0.84, 70.59] | 5.06 [0.33, 51.13] | 86/96 |

These comparisons use the **linear** reference. The largest amplitude error in v1.2.1 was 33.59 points in the 16-cell, quarter-depth regular filtered case, mode $(1,2)$. Swapping $(2,1)$ and $(1,2)$ on the regular lattice changed the period ratio by less than $10^{-6}$ in both versions. With seed 6791 the marker positions do not transpose with the mode. The largest difference rose from 0.02421 to 0.02468 in the period ratio and from 2.32 to 2.98 percentage points in amplitude. A single jittered layout is insufficient to separate grid anisotropy from sampling noise.

### How much of the amplitude change follows from timing?

All 96 harmonic amplitudes fell. We investigated this after the comparison. Even a lossless oscillator changes amplitude when its period changes and its **initial velocity** stays fixed. If $R$ is the measured period divided by $P$, take the hypothetical signal $R\sin(2\pi t/R)$ with $t$ in units of $P$. Project this signal onto the linear frequency in the second window $[1,2]$, exactly as for the numerical signal. For $a=2\pi(1/R-1)$, $b=a+4\pi$ and $s(x)=2\sin(x/2)/x$ with $s(0)=1$, the coefficients are

$$
x=R\cos(3a/2)[s(a)-s(b)],\qquad
y=R\sin(3a/2)[s(a)+s(b)].
$$

The median paired change in measured harmonic amplitude was **−1.48 percentage points**. This diagnostic using $\sqrt{x^2+y^2}$ gave **−1.53 points**. The median absolute discrepancy between the two changes was 0.18 points and the largest 1.93. The calculation uses the measured period as an input. It explains a possible scale for the change and cannot establish how much energy was dissipated. The coarse-grid amplitudes still fall well short of the physical target. This short-window comparison does not explain the longer channel runs.

## Waves with surface tension

Use the [finite-depth dispersion relation](FREE_SURFACE.md#standing-waves)

$$
\omega^2=(g k+\sigma k^3/\rho)\tanh(kD).
$$

Take $\sigma/\rho=0.0000728$ m³/s² for water. In the capillary test set $g=0$, in the gravity test set $\sigma=0$, and in the combined test use both. The step is the smaller of $P/192$ and half the solver's [step bound](../demos/waves/main.blood) at Courant number 0.75. Surface tension can make that second limit much tighter.

### First three zero crossings

These are regular APIC waves in the original **four-cell-wide** channel. Its physical width varies with resolution. The signed relative period error in percent uses the first and third crossings against the linear reference. Positive values mean a slower oscillation. Each cell shows v1.2.0 → v1.2.1.

| Cells | Gravity, 0.005 | Gravity, 0.02 | Capillary, 0.02 | Combined, 0.02 |
| ---: | ---: | ---: | ---: | ---: |
| 8 | +4.337 → +2.452 | +4.321 → +2.451 | +11.400 → +11.381 | +6.692 → +5.524 |
| 12 | +1.894 → +0.539 | +1.854 → +0.516 | +1.506 → +1.505 | +1.692 → +0.913 |
| 16 | +1.058 → +0.178 | +1.092 → +0.155 | +0.891 → +0.882 | +0.943 → +0.382 |
| 24 | +0.464 → +0.033 | +0.520 → +0.074 | +0.358 → +0.354 | +0.416 → +0.189 |
| 32 | +0.256 → +0.005 | +0.226 → +0.011 | −0.051 → −0.048 | +0.307 → +0.210 |
| 48 | +0.106 → −0.008 | +0.226 → +0.121 | +0.763 → +0.766 | +0.529 → +0.469 |
| 64 | +0.097 → +0.025 | +0.102 → +0.039 | +0.563 → +0.562 | +0.381 → +0.349 |

The gravity period gets closer at all seven resolutions. The pure capillary period changes very little. The height reconstruction changes the pressure boundary, while the capillary jump still depends on the reconstructed curvature. The 8-cell capillary period is over 11% too long at $A/L=0.02$. Errors on finer grids do not fall consistently. Each `per*.csv` includes all three restoring forces at both amplitudes, plus displacement and speed checks.

### Sustained capillary waves

Keep the four-cell channel and $A/L=0.02$. Take the smallest and largest magnitude among every sampled crest and trough, divided by $A$. Compare the maximum marker speed with $A\omega$. The existing regression limits require all extrema within 12% of the target and speed below 1.65 on the checked cases. We apply the same comparison here at all five resolutions.

| Cells | Periods | Smallest | Largest | Peak speed |
| ---: | ---: | ---: | ---: | ---: |
| 24 | 8 | 0.967 → 0.966 | 0.997 → 0.996 | 1.223 → 1.214 |
| 32 | 16 | 0.946 → 0.937 | 0.995 → 0.995 | 1.461 → 1.471 |
| 40 | 12 | 0.987 → 0.984 | 1.001 → 1.001 | 1.371 → 1.375 |
| 48 | 16 | 1.005 → 1.004 | 1.030 → 1.033 | 1.578 → 1.581 |
| 56 | 12 | 0.977 → 0.980 | 1.005 → 1.005 | 1.506 → 1.508 |

Both solvers meet those limits on every run. The maximum speed went up in four of five pairs. The closest to the speed limit was the 48-cell run. See the [v1.2.0 validation](TRANSFER.md#checking-the-four-cell-channel) for the earlier failures that motivated testing multiple periods.

### Keeping the physical width fixed

The wider comparison fixes width at $L/8$, so the number of cells across the channel varies. All starts use regular markers and $A/L=0.02$. The 32-cell case is the same physical geometry as the four-cell channel above. **Both** means gravity plus surface tension. For the 100% blend without a fit the run is only three periods. A short interval can conceal much larger errors later.

We extended the [nonlinear reference](#how-much-lag-is-physical) to include the surface pressure jump from curvature. The [equations](https://math.berkeley.edu/~wilken/papers/water2.pdf#page=5) use the same restoring forces as the particle tests. The potential-flow calculation is smooth and two-dimensional, with no particle noise. Its initial velocity, depth and fundamental frequency match each case. The phase and amplitude columns compare v1.2.0 → v1.2.1 relative to **linear** time and nominal amplitude. $E_1$ compares the entire history with the **nonlinear** reference.

| Force | Cells | Periods | Transfer | Amplitude (%) | Phase (cycles) | $E_1$ | Peak speed / $A\omega$ |
| --- | ---: | ---: | --- | ---: | ---: | ---: | ---: |
| Capillary | 16 | 16 | APIC | 86.54 → 86.63 | −0.1426 → −0.1401 | 0.436 → 0.427 | 1.043 → 1.043 |
| Capillary | 16 | 16 | 98% FLIP | 40.74 → 40.75 | −0.2649 → −0.2638 | 0.727 → 0.725 | 1.067 → 1.067 |
| Capillary | 16 | 16 | Filtered FLIP | 48.25 → 48.26 | −0.2612 → −0.2598 | 0.727 → 0.724 | 1.039 → 1.040 |
| Capillary | 32 | 16 | APIC | 96.16 → 96.17 | −0.1075 → −0.1324 | 0.316 → 0.353 | 1.461 → 1.471 |
| Capillary | 32 | 16 | 98% FLIP | 57.79 → 57.76 | −0.0539 → −0.0570 | 0.278 → 0.282 | 1.326 → 1.324 |
| Capillary | 32 | 16 | Filtered FLIP | 108.93 → 109.84 | −0.0615 → −0.0578 | 0.156 → 0.159 | 1.470 → 1.522 |
| Capillary | 48 | 16 | APIC | 103.35 → 102.19 | −0.1473 → −0.1513 | 0.459 → 0.461 | 1.488 → 1.609 |
| Capillary | 48 | 16 | 98% FLIP | 68.48 → 68.51 | −0.1532 → −0.1546 | 0.449 → 0.451 | 1.202 → 1.204 |
| Capillary | 48 | 16 | Filtered FLIP | 122.57 → 122.83 | −0.1695 → −0.1702 | 0.586 → 0.590 | 1.751 → 1.765 |
| Capillary | 64 | 8 | APIC | 99.35 → 99.48 | −0.0402 → −0.0393 | 0.120 → 0.117 | 1.479 → 1.482 |
| Capillary | 64 | 8 | 98% FLIP | 85.88 → 85.88 | −0.0470 → −0.0457 | 0.165 → 0.163 | 1.435 → 1.426 |
| Capillary | 64 | 8 | Filtered FLIP | 108.33 → 108.31 | −0.0446 → −0.0440 | 0.163 → 0.161 | 1.717 → 1.561 |
| Both | 32 | 16 | APIC | 95.13 → 95.47 | −0.0427 → −0.0261 | 0.067 → 0.032 | 1.205 → 1.219 |
| Both | 32 | 16 | 98% FLIP | 68.54 → 67.51 | −0.0406 → −0.0101 | 0.197 → 0.205 | 1.234 → 1.212 |
| Both | 32 | 16 | Filtered FLIP | 101.46 → 101.72 | −0.0555 → −0.0238 | 0.139 → 0.033 | 1.395 → 1.422 |
| Capillary | 32 | 3 | 100%, fit off | 91.83 → 105.53 | −0.0456 → −0.0376 | 0.156 → 0.134 | 2.153 → 2.672 |
| Capillary | 32 | 16 | 98%, full fit | 55.12 → 55.65 | −0.0478 → −0.0490 | 0.283 → 0.280 | 1.272 → 1.272 |
| Capillary | 32 | 16 | 99%, full fit | 78.19 → 78.63 | −0.0878 → −0.0875 | 0.228 → 0.228 | 1.329 → 1.330 |
| Capillary | 48 | 3 | 100%, fit off | 101.02 → 97.63 | −0.0264 → −0.0264 | 0.100 → 0.102 | 2.372 → 3.248 |
| Capillary | 48 | 16 | 98%, full fit | 77.64 → 78.53 | −0.1288 → −0.1275 | 0.401 → 0.399 | 1.197 → 1.194 |
| Capillary | 48 | 16 | 99%, full fit | 98.68 → 99.28 | −0.1353 → −0.1339 | 0.430 → 0.427 | 1.274 → 1.299 |

Across all 21 pairs the absolute phase error against the nonlinear target fell in 14, absolute amplitude error in 15 and $E_1$ in 13. Peak marker speed rose in 15. Among just the 12 capillary cases with the three main transfers, $E_1$ improved in six. The other cases differ in duration, forces or blend. Counts give the same weight to each pair.

* **Capillary.** The nonlinear phase after 3, 8 and 16 periods is −0.00282, −0.00846 and −0.01750 cycles. Its half-range after 16 periods is 100.001%. At 48 cells the filtered run reached **122.83%** after 16 periods and lagged that solution by **0.1527 cycles**. The 99% fraction with a full fit gave 99.28% but still had considerable phase error. At 32 cells the same blend damped the wave to 78.63%. No single choice recovered both quantities across those grids.
* **Both forces.** The reference ends at **−0.02347 cycles and 99.24%**. At 32 cells the filtered wave misses its phase by 0.00031 cycles and overshoots by 2.48 points. The unfiltered 98% blend also improves its phase error but loses enough height that $E_1$ gets worse.
* **Unfiltered 100% FLIP.** The largest simultaneous counts above $2A\omega$ rose from 16 to 80 markers at 32 cells and 51 to 156 at 48. These were the only two of the 21 cases over that speed in either solver. The [instrumented traces](#what-happened-at-the-fastest-particles) show the role of the grid as well as the carried velocity.

### Checking the capillary reference

Simply adding the curvature term to the unfiltered gravity calculation failed a refinement test. The 32-node capillary run completed 16 periods at 768 steps per period. At 1,536 and 3,072 steps, the relative energy error passed $10^{-7}$ in periods 10 and 6 and grew rapidly. We applied the [36th-order spectral filter of Wilkening and Yu, equation (2.14)](https://math.berkeley.edu/~wilken/papers/water2.pdf#page=7) to the stage rates and the solution. This is a filter for the reference calculation alone. With it, all sampled energy errors in that study were below $10^{-10}$. A separate spectral cutoff agreed in phase within $10^{-14}$ cycles at 1,536 steps. For the 24-node, 3,072-step reference used above, halving or doubling the step count changed phase by less than $5\times10^{-10}$ cycles.

For a separate check we used the [Craig–Sulem series](https://math.berkeley.edu/~wilken/papers/afm_dno.pdf#page=5) to predict the leading phase for this **initial value problem**. The expansion retains the free second harmonic generated by the flat start. In a given window the prediction is $P(A/L)^2+O((A/L)^4)$ cycles. In window 16 the predicted coefficients $P$ were −14.91533 for gravity, −43.84008 for pure tension and −58.92578 for both forces. We estimated each coefficient from three nonlinear simulations at successively smaller amplitudes. The largest absolute discrepancy in the coefficient across 48 windows fell from 0.00678 to below 0.000025. See `bench/capillary/README.md` in the [measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) for the derivation, quadrature, failed controls and source. These checks test the smooth reference and do not establish convergence of the particle method.

## Rotating tank

A standing wave starts with an irrotational velocity. To test rotational motion separately, take the [two-dimensional Taylor–Green solution, section 4.2](https://link.springer.com/article/10.1007/s42967-024-00367-0) at zero viscosity. Restrict the periodic solution to one vortex between its symmetry planes. Scale it to a closed slip box of dimensions $1/4\times1\times1$. With unit length, speed and density, take

$$
u=0,\qquad v=\sin(\pi y)\cos(\pi z),\qquad w=-\cos(\pi y)\sin(\pi z).
$$

The divergence is zero. Differentiating gives convective acceleration $\tfrac\pi2(0,\sin(2\pi y),\sin(2\pi z))$. The pressure $p=(\cos(2\pi y)+\cos(2\pi z))/4$ cancels it. This is a steady solution of the incompressible Euler equations, with velocity tangent to all six walls. The exact mean specific kinetic energy is $1/4$ and the mean specific angular momentum about the central x axis is $8/\pi^3$.

Follow the same markers to $t=2$, the period of a small orbit near the centre. Compare their velocities to the field evaluated at their **current** positions. The relative error is the square root of summed squared velocity errors divided by summed squared reference speeds, with the division inside the square root. The archive also tracks the largest error, RMS velocity across the short axis, changes in $\sin(\pi y)\sin(\pi z)$ along each trajectory, and the fractions of the initial sampled energy and angular momentum remaining. The angular measure uses the orbital motion of marker centres. It omits any sub-particle affine angular momentum.

The numerical tank is initially full. An open pressure boundary anywhere inside it is an error. We count the most missing pressure cells at any step from the actual pressure domain, before advection. With `ghost_surface` off, all 18 v1.2.1 output files were byte-identical to v1.2.0. The maximum number missing reached 2,256. With the volume rule active the median angular momentum retained across 18 layouts rose from 91.75% to 91.84% and the median marker kinetic energy retained from 84.24% to 84.57%. The numerical runs lost some of both quantities.

**Where does 84.57% come from?** Each marker represents the same mass. For each run we average half the squared speed of the marker centres at $t=2$ and divide by the same average at $t=0$. In the [v1.2.1 measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip), take the final `energy_ratio` from each of the 18 files matching `updated/vortex-*-volume.csv` and sort the values. The middle two are 84.34266% and 84.80219%. Averaging the unrounded values gives **84.57243%**. The exact steady flow retains 100%. This measure omits motion within each marker and potential energy. It cannot tell whether the water is moving in the right direction.

### Effect of sampling

Columns below give final relative velocity error in percent. The regular runs and seed 93871 use the volume rule. **Known full** is a follow-up experiment on a temporary copy with the same regular markers. Immediately after transfer it supplies the exact full pressure domain from the box geometry, keeping the position controller on. The general `Solver` infers the wet cells. The separate [enclosed solver](../API.md#fully-filled-tanks) requires a completely full box.

| Cells | Transfer | Regular 1.2.0 | Regular 1.2.1 | Known full | Jitter 1.2.1 |
| ---: | --- | ---: | ---: | ---: | ---: |
| 16 | APIC | 8.78 | 8.76 | 9.00 | 9.11 |
| 32 | APIC | 12.34 | 11.13 | 4.39 | 4.42 |
| 48 | APIC | 21.82 | 22.30 | 6.49 | 2.93 |
| 16 | 98% FLIP | 13.11 | 13.15 | 13.29 | 11.54 |
| 32 | 98% FLIP | 14.97 | 14.80 | 6.97 | 5.80 |
| 48 | 98% FLIP | 20.45 | 18.74 | 4.84 | 3.89 |
| 16 | Filtered FLIP | 12.07 | 12.04 | 11.92 | 9.97 |
| 32 | Filtered FLIP | 15.42 | 14.38 | 5.98 | 4.66 |
| 48 | Filtered FLIP | 17.39 | 15.54 | 4.45 | 3.07 |

The regular layout can get **worse with refinement**. In the 48-cell APIC run the volume rule missed up to 1,537 of 27,648 cells in v1.2.1. This fell to 16 with seed 93871. Supplying the right domain reduced the regular-layout error at 32 and 48 cells, but did not eliminate it. At 16 cells the effect was small and sometimes adverse. A count of eight markers per cell at the start does not guarantee coverage later.

### Passive particles

Does the grid have to move these particles incorrectly to lose pressure coverage? In a separate control we integrated the analytic velocity above by fourth-order Runge–Kutta in double precision. Only the instantaneous positions went into the single-precision deposition and classification routines. We sampled at $t=0,0.5,1,1.5,2$. For each of 15 layouts we repeated this with 512 and 1,024 steps over the whole interval. At the sample times the largest separation between corresponding particles was below $3.2\times10^{-10}$ and every classification agreed. The fine paths changed the streamline label by less than $2.3\times10^{-12}$.

The table gives the **most missing cells in those five snapshots** with the volume rule. The jitter range uses four seeds (93871, 519, 3307, 27331). The last column uses full solver runs with the same four seeds.

| Cells | Wet cells expected | Regular passive | Jittered passive | Jittered APIC final velocity error |
| ---: | ---: | ---: | ---: | ---: |
| 16 | 1,024 | 32 | 0–2 | 9.075–9.106% |
| 32 | 8,192 | 384 | 32–34 | 4.420–4.421% |
| 48 | 27,648 | 1,152 | 107–115 | 2.932–2.933% |

The regular passive particles leave gaps even while tracking the analytic streamlines closely. At 48 cells and $t=1.5$ they miss 4.17% of the pressure domain. A better advection field alone cannot guarantee uniform sampling. Jitter reduces this particular alignment effect. It can also add noise to a level surface, as in [still water](#still-water). The passive counts sample fewer times than the solver and omit its position correction. They cannot measure the effect of that correction in isolation.

### Follow-up on v1.2.3

A [separate fixed-step study](../research/vortex/README.md) tested time integration, interior pressure coverage and reconstruction of missing velocities. The combined change reduced particle and face velocity errors in 60 of 60 reserved rotating cases. It also improved both relative velocity measures in a short three-dimensional test. After four small-orbit periods, median marker position error still reached 13.28% of tank width. The change worsened the median height error for waves with both gravity and surface tension. These figures come from a temporary copy. The [enclosed-flow replay](../research/enclosed/README.md) compares the new opt-in implementation against its full-box results. A [component study](../research/wave-components/README.md) tests the wave regression separately. The public `Solver` retains its existing time step.

[Marker kinetic energy](../research/vortex/README.md#how-does-kinetic-energy-relate-to-navierstokes) measures squared speed. Reversing the flow leaves it unchanged. In a separate set of 15 viscous rolls at time 2, the exact solution retains 73.46% of its initial kinetic energy. The median retained at marker centres rose from 70.53% with v1.2.3 to 74.35% with `EnclosedFlow`. Median relative marker velocity error fell from 2.63% to 1.29%. [Measuring the exact speed at the simulated positions](../research/enclosed/README.md#does-retained-energy-measure-velocity-accuracy) separates the contributions of the velocity and marker distribution. These are fully filled tanks with stationary walls.

## Drops and cavities

The [Young–Laplace tests](FREE_SURFACE.md#drops-and-cavities) measure pressure relative to the signed target in each cell. The table gives the largest RMS error over placements, shapes and radii within each group. The paired-cylinder study reports each cylinder separately.

| Group | Rows per solver | v1.2.0 | v1.2.1 |
| --- | ---: | ---: | ---: |
| Spheres, cylinders and cavities, 6–24 cells per radius | 80 | 2.327% | 2.353% |
| Other offsets and radii | 144 | 1.617% | 1.612% |
| Fine cylinders, 192–384 cells per radius | 20 | 0.148% | 0.148% |
| Width controls | 40 | 2.610% | 2.605% |
| Pairs of cylinders | 432 | 2.106% | 2.099% |

The worst individual pressure error in the pairs was 10.62% in both versions. The four resting spheres at eight cells per radius had a maximum speed of 2.14% of the capillary velocity in v1.2.0 and 2.15% in v1.2.1. These outcomes concern sampled static configurations and short transients. They do not establish correct merger or breakup times.

The [stretched drop](FREE_SURFACE.md#resting-and-stretched-drops) tests the quadrupole period against the small-amplitude Rayleigh–Lamb value. Reported errors are signed. The observed periods remain too long, especially on coarse grids.

| Cells per radius | 6 | 8 | 12 | 16 | 24 |
| --- | ---: | ---: | ---: | ---: | ---: |
| v1.2.0 | +31.67% | +20.42% | +6.04% | +5.05% | +3.34% |
| v1.2.1 | +31.73% | +20.43% | +6.70% | +4.92% | +3.53% |

## Collapsing column

[Martin and Moyce](https://doi.org/10.1098/rsta.1952.0006) measured the collapse of a column on a rigid plane. For base length $a=57.15$ mm and initial height $2a$, use $\tau=t\sqrt{g/a}$ for height and $T=\sqrt{2}\tau$ for the front. Height $H$ is relative to the initial height. Measure both travel intervals from the leading edge reaching $1.44a$. See the [station definitions and marker estimator](AUDIT.md#collapsing-column-experiment).

The [front data](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf#page=7) give intervals of **1.320** and **2.140** to $3a$ and $4.11a$. Use [FieldCraft's reduction](https://tangency-labs.github.io/fieldcraft/oracle.html) of the [height data](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf#page=10), with $H(1)=0.806$, $H(2)=0.500$ and fall 0.306. Interpolating the rounded table entries directly gives about 0.807 for the first height. The comparison bands of 16% and 14% on the travel intervals and 5% on the second height and fall are engineering tolerances. Deluge adds a 5% check on the first height. These percentages do not describe measurement uncertainty.

**Which mean?** The first interval uses the authors' printed mean of 2.51 at $3a$. The nine entries in that row average 2.52889 with equal weights. Subtracting 1.19 gives an alternative travel interval of 1.33889. The [v1.2.3 sensitivity check](../research/column/README.md) compares both targets, keeping the published benchmark for continuity. The choice changes which transfer is closest at low resolution.

The slice spans eight cells. The square reservoir keeps its width at $a$. Use `Options.water()` with its usual APIC transfer and the two FLIP settings. The times give v1.2.0 → v1.2.1. The last three columns give v1.2.1 alone. Values are rounded independently from the archived six-place output.

| Domain | Cells per $a$ | Transfer | To 3.00 | To 4.11 | $H(1)$ | $H(2)$ | Fall |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| Slice | 12 | APIC | 1.358 → 1.335 | 2.119 → 2.125 | 0.8040 | 0.4969 | 0.3071 |
| Slice | 12 | 98% FLIP | 1.341 → 1.342 | 2.126 → 2.106 | 0.8039 | 0.4968 | 0.3072 |
| Slice | 12 | Filtered FLIP | 1.341 → 1.345 | 2.125 → 2.122 | 0.8041 | 0.4977 | 0.3064 |
| Slice | 24 | APIC | 1.440 → 1.446 | 2.183 → 2.188 | 0.8012 | 0.4959 | 0.3054 |
| Slice | 24 | 98% FLIP | 1.428 → 1.420 | 2.187 → 2.177 | 0.8013 | 0.4959 | 0.3053 |
| Slice | 24 | Filtered FLIP | 1.419 → 1.412 | 2.177 → 2.172 | 0.8013 | 0.4963 | 0.3049 |
| Slice | 48 | APIC | 1.401 → 1.399 | 2.143 → 2.141 | 0.8018 | 0.4969 | 0.3049 |
| Slice | 48 | 98% FLIP | 1.410 → 1.408 | 2.158 → 2.162 | 0.8019 | 0.4969 | 0.3049 |
| Slice | 48 | Filtered FLIP | 1.405 → 1.402 | 2.171 → 2.168 | 0.8019 | 0.4971 | 0.3048 |
| Square | 12 | APIC | 1.345 → 1.338 | 2.124 → 2.095 | 0.8029 | 0.4958 | 0.3070 |
| Square | 12 | 98% FLIP | 1.335 → 1.326 | 2.113 → 2.092 | 0.8029 | 0.4958 | 0.3071 |
| Square | 12 | Filtered FLIP | 1.335 → 1.340 | 2.120 → 2.119 | 0.8030 | 0.4968 | 0.3062 |
| Square | 24 | APIC | 1.424 → 1.420 | 2.185 → 2.177 | 0.8017 | 0.4964 | 0.3053 |
| Square | 24 | 98% FLIP | 1.427 → 1.421 | 2.187 → 2.182 | 0.8017 | 0.4964 | 0.3053 |
| Square | 24 | Filtered FLIP | 1.416 → 1.413 | 2.175 → 2.170 | 0.8016 | 0.4968 | 0.3048 |
| Square | 48 | APIC | 1.399 → 1.397 | 2.143 → 2.135 | 0.8019 | 0.4969 | 0.3050 |
| Square | 48 | 98% FLIP | 1.408 → 1.404 | 2.162 → 2.166 | 0.8019 | 0.4969 | 0.3051 |
| Square | 48 | Filtered FLIP | 1.408 → 1.405 | 2.167 → 2.165 | 0.8019 | 0.4971 | 0.3049 |

All 18 water cases passed in both versions. In the slice the worst absolute timing errors rose from 9.05% and 2.17% to **9.55% and 2.24%**. In the square the first fell from 8.10% to **7.69%**, while the second rose from 2.22% to **2.26%**. Both heights are low, so some of the error cancels in the fall. At six decimal places the absolute errors fell in 14 and nine pairs for the two times, in 16 pairs for each height, and in just one pair for the fall. All water height and fall errors stayed below 0.88%. Changing the first target to the interpolated 0.80667 and the fall to 0.30667 leaves every water case inside the same bands.

All six inviscid controls were unchanged to six decimal places. This older setup includes a regular lattice, different transport and boundary conditions and no subcell pressure. Both transfers missed the height and fall bands at 24 and 48 cells. At 48 cells with APIC, the final height was 6.60% low and the fall 9.16% high. The [control regression](../demos/dam_break/verify.blood) checks the two times and two heights against an 8% ceiling, with no check on their difference. Passing it leaves these discrepancies visible. In the [earlier seeding study](AUDIT.md#inviscid-control-settings) stratified sampling reduced the final height error.

## Splash renders

The offline report includes **30 stills** from [the splash scene](../demos/showcase/main.blood). We ran the same simulation and camera schedule for each pair, starting with 167,501 markers and seed 42. Frames 1, 29, 57, 85 and 96 sample the 96-frame sequence at 480 frames per second of simulation. The images use 960 × 540 pixels and 12 samples. The scene is an illustration of how the surface, droplets and reflections change. There is no measured target for its shape.

The code checks the marker centres at all 96 frame times, even on frames it skips rendering. Every centre stayed more than 20 cells from the side walls and ceiling. Some spray leaves the camera frame. The largest number of off-camera centres changed from 33 to 24 with APIC, 3 to 0 with filtered FLIP and 28 to 86 with 98% FLIP. The count measures framing and cannot detect sub-frame contacts or the full extent of a reconstructed surface.

## Cost of the velocity fit

The [implementation](../fluid/flip.blood) sorts marker indices stably by lower grid plane. In the original schedule a fit visits both neighbouring layers of markers on each plane. A dense band now scatters each loaded marker into two neighbouring planes. After solving the current plane it can gather both contributions from that plane and the previous one. Overlapping bands still read all contributing markers. They write only the results for their own indices. A barrier precedes the velocity update.

The rolling path keeps three planes. With padded area $S$ and $m$ markers per band, its two extra planes cost $352 S$ bytes. Use this path when $\lfloor m/44\rfloor\ge S$, which caps the extra payload at eight bytes per marker. Sparse bands keep the single-plane schedule. Both round each plane's velocity correction to single precision before combining them. The regression tests cover switching schedules, empty layers, density and volume weighting, split bands, momentum and kinetic energy.

The fit makes no change to particle positions or marker volumes. The [fit-only tests](../fluid/flip_tests.blood) examine its effect on momentum and energy in isolation. As the vortex test shows, this cannot establish angular momentum conservation over complete fluid steps.

### Serial waves

We ran Blood 0.0.22 at `--opt 3` on an Apple M2 Max with macOS 14.6.1. Each command starts a fresh process. At 32 cells along the wave and 4 across, we timed four periods. At 48 by 6, we timed two. Both use regular seeding, $A/L=0.02$, gravity alone and a time step capped at 1/192 of the linear period. All FLIP rows use fraction 1, with fit strength either zero or one.

The table shows median user CPU seconds for a whole command, including diagnostics. A change compares the two medians. The range uses the eight individual percentage changes, pairing runs from the same round. The last column counts pairs where the new version used less CPU time. A negative change means less time.

| Transfer | Cells | v1.2.0 | v1.2.1 | Change | Paired range | Faster |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| APIC | 32 | 2.310 | 2.320 | +0.4% | −0.9% to +0.9% | 1/8 |
| APIC | 48 | 3.950 | 3.985 | +0.9% | −3.7% to +1.0% | 1/8 |
| FLIP | 32 | 2.170 | 2.195 | +1.2% | 0.0% to +3.2% | 0/8 |
| FLIP | 48 | 3.730 | 3.760 | +0.8% | −6.3% to +1.6% | 1/8 |
| FLIP with fit | 32 | 3.430 | 3.060 | −10.8% | −11.3% to −6.4% | 8/8 |
| FLIP with fit | 48 | 5.860 | 5.210 | −11.1% | −11.5% to −10.5% | 8/8 |

At 32 and 48 cells, the extra cost of enabling the fit at 100% FLIP fell from 58.1% and 57.1% to 39.4% and 38.6% respectively. The complete filtered waves took less CPU time in all 16 pairs. The APIC and unfiltered FLIP changes were much smaller and their median CPU times increased at both sizes. The results apply to these short serial runs on this machine. They exclude rendering.

To separate the fit schedule from changes in the flow, we also compiled v1.2.0 with only `flip.blood` and its tests updated. For both fit settings its wave CSV matched v1.2.0 byte for byte. With the fit enabled the schedule alone reduced median CPU time by 11.4% and 11.6% at 32 and 48 cells respectively. With the fit disabled it changed by 0.0% and +0.1%. The latter gives a control for variability between builds and runs.

We used eight rounds at each grid size, with eight commands per round. Each command occupied every position once, and each ordered pair of distinct commands occurred once as immediate neighbours within a round. Every repeat of the same command gave identical CSV. The [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) includes the order, raw times and a Blood program to recompute the comparisons. See `timing.csv`, `bench/timing.csv` and `bench/cost.csv` for all 192 observations and 32 summaries including wall times.

### Isolated fit

In a separate test the particles stay in place while the fit updates their velocities. Each process warms up once, then times only repeated calls to the fit. We alternate which version runs first across eight pairs. The three narrow tanks use jittered markers with seed 93871. The square tank uses a regular layout. Times are median elapsed nanoseconds per marker per call. The range again gives the spread of paired percentage changes.

| Length × width | Markers | Calls | v1.2.0 | v1.2.1 | Change | Paired range | Faster |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 × 2 | 2,048 | 1,000 | 99.37 | 90.12 | −9.3% | −12.1% to −8.2% | 8/8 |
| 32 × 4 | 16,384 | 240 | 99.82 | 68.59 | −31.3% | −32.3% to −30.5% | 8/8 |
| 48 × 6 | 55,296 | 80 | 99.89 | 68.21 | −31.7% | −32.8% to −30.3% | 8/8 |
| 32 × 32 | 131,072 | 32 | 98.04 | 67.57 | −31.1% | −31.9% to −30.5% | 8/8 |

The smallest tank stays on one plane because $\lfloor 2048/44\rfloor=46$ is below its padded area of 120. Its 9.3% decrease cannot come from reusing planes. The other three use the rolling schedule and took 31.1–31.7% less time. The initial and final velocity checksums match across versions in all 32 pairs. This checks repeatability on these layouts. The tests of individual velocities and conservation are separate.

## Model checking

Blood's [`verify` package](https://github.com/anomalyco/blood/blob/v0.0.22/pkg/verify/space.blood#L176-L207) explores each of the following finite models by breadth-first search. It is a test dependency pinned to Blood 0.0.22. Both tests require exhaustion and assert the number of reachable states and generated edges. Each edge runs the actual code on its source and destination with the same scratch storage.

| Test | State | Reachable | Generated edges |
| --- | --- | ---: | ---: |
| [Pressure steps](../fluid/height_model_tests.blood) | Two columns, eight profiles each, six face normals, four transverse directions | 1,536 | 24,576 |
| [FLIP fit](../fluid/flip_model_tests.blood) | Four slots, each empty or in one of three parcels, one or two worker bands, one of two fit schedules | 1,024 | 14,336 |

The first checks reciprocal links against a separate rule for the prescribed cuts, liquid and solid roofs, normal and side conductances, the diagonal and reuse of a cleared map. The second checks stable spatial ordering, coverage and the expected mean velocity for coincident markers in each parcel. It invokes both schedules directly and changes schedules across edges. It simulates the partitioning in sequence. Concurrent execution has separate native tests.

We also injected individual faults in temporary copies and replayed each shortest counterexample. The archive includes each patch, verdict, witness and replay test.

| Fault | Shortest path in actions |
| --- | ---: |
| Leave the pressure lookup dirty | 1 |
| Allow links under a solid roof | 2 |
| Allow links through separated liquid | 2 |
| Accept a height difference of a full cell | 2 |
| Multiply by a side cut in place of division | 2 |
| Lose the scatter into the next plane | 2 |
| Ignore markers across a band boundary | 4 |

These results cover the enumerated transitions and assertions. They cannot certify arbitrary histories, floating-point inputs, the full fluid evolution or every thread interleaving. The [manufactured modes](../fluid/height_response_tests.blood), [irregular weighted markers](../fluid/flip_tests.blood) and physical comparisons test other properties.

## How much lag is physical?

A wave can run late for two reasons. The numerical method changes its speed, and the usual linear formula neglects the wave's own finite amplitude. To estimate the latter effect, the [reference solver](../demos/waves/reference.blood) repeats the initial value problem with a different representation of the liquid. It shares the phase measurement with the marker experiment. It uses no Deluge forces, transfers, interface reconstruction or pressure code.

### Initial condition and measurement

In the channel let $L=0.01$ m, depth $D=L/2$, $k=\pi/L$, and $g=9.81$ m/s². Ignore viscosity and surface tension. The [linear gravity-wave frequency](https://ocw.mit.edu/courses/12-802-wave-motion-in-the-ocean-and-the-atmosphere-spring-2008/fca533a5edb5f5d3e975ec4c2e63019f_MIT12_802S08_lec03.pdf#page=10) is $\omega=\sqrt{gk\tanh(kD)}$ and $P=2\pi/\omega$. Start with a flat surface and the velocity potential

$$
\phi(y,z,0)=\frac{A\omega}{k\sinh(kD)}\cos(ky)\cosh(kz).
$$

Here $z$ is measured up from the bottom. The initial surface velocity is $A\omega\cos(ky)$. The linear solution has elevation $A\cos(ky)\sin(\omega t)$. Deluge measures the change in the marker average of $\cos(ky)$ multiplied by $2D/A$. For a uniformly sampled liquid column that equals the first cosine coefficient of its surface elevation divided by $A$. The marker estimate includes errors in sampling and local volume. Subtracting the initial average removes a constant offset.

Each window spans one **linear** period. [Integrate](../demos/waves/signal.blood) the piecewise linear signal against the sine and cosine at $\omega$. Phase in cycles is the angle of the resulting vector divided by $2\pi$, with a positive value for a lead. The raw CSV wraps at half a cycle. A phase becomes hard to interpret when the harmonic nearly disappears. We also report the half-range of the sampled signal, $({\rm crest}-{\rm trough})/2$. It can differ from the length of the Fourier vector.

### An independent calculation in Blood

Use length unit $L$, time unit $1/\omega$ and vertical coordinate $Z$ measured from the still surface. Write $a=A/L$ and $G=1/(\pi\tanh(\pi/2))$. Evolve elevation $\eta$ and the potential trace $\psi$ at $M$ midpoint nodes across the tank. For horizontal and vertical velocities $(u,w)$ evaluated at the moving surface, the kinematic and dynamic conditions give

$$
\eta_t=w-u\eta_y,\qquad
\psi_t=-G\eta-\tfrac12(u^2+w^2)+w\eta_t.
$$

We used [Wilkening and Vasan, section 1 and equation (2.5)](https://math.berkeley.edu/~wilken/papers/afm_dno.pdf). Their discussion of the Ablowitz–Haut expansion also explains why evaluation on a moving boundary may become unreliable. With reflecting walls, the basis here is

$$
\phi(y,Z)=\sum_{m=0}^{M-1} b_m\cos(m\pi y)\cosh(m\pi(Z+1/2)).
$$

At every Runge–Kutta stage solve for the coefficients that reproduce $\psi$ at $Z=\eta(y)$. Each column is rescaled by $2e^{-m\pi/2}$ before elimination with partial pivoting. Differentiate the expansion directly for $u,w$ and use a cosine transform of $\eta$ for its slope. Start with $\eta=0$ and $\psi=Ga\cos(\pi y)$. Advance by classical fourth-order Runge–Kutta in double precision. No periodicity in time is imposed. This is a smooth two-dimensional potential-flow reference. Breaking, viscous layers, entrained air and vorticity fall outside its scope.

| $A/L$ | Phase after 40 periods | Phase after 100 periods |
| ---: | ---: | ---: |
| 0.005 | −0.00095 | −0.00239 |
| 0.010 | −0.00379 | −0.00957 |
| 0.015 | −0.00854 | −0.02154 |
| 0.020 | −0.01520 | −0.03833 |
| 0.025 | −0.02378 | −0.05997 |
| 0.030 | −0.03430 | −0.08650 |

The table uses 24 nodes and 768 steps per period. We also ran $a=0.0001$. Across all seven amplitudes and all 100 windows, doubling the step count from 384 to 768 changed phase by less than $6\times10^{-8}$ cycles. At 384 steps the 16- and 32-node phases differed by less than $10^{-13}$ cycles. At the table settings the largest sampled relative energy change was below $4\times10^{-10}$ and the absolute mean level below $10^{-15}L$. These are empirical checks, with energy and level sampled at window ends. In reference units the energy per unit width and density is $\tfrac12\int_0^1(G\eta^2+\psi\eta_t)\,dy$.

As a separate check, the [Tadjbakhsh–Keller expansion](https://doi.org/10.1017/S0022112060000724) for periodic standing waves, quoted in [Wilkening and Yu, equation (4.3)](https://math.berkeley.edu/~wilken/papers/water2.pdf#page=16), gives a leading relative frequency change of

$$
\frac{9/T^4-12/T^2-3-2T^2}{64}(\pi a)^2,\qquad T=\tanh(\pi/2).
$$

At $a=0.02$ this predicts **−0.03842%**. The mean drift of the numerical reference, the change of phase from window 1 to window 100 divided by 99, is **−0.03851%**. The initial conditions agree with the periodic family to first order. Higher harmonics can evolve differently. The [tests](../demos/waves/reference.blood) also recover the velocities and time derivatives of a known harmonic on a nonflat interface.

## Why a pressure filter changes the period

This section derives the long-wave coefficients used here. It applies to an axis-aligned, level interface halfway between two pressure samples, with two equally spaced markers per axis per cell, constant density, gravity and no surface tension. It holds positions fixed when analyzing each transfer. A moving pressure domain, the history in FLIP, finite time steps and a changing marker distribution all lie outside that calculation.

### Pressure on the staggered grid

Following the [ghost-pressure construction in Bridson and Müller-Fischer](https://www.cs.ubc.ca/~rbridson/fluidsimulation/) ([course notes](https://perso.liris.cnrs.fr/nicolas.pronost/UUCourses/GamePhysics/literature/Fluid%20Simulation.pdf#page=50)), impose the pressure at the reconstructed interface and use the same cut in the linear system and the final face gradient. Take a horizontal cosine mode with grid spacing $h$, depth $Nh$, $\xi=kh$ and $s=\sin^2(\xi/2)$. The interior discrete Laplace equation has vertical recurrence

$$
p_{j+1}-(2+4s)p_j+p_{j-1}=0,\qquad \alpha=2\operatorname{asinh}\sqrt{s}.
$$

Measuring $j$ up from the bottom, reflection gives $p_j\propto\cosh((j+1/2)\alpha)$. At the top, prescribe the average of the last wet pressure and its ghost. Divide their difference by $h$ and by the prescribed value. This gives the surface normal derivative per unit boundary value

$$
q_h=\frac{2}{h}\tanh(\alpha/2)\tanh(N\alpha).
$$

The continuum value is $q=k\tanh(kD)$. At fixed $d=kD=N\xi$,

$$
q_h/q=1-\left(\tfrac16+\frac{d}{6\sinh(2d)}\right)\xi^2+O(\xi^4).
$$

We compensate the depth-independent part. The depth correction remains, particularly in shallow water.

### Motion of the sampled surface

Now count **faces down** from the top. Normalize their vertical velocity amplitudes to $W_0=1$, so $W_j=\sinh((N-j)\alpha)/\sinh(N\alpha)$. Write $U_j$ for the tangential amplitude against negative sine, half a cell below face $j$. Cellwise incompressibility gives $2\sqrt{s}\,U_j=W_j-W_{j+1}$.

Displace each marker infinitesimally by the interpolated velocity. Differentiate the sum of the two deposited volumes straddling the interface. Averaging the vertical velocity at depths $3h/4$ and $5h/4$ gives the first term below. Horizontal flux uses all three layers at $h/4$, $3h/4$ and $5h/4$. The air sample of the tangential impulse is $2U_0-U_1$, so the mean tangential weights are $15/16$ and $1/16$. The trilinear interpolation and the derivative of the horizontal deposit give different horizontal factors.

$$
R_h=(1-\tfrac34s)\frac{1+6W_1+W_2}{8}
       +(1-\tfrac12s)\frac{15-14W_1-W_2}{16}
   = 1-\frac{\xi^2}{8}+O(\xi^3).
$$

A complete interior volume contributes only at third order here. With the horizontal factors set to one, its derivative at the first inward centre is $(W_0-3W_1+3W_2-W_3)/16$. The correction from the horizontal factors multiplies first differences of $W$ by $O(\xi^2)$. The imbalance $3/4-c_0+c_+$ used in one trial below has derivative $-s[5(W_0-W_1)+(W_1-W_2)]/32$. These quantities leave the quadratic coefficient unchanged. The resulting depth-independent loss in **squared** gravity-wave frequency is $(1/6+1/8)\xi^2=7\xi^2/24$.

### What returns to the grid

[Ding, Shinar and Schroeder, section 3.1.1](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf#page=10) analyze transfers in Fourier space on a periodic grid with a repeated marker pattern. Here we ask how much of **one pressure impulse** returns in its original mode in a bounded tank. In PIC and FLIP the new impulse goes to particle velocities by trilinear interpolation. Apply a second transfer back to the faces, with positions frozen. Project the result onto the original mode, weighting the top normal face by half a cell and all interior faces by one. This is an amplitude projection. Its square alone cannot describe the energy in the other modes.

For an interior sample the one-dimensional round trip has weights $(3,10,3)/16$. On the harmonic extension the horizontal and vertical factors are $H=1-3s/4$ and $1+3s/4$. Their product differs from one only at fourth order. The boundary terms survive at lower order.

* At the top normal face only the lower half of the tent has markers. The result is $H[W_0+3(W_1-W_0)/8]$ away from the ends.
* At the top tangential face the deposited weight is $7/8$ of a full tent. With the same exterior impulse as above the result is $H[U_0+3(U_1-U_0)/28]$.
* At the bottom tangential face the mirrored value gives $H[U_{N-1}+3(U_{N-2}-U_{N-1})/14]$.
* At the two end walls the vertical component gathers a reflected value but lacks markers on the other side for the return transfer. The end weights are $(11,3)/14$. For an $n$-column cosine mode, use $H-3s(1-s)/(7n)$ in place of $H$ for the projection of the vertical component.

With the common cosine norm removed, summation by parts gives the squared norm of the original mode as $1/(h q_h)$. In the top two terms $W_0-W_1\sim\xi\coth(d)$, $U_0\sim\coth(d)$ and $U_0-U_1\sim\xi$. Multiplying the projection loss by $h q_h\sim\xi\tanh(d)$ leaves

$$
\left(\tfrac12\cdot\tfrac38+\tfrac3{28}\right)\xi^2=\tfrac{33}{112}\xi^2.
$$

The other boundaries enter at higher order for a fixed physical mode.

For APIC take a separable product of two interpolated functions. Write $H$ and $V$ for their one-dimensional round trips. In one dimension the derivative of a linear interpolant restores the nodal value exactly when extrapolated from any marker in its interval. The two affine terms therefore add $(1-H)V+H(1-V)$ to the trilinear result $HV$. The remaining error operator is $(1-H)(1-V)$. Its interior contribution is fourth order and the first-order term on the upper edge is multiplied by the horizontal second-order loss and the edge's share of the norm. There is no quadratic loss in this APIC projection. The derivation uses a full affine update with a regular marker pattern. Attenuating the affine part in sparse regions changes it.

This calculation does not predict the damping of a complete PIC step, the extra filter on the velocity retained by FLIP or the feedback of the following projection.

The [manufactured pressure test](../fluid/height_response_tests.blood) applies boundary values to the actual pressure solver in a 16-column, eight-cell-deep tank. At mode numbers 1, 3, 7 and 13 it checks the top velocity within $10^{-5}$, the three volume responses within $2\times10^{-5}$ and both trilinear and APIC mode projections within $2\times10^{-6}$. Removing the end-wall contribution missed that last tolerance even at the first mode.

## Estimating a level from moving markers

The solver has two related problems. A noisy pressure height accelerates resting water. Smoothing that height can slow a real wave. The [new reconstruction](../fluid/height.blood) uses the volume on both sides of an interface, then smooths along connected columns with a known small-wavenumber response. It applies when `Options.ghost_surface` is enabled. The flag still defaults to false on `Options {}`.

### Local estimate

Measure length in cells. Write $c_0$ for the volume deposited at the last wet pressure sample, $c_+$ at its air neighbour and $c_-$ one step inward. For a horizontal surface at distance $d$ from the wet sample and two regular markers per axis, the linear hats give, for $1/4\le d\le3/4$,

$$
c_0=5/8+d/2,\qquad c_+=d/2-1/8,\qquad c_-=1.
$$

The local estimate $c_0+c_+-1/2$ is exact there. It is also insensitive to a transfer of marker volume between those two samples. With equal independent infinitesimal **normal** marker shifts, write $Y_0,Y_1,Y_2$ for the outward volume fluxes between successive samples, starting at the crossing and moving inward. At rest the crossing has half the support of each full interior interval. With tangential marker positions held fixed the three fluxes have variances in the ratio $1:2:2$.

The pair sum sees $Y_1$. The inward residual $e_2=c_--1$ sees $Y_2-Y_1$. Adding half of it averages two independent estimates with equal variance and leaves the response to $Y_0$ at zero. The variance in this model drops by half. The [unit tests](../fluid/height_tests.blood) exercise all three fluxes and translate a flat lattice through 15 offsets at two densities.

We also tried a second residual $e_1=3/4-c_0+c_+$ that vanishes on the same lattice. Adding $a e_1+b e_2$ gives error $2aY_0+(1-a-b)Y_1+bY_2$. Minimizing $4a^2+2(1-a-b)^2+2b^2$ gives $a=1/5$, $b=2/5$. This predicts less noise at rest, but it makes the estimate sensitive to transfers between the crossing samples. It also gave the smallest jittered gravity waves a larger phase lead. We retained $a=0$, $b=1/2$. Moving markers develop correlations and can travel sideways, two effects omitted from the variance calculation.

In code, add half the inward residual to the existing piecewise [face height](../fluid/capillary.blood), limit it to $\pm1/8$ cell and fade it by $\operatorname{clamp}(8\min(c_+,1-c_0),0,1)$. Use a column only if a single normal has a clear crossing, $c_0\ge1/2>c_+$, $c_--c_+\ge1/2$, a liquid inward sample and another wet centre or solid backing. Ambiguous corners and thin sheets retain the local construction.

### Surface neighbourhood

Link columns in the four tangent directions. They must face the same way and end at most one row apart. Across a step there must be a connected liquid path below and air path above. Reject a height difference over half a cell after including the row offset. Each missing link contributes zero difference, the reflecting condition. This avoids smoothing through a wall or joining the two sides of a thin gap.

Let $L_g$ be the symmetric, unnormalized graph Laplacian and $S=I-L_g/8$. We use [Taubin's polynomial view of smoothing](https://www.cs.jhu.edu/~misha/Fall07/Papers/Taubin95.pdf) to analyze our own filter. The degree bound gives $0\le L_g\le8I$, so $S$ has eigenvalues in $[0,1]$. A Fourier mode on a rectangular patch has eigenvalue $1-\lambda$ for $S$, where

$$
\lambda=\tfrac12(\sin^2(k_xh/2)+\sin^2(k_yh/2)).
$$

With no unfitted FLIP velocity carried over, the untapered height multiplier is

$$
F(\lambda)=\tfrac18+\tfrac78(1-\lambda)^{16}(1+\gamma\lambda),\qquad
\gamma=16+\tfrac{64}7 C.
$$

Choose $C=7/24$ for APIC and $C=7/24+33/112$ for PIC and FLIP from the derivation above. Then $F=1+C(kh)^2+O((kh)^4)$ for $k^2=k_x^2+k_y^2$. The one-dimensional derivation motivates using the same isotropic leading term in both tangent directions. The square-tank study checks how well this extends to real transfers. The 16 averaging steps (two-cell standard deviation per tangent axis on an infinite patch) and one-eighth local fraction are engineering choices. At zero carry a local signal keeps a checkerboard mode visible to the pressure solve.

### Pressure and the FLIP residual

In the [midpoint gather](../fluid/grid.blood), given FLIP fraction $f$ and fit strength $b$, the incoming particle velocity $v$ contributes $a v$ with $a=f(1-b)$. The fitted velocity contributes $fb\hat v$. The two sampled grid terms are $u_1-fu_0$, with $u_0$ taken before the grid update. This is before any velocity limits, drag or contact. As $a$ approaches one, velocity missing from the grid can persist for many steps. [Ding, Shinar and Schroeder](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf#page=2) discuss the null space of the transfer. A velocity residual can contain both unresolved and resolved modes.

The first candidate used the same pressure multiplier at both ends of this range. Its fast particles motivated the [additional experiments](#fast-particles-with-flip). We then tried matching the earlier tangential smoother to second order away from the long-wave correction. On a flat patch that smoother has multiplier $(1-L_x/4)(1-L_y/4)$, with $L_x,L_y$ the two directional Laplacian eigenvalues and $\lambda=(L_x+L_y)/8$. It differs from $(1-\lambda)^2$ by $-(L_x-L_y)^2/64$. The latter uses two passes on any of our graphs. Add a term that restores the desired slope at zero, then weight the two responses by the raw FLIP coefficient $a$.

$$
\begin{aligned}
G(\lambda)&=(1-\lambda)^2+(2+8C)\lambda(1-\lambda)^{16},\\
F_a(\lambda)&=(1-a)F(\lambda)+aG(\lambda).
\end{aligned}
$$

PIC, APIC and fully fitted FLIP use $a=0$. Both terms give the same leading correction to the phase. They can act quite differently at shorter wavelengths. At $\lambda=1/4$ the two trilinear multipliers are **0.1806** and **0.5793**. At the largest graph frequency $\lambda=1$ they are $1/8$ and $0$. This interpolation is an empirical choice for a numerical boundary estimate. It does not impose a new physical condition on the liquid or explicitly change the particle velocity filter.

The calculation uses only differences. A constant physical level receives exactly zero correction. With fixed $a$ the minimum gain is at least $(1-a)/8$. Put $c=8C$. The derivative divided by $1-\lambda$ in the interior is

$$
(1-\lambda)^{14}\left[c+2a-17(c+14-12a)\lambda\right]-2a.
$$

It starts positive and decreases until the bracket reaches zero. Beyond that point it cannot be positive. The peak for $a=0$ is at $(\gamma-16)/(17\gamma)$. For other values we bisect in $[0,1/17]$. Maximum gains rounded upward are **1.00941** for APIC and **1.03220, 1.04308, 1.06307, 1.06429** for trilinear transfers with $a=0,0.5,0.98,1$ respectively. The last bound applies throughout by convexity of the combination. This covers one untapered application of the linear filter.

### Keeping a step in balance

An early version multiplied the final change at each site by $t_i=\min(1,8\min(c_0-1/2,1/2-c_+))$ to ease the switch between pressure rows. This loses cancellation when neighbouring sites have different weights. In a [two-terrace test](../fluid/height_tests.blood), the summed height of one terrace changed by 0.0192 cells. The release exchanges a single signed quantity across each link, with a common factor $\min(t_i,t_j)$ at both ends.

Write $H$ for the vector of input heights on a common axis. Use

$$
B=\left(\sum_{j=0}^{15}S^j-\gamma S^{16}\right)H.
$$

Without taper the desired change is $\tfrac78(S-I)B$. In code, $v=(S-I)H$ uses **relative** heights across each link, including the offset between pressure rows. Expand $S^jH=H+\sum_{k=0}^{j-1}S^k v$. This avoids subtracting large absolute coordinates and gives

$$
B=(16-\gamma)H+\sum_{k=0}^{15}(15-k-\gamma)S^k v,\qquad
\Delta H_i=\frac7{64}\sum_{j\sim i}\min(t_i,t_j)(B_j-B_i).
$$

For nonzero carry, replace $B$ by

$$
B_a=(1-a)B+a\,\tfrac87\left[I+S-(2+8C)S^{16}\right]H.
$$

The coefficient of $H$ in the difference formulation stays $16-\gamma$. Add $-a/7$ to the coefficient of $v$ and $a(1+k-16/7)$ to those of $S^k v$ for $1\le k\le15$. This requires the same 16 passes. All links then use $B_a$ in the final exchange.

Each link contributes equal and opposite changes, so the sum is preserved on each connected patch before rounding and limiting. The two-terrace test checks this to $2\times10^{-6}$ cells on each side of a wall under APIC and FLIP. The cancellation covers pressure heights. It does not enforce conservation of the entire reconstructed liquid volume.

Clamp cuts to $[0.001,1]$. Where a step exposes a single side face, linearly intersect the two reconstructed heights with the horizontal line through the upper pressure sample. The diagonal, capillary right-hand side and final face gradient all use the same conductances. The jump itself still uses the [curvature method](FREE_SURFACE.md) on the volume indicator.

The [six-column check](../fluid/height_tests.blood) evaluates the polynomial directly on absolute levels in double precision. Across all $3^6=729$ choices of $t_i$ in $\{0,1/4,1\}$ for APIC and trilinear transfers at four carry amounts, the difference implementation agrees within $10^{-6}$ cells. This includes zero-weight links and a change of the active pressure row.

#### What survives a spatially varying taper?

With links, transfer settings and weights frozen, the operator can mix Fourier modes. We can still bound its eigenvalues. Write $L_t$ for the Laplacian with edge weights $\min(t_i,t_j)$ and $P$ for the polynomial mapping $H$ to $B_a$. Put $R=-7P/64$. The final operator before clipping is $I+L_tR$.

Each edge contributes its weight times a squared difference to the Laplacian quadratic form, so $0\preceq L_t\preceq L_g$. Define $K=L_g^{+1/2}L_t^{1/2}$, where the first factor inverts the square root only on the range of $L_g$. Then $KK^\mathsf{T}\preceq I$ and $L_t^{1/2}=L_g^{1/2}K$. Since $R$ commutes with $L_g$,

$$
L_t^{1/2} R L_t^{1/2}
  = K^\mathsf{T} [F_a(L_g/8)-I] K.
$$

The right side is symmetric. Its quadratic form on a unit vector lies between $-(7+a)/8$ and $\max F_a-1$, since $K$ cannot increase the vector length. The nonzero eigenvalues of $L_tR$ are the same as those of the left side, by exchanging the factors $L_t^{1/2}$ and $L_t^{1/2}R$. Thus all eigenvalues of the frozen update lie in $[(1-a)/8,\max F_a]$. The update itself need not be symmetric. The eigenvalues alone give no energy guarantee for a full solver step.

#### Can a mixture grow more than any one mode?

Yes, in the usual Euclidean norm. For six columns in a line, take tapers $(1,1,0,1,1,0)$ and a height perturbation proportional to $(5,5,-5,-2,-3,0)$. With the APIC coefficient the ratio of output to input norms is **1.02293**, above the individual eigenvalue bound 1.00941. This is a test of the linear map with prescribed tapers, without a claim that those tapers arise from those heights.

There is a common **weighted** norm for any sequence of tapers on a **fixed graph and transfer setting**. We give the derivation here because testing only the eigenvalues could miss this distinction. Work orthogonally to the constants on every component. Put $y=L_g^{+1/2}H$ and

$$
D=F_a(L_g/8)-I,\quad A=L_g^{+1/2}L_t L_g^{+1/2}.
$$

Then $0\preceq A\preceq I$. One update is $y\mapsto y+w$ with $w=ADy$. It satisfies $\|w\|^2\le w^\mathsf{T}Dy$ since $A^2\preceq A$. Set $m=\max F_a$, $q=m^2-1$ and $Q=(qI-D)/(2m^2)$. We claim

$$
(y+w)^\mathsf{T}Q(y+w)\le m^2 y^\mathsf{T}Qy.
$$

Subtract the right side and add the nonnegative $w^\mathsf{T}Dy-\|w\|^2$. In an orthonormal eigenbasis of $D$, each resulting two-variable quadratic form has matrix

$$
\begin{pmatrix}-qp&p+r/2\\p+r/2&p-1\end{pmatrix},
\qquad p=\frac{q-r}{2m^2},
$$

where $r$ is the corresponding eigenvalue of $D$. Since $0\le 1+r\le m$ and $m>1$, we have $0<p<1$. The determinant is $q[m^2-(1+r)^2]/(4m^2)\ge0$. Each form is nonpositive. Thus the weighted norm grows by at most $m$ per application even if the taper changes. With the example above its ratio is **0.97439**.

The archive's `bench/gain` program constructs the operator directly on the six-column path, uses cosine modes for the metric and checks the inequality for **all input vectors** numerically by Cholesky factorization for all five settings above and all 729 taper patterns. It repeats the test for the three nonzero carry values with the alternative half-local pressure rule from the comparison. This concerns the filter alone. Changing the graph changes the norm. Clipping, particle motion and the rest of the solver are outside the result.

### Volume correction near air

A small grid-divergence residual cannot guarantee that trilinearly advected markers preserve local volume. [Schroeder, Roy Chowdhury and Shinar](https://www.cs.ucr.edu/~shinar/papers/2022_div_free.pdf) study divergence-free reconstruction, and [Kugelstadt and colleagues](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf) solve a separate implicit density problem. Deluge keeps its [local position correction](STABILITY.md) and changes the input to it. The formula here is a Deluge heuristic.

Consider an occupied pressure cell, $e=c_0-1$, and the minimum volume $m$ among its nonsolid face neighbours (one if none). As before, a deficit next to an unmarked open neighbour below $1/4$ receives zero correction. Otherwise let

$$
u=\min(8|e|,1),\qquad b=\operatorname{clamp}(4(m-1/2),0,1),\qquad
\tilde e=e[u+b(1-u)].
$$

This retains the full response above one nominal marker volume or when every open neighbour reaches the supported-interior threshold of $3/4$. Near a cut it reduces the response to small discrepancies that may reflect a genuine surface displacement. A marker-free pressure node admitted by the [interior support test](../fluid/volume.blood) keeps its full defect. The pressure-dependent rate, limits and position-only update are unchanged. This construction preserves marker weights in a closed tank. It does not enforce exact local volume or conserve energy.

### Alternatives tested during development

The measurements include six earlier variants, the source changes and all 145 runs in `variants/`. These were part of method selection. Three early versions used a different loop for collecting conductances. The comparison below keeps that loop the same within each pair.

* With the stronger interior response described below and site tapering, changing the local residual weights $(a,b)$ from $(0,0.5)$ to $(0.2,0.4)$ moved the median phase of the small jittered APIC wave from +0.0301 to +0.0775 cycles. The filtered value moved from +0.0127 to +0.0779. The second choice reduced the median peak speed for both. This used six seeds, $A/L=0.005$, 32 cells and 40 periods. The nonlinear reference phase was −0.00095.
* Tapering every edge on every diffusion pass gave **71.46%** amplitude, −0.1305 cycles and $0.440 A\omega$ peak sideways speed after 100 periods at 48 cells with the regular APIC layout. Applying the common taper only in the final exchange gave **80.02%**, −0.0811 cycles and $0.148 A\omega$. In the 48-cell narrow capillary channel the every-pass version gave a lower peak speed (1.398 vs. 1.581).
* Keeping that final exchange, we also tried increasing the interior factor multiplying the volume error from 1 to $2-u$. This gave **83.77%** amplitude, −0.1434 cycles and $0.138 A\omega$ peak sideways speed on the same APIC gravity test. The stronger response reduced the lead of small jittered waves, but increased lag here and in the 32-cell regular APIC and filtered runs.

## Reproduction

### Check the report

For a quick check, download the [measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip), [report](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Comparison.html) and [checksums](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/SHA256SUMS) into an empty directory. With Blood 0.0.22 on your path, run the commands below there. The script checks the archived data, rebuilds the tables and chart, recovers the 30 embedded frames and reconstructs the HTML. It compares the results byte for byte. This tests the analysis of the saved runs. It does not rerun the simulations. A different compiler or math library can change the last digits.

```sh
grep -F '  Deluge-v1.2.1-' SHA256SUMS | shasum -a 256 -c - &&
    unzip -q Deluge-v1.2.1-Measurements.zip &&
    sh Deluge-v1.2.1-Measurements/check-report.sh Deluge-v1.2.1-Comparison.html
```

### Rerun the simulations

Use the [tagged workspace](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.2.1), including its examples and the v1.2.0 tag, and Blood 0.0.22. Run the following from the repository root. The first two commands prepare the release driver. The wave commands print CSV to standard output.

```sh
tools/blood pkg fetch
tools/blood --frozen build waves.main --opt 3 -o /tmp/deluge-waves
/tmp/deluge-waves balance 32 93871 apic
/tmp/deluge-waves transfer 32 40 271828 1 1 192 0.015 gravity
/tmp/deluge-waves reference 24 40 768 0.015
/tmp/deluge-waves modes 16 2 6791 apic
/tmp/deluge-waves transfer 32 100 0 apic 0
/tmp/deluge-waves transfer 48 8 93871 0.98 0 192 0.02 gravity
/tmp/deluge-waves verify
```

See the [command guide](../demos/README.md#still-water-a-nonlinear-reference-and-square-tanks) and [measurement script](../tools/measure.sh). The [release check](../tools/verify-release.sh) compares eight Fourier windows with a 16-node, 384-step nonlinear reference for three waves at $A/L=0.02$, seed 93871. It requires phase within 0.01 cycles and harmonic amplitude within five points in every window. The peak speed must stay below $1.5A\omega$ for 32-cell APIC and filtered FLIP and below $2A\omega$ for 48-cell 98% FLIP. v1.2.0 first exceeded the phase tolerance in window five with APIC and window four with filtered FLIP. In the 48-cell case it first exceeded the phase limit in window five. The first candidate passed the phase and amplitude checks in that window, but failed on speed. These are regression thresholds on development cases.

The [archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) includes exact arguments and line counts for the principal 231 cases per version and 56 reference integrations. Its README covers both solvers, the alternative methods, additional controls, timing order, model checking, plots and image comparison. Some long runs take many minutes each. Use an empty output directory and verify the release checksums before running downloaded code.

The [interactive report](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Comparison.html) works locally with no network access. It contains selected comparisons and all 30 images. `statistics.csv` in the measurement archive includes paired summaries and the raw files give every window, including the configurations where the previous version was more accurate.
