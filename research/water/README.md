# Still water, moving waves and the first pressure jump

[How to reproduce the study](REPRODUCE.md) · [Methods and references](METHODS.md) · [Pressure calculation](impulse/README.md) · [Public API test](public/README.md) · [First crossing](public/CROSSING.md) · [Run record](RECORD.md) · [Data](results/)

**Keep the v1.2.3 sampler.** A one-time adjustment to the particle positions made the level pool quieter. It also made some waves less accurate. The clearest failure was the timing of a small wave driven by gravity and surface tension together. It persisted on the reserved seeds at both resolutions and both timestep sizes.

A separate calculation predicts how much surface tension the solver applies at the start of a small wave on a regular lattice. In one of the new tests Deluge applied **46.22% of the ideal pressure jump**. The calculation predicted 46.24%. This close agreement helps locate a substantial error in the simulation. It does not validate the simulation against real water.

The work here uses [the released solver](https://github.com/orderandchaos-mkII/deluge-blood/tree/a8f4591673dee9df46d514628acce81c1624a735). All experimental changes run in disposable copies. The public API, water preset and rendered examples are unchanged.

## Why does a level pool move?

Start with `Options.water()` in a 10 mm tank, 4 × 16 × 16 cells, at rest. Use one regular lattice and eight stratified samples at each depth. The physical target is a level interface. Jittering a finite number of particles changes the sampled surface and the mass deposited on the grid.

The earlier [pressure fix](../../docs/BALANCE.md#pressure-at-the-waterline) addressed a specific problem at a pressure centre. These tests include jitter, viscosity and surface tension. The motion below survives that fix.

| First 100 steps | 8 cells deep | 8½ cells deep |
| --- | ---: | ---: |
| Median particle RMS speed with default jitter, mm/s | 0.20692 | 0.34314 |
| Highest particle speed over all seeds and steps, mm/s | 1.71181 | 4.56849 |
| Particle RMS speed on the single regular lattice, mm/s | 0.000519 | 0.000040 |
| Median particle RMS speed with gravity alone, viscosity retained, mm/s | 0.16862 | 0.29975 |
| Median particle RMS speed with tension alone, viscosity retained, mm/s | 0.11161 | 0.18402 |
| Gravity and tension both removed, mm/s | 0 | 0 |

Each RMS includes every marker after every step. These 100 steps cover about **14.61 ms**. They do not establish how a long simulation will settle.

### A more accurate pressure solve barely changed marker speed

We recomputed the net face velocity in each wet cell after projection. With [tighter pressure settings](results/pressure.tsv), the median of its peak RMS fell by factors of 205 and 155 at the two fills. The median total iterations rose from 52 to 304 and from 104 to 376. The largest relative change in particle RMS speed over the 16 jittered pairs was 0.00243%.

Across 48 further comparisons with four reserved seeds, three tank sizes, two depths and two step sizes, net imbalance fell every time. The largest relative change in particle RMS speed was 0.00596%. More pressure iterations solve the equations for the surface the particles represent. They cannot by themselves make that surface level.

[Temporary controls](variants/) help separate the effects. Suppressing the capillary pressure jump lowered speed RMS in 15 of 16 pairs. Removing the position correction raised it in 15 of 16. Neither control is suitable for production. The two systems interact and their contributions need not add linearly.

## Quieter water can give a worse wave

We moved each equally weighted marker a short distance within its original half-cell stratum, before assigning any velocity. The objective was to make the deposited volumes match the integrals for the filled strata. Four passes were the [first setting](SAMPLING.md) to pass the initial rest tests. The RMS displacement was about 0.027 cell, leaving about 98% of the original RMS scatter around stratum centres.

| Development set | Original | Four passes | Reduction |
| --- | ---: | ---: | ---: |
| 8 cells, median RMS speed (mm/s) | 0.20692 | 0.15286 | 26.12% |
| 8½ cells, median RMS speed (mm/s) | 0.34314 | 0.22949 | 33.12% |
| 8 cells, highest speed (mm/s) | 1.71181 | 1.25853 | 26.48% |
| 8½ cells, highest speed (mm/s) | 4.56849 | 2.60321 | 43.02% |

On the [reserved rest cases](results/rest.tsv), one of twelve groups missed the 25% RMS requirement. The reduction fell to 22.80% in the original tank at 8 cells with the smaller timestep.

For the moving comparison we launched a standing wave from its flat crossing. The target was the [finite-depth linear solution](METHODS.md#standing-waves). These waves use zero viscosity and tighter pressure settings. Each entry below is the change in **error** with four passes. Positive values are worse. The first three columns of changes use differences of medians across eight seeds. The last uses the difference of the largest absolute sample errors across all seeds and times. Amplitude and signal errors are in percentage points of nominal displacement.

| Force | A/L | Amplitude | Phase (cycles) | RMS | Maximum | Decision |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Gravity | 0.005 | −0.10 | +0.00116 | −0.17 | **+3.81** | Reject |
| Tension | 0.005 | +0.10 | −0.00252 | −1.27 | −4.88 | Pass |
| Both | 0.005 | **+1.26** | **+0.00328** | +0.09 | +1.37 | Reject |
| Gravity | 0.015 | −0.28 | −0.00367 | −1.55 | −2.29 | Pass |
| Tension | 0.015 | +0.33 | −0.00279 | −0.94 | −1.63 | Pass |
| Both | 0.015 | +0.30 | **+0.00448** | **+0.80** | +1.58 | Reject |

The [engineering limits](COMPARISONS.md) were +0.50 point, +0.002 cycle, +0.50 point and +2.50 points respectively. One failed group rules out the change. With both forces, all eight smaller waves had worse amplitude error and all eight larger waves had worse phase and RMS error. A group maximum can hide individual losses. For example, at 0.005 with both forces the largest increase within a single pair was 4.84 points.

The [reserved wave tests](results/waves.tsv) failed in **10 of 24 groups**. Four groups failed at each timestep on the 16-cell grid and one at each timestep on the 24-cell grid. The smaller combined wave exceeded the phase limit in all four settings. The larger combined wave passed on both 24-cell runs. Across the original six groups, half jitter, the lattice and the one-, sixteen- and sixty-four-pass controls each missed at least one limit. No replacement reached the mixed-wave acceptance stage.

## How much of the error was already moving?

We launched the same standing mode twice on exactly the same particles, reversing the velocities. We then repeated the run with zero initial velocity, leaving gravity and tension as set for that wave. Subtracting the third trace removes the part predicted by this background run. This is a diagnostic comparison. No subtraction enters the solver or the decisions above.

![Median two-launch errors before and after subtracting the zero-velocity run, by force, amplitude and placement](results/background.svg)

In all 96 jittered comparisons the third trace reduced the component shared by the opposite launches. For small gravity waves on the original sample, the median two-launch error fell from 3.90% to 1.04%. For small tension-only waves it went from 10.45% to 9.86%. [Velocity measurements and the split into odd and even responses](results/signs.tsv) also show a persistent moving error. The even part can include real nonlinear motion. Subtraction cannot uniquely attribute an error to a numerical cause.

## Where surface tension loses strength

We next prescribed a known pressure jump on a flat grid. The projected top velocity agreed with the exact discrete solution to within one part per million in 36 original tests and 20 additional tests. Then we allowed the solver to infer the jump from displaced markers at rest.

![Measured pressure jump as a percentage of linear theory across four wave modes and seven grid sizes](results/impulse.svg)

On a regular lattice the two wider curvature estimates begin to contribute above 32 cells in these tanks. Omitting them increased the first impulse towards the physical target in all 36 displaced tests above that size. The response at 32 cells and below was identical. The [wider estimates](../../docs/STABILITY.md#curvature) also suppress noise. Removing them on the strength of a one-step test would leave their stability role unchecked.

We derived a [linear response for this specific layout](impulse/README.md) and saved [predictions](results/predictions.tsv) before measuring modes 3 and 5. Across the 40 new displaced cases the largest absolute differences between the prediction and Deluge were **0.01570 percentage point** of the ideal pressure jump and **0.01194 point** of the ideal face acceleration. The [individual measurements](results/extra-modes.tsv) include both amplitudes, both ways of moving markers and the 20 prescribed controls.

This is a local verification of a numerical mechanism. The formula assumes a smooth, axis-aligned surface, a regular lattice, infinitesimal displacement about a fixed grid position and zero initial velocity. We have no independent physical measurements here, no general convergence result and no evidence for a claim of research priority.

## Does that result transfer to the water preset?

In a [separate test using the public API](public/README.md), the first grid velocity on an aligned surface changed by less than a percentage point in all 128 comparisons of stratified and regular markers. Half a cell higher, 101 of 128 differences exceeded a point. In one small wave on the regular lattice, a tighter pressure solve brought the velocity from 8.97% to 99.83% of the linear reference. At the same depth and amplitude the preset seed went from 92.83% to 110.17%. The solver residual alone cannot tell us the error of a particular wave.

The [first 100 steps](#why-does-a-level-pool-move) and [first wave impulse](public/README.md#one-very-weak-wave) measure different things. Pressure accuracy barely changed the overall particle speed of the pools at rest. It mattered for the velocity of a very weak mode in a larger grid. A tight solve also left most of the short-wave attenuation intact.

## Which shortfall persisted?

![Displacement over the first quarter period for a weak water wave and a short capillary wave](public/results/crossing.svg)

We [followed selected waves](public/CROSSING.md) to the step nearest the first predicted flat crossing. In the water case with only 8.97% initial face response, the particle displacement RMS error was just 0.0492% of the imposed amplitude. With both tolerances tighter it was 0.0473%. The largest change in either displacement or velocity RMS error in five pairs was below 0.010 percentage point.

In the 32-cell, fifth-mode capillary case, the displacement at the final sample was **50.58% of the imposed amplitude** on the regular lattice and **50.43%** on seed 42. Linear theory gave **0.67%** at that time. The response error extends to the moving wave in those two runs. We cannot ascribe all of it to one calculation or infer a full-period damping rate.

**Next test.** Measure the amplitude and timing of sustained waves at fractional depths while varying pressure precision. Check noise on curved interfaces before changing any curvature filter. Preserving a very small wave at the expense of high-frequency noise would repeat the trade-off that ruled out the placement change.
