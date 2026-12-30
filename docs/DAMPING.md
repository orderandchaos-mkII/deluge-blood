# Why small standing waves change amplitude

**Deluge 1.2.1** · Research note · December 2026

[Reproduction and tables](../research/damping/README.md) · [Primary sources, equations and limits](../research/damping/METHODS.md) · [Published accuracy study](ACCURACY.md#separating-height-and-position-corrections)

The [follow-up study](BALANCE.md) rotates the particles with the wave, tests two simultaneous modes and explains a pressure correction in v1.2.3.

**Small position corrections change what the pressure solver sees.** At a nominal amplitude of 0.48 grid cells, the immediate effect of switching to the current position rule favoured a stronger wave. After 40 periods, the wave was weaker. Replacing one component of the surface estimate [cut the median amplitude gap from 13.35 to 0.76 points](#changing-the-surface-that-pressure-sees). That test required knowing the wavelength. A more general estimate using whole columns of liquid worsened amplitude in all 96 square-tank trials.

**Recommendation.** Keep the solver settings. Pairing the initial marker offsets reduced unwanted motion in all 16 jittered still-water tests with the released pressure method. None of the 12 moving waves improved in both amplitude and phase. [See the placement tests](#pairing-the-initial-offsets).

We ran 1,044 particle trajectories, 48 independent reference calculations and 3,072 tests of the initial surface. The [study record](../research/damping/RECORD.md) distinguishes replays, new tests and follow-ups. The wave and still-water trials reuse some of the same layouts.

## The observation

The [release study](ACCURACY.md#is-the-lost-amplitude-visible-in-velocity) found a puzzling effect. In a 10 mm channel, changing **only how markers are repositioned** could take more than 15 percentage points off a small wave after 40 periods. The effect was much smaller for a larger wave. Both runs used the same pressure algorithm.

The table follows the same 12 combinations of six seeds and two transfers on a 32-cell grid at each amplitude in the [archived measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip). We measure the strength of the wave at its expected frequency over each complete period. This is its [first harmonic](../research/damping/METHODS.md#measurements). Each entry gives the median paired change in percentage points of the target amplitude. Negative means a smaller wave under the current rule.

| Nominal displacement | Period 1 | 10 | 20 | 30 | 40 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0.48 cells | −0.09 | −2.03 | −5.27 | −9.73 | −15.63 |
| 0.80 cells | −0.003 | −0.31 | −1.06 | −1.54 | −1.93 |

**A smaller wave can be more accurate.** In another archived pair, 48-cell APIC with seed 244949 at 0.48 cells, the prior position rule produced 107.17% of the target. The current rule produced 94.97%. Our finer nonlinear reference gives 99.99%. The absolute error fell from 7.17 to 5.02 points even though the wave lost 12.19 points. The phase error increased from 0.0274 to 0.0294 cycles. We therefore report amplitude and phase separately.

## What changed between runs

Each marker carries the same volume. A local estimate of how full each grid cell is can drift as the markers move. Deluge shifts them by a small amount to reduce that drift. Near air a partly filled cell may also be where the surface belongs.

- **Prior** uses the [v1.2.0 position rule](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.2.0/fluid/volume.blood) with the v1.2.1 pressure solver.
- **Current** uses the [v1.2.1 rule](../fluid/volume.blood), which reduces small corrections near the free surface.
- **Zero** sets the shift field to zero. It retains the same pressure algorithm, timestep and collision handling.

The [study design](../research/damping/PLAN.md) separates existing cases from a scan with three new seeds for random offsets, two resolutions, two transfers and seven displacement scales. We tested two ways to transfer velocity between markers and the grid, [APIC and fully filtered FLIP](TRANSFER.md). The inviscid liquid starts level with the velocity of a standing gravity wave. There is no continued forcing. Each run covers 40 linear periods. Amplitude is normalized by the **prescribed** displacement $A$, and $h$ is the grid spacing.

A [separate calculation in Blood](../demos/waves/reference.blood) solves the [nonlinear potential-flow equations](../research/damping/METHODS.md#what-should-the-wave-do) for the same initial wave without particles. Its temporal first harmonic is close to 100% here. Across all 12 amplitude inputs, refining the reference from 24 nodes and 768 intervals per period to 32 and 1,536 changed the final harmonic by at most 0.00042 points. [Separate space and time checks](../research/damping/METHODS.md#reference-resolution) include the effect of the sampling convention.

A wave with $A/h=0.48$ has a target displacement of 0.15 mm at 32 cells and 0.10 mm at 48 cells. **This is a gravity-only numerical test.** At this scale the [water preset's surface tension](../research/damping/METHODS.md#why-disable-surface-tension) alone would raise the linear frequency by about 32%. The study isolates one source of numerical error. It gives no decay rate for a physical liquid or for the elevator render.

## The largest change occurs near half a cell

The [new scan](../research/damping/results/observations.tsv) gives six matched comparisons at each grid size and displacement. The first two numeric columns show the median change in harmonic amplitude after 40 periods, current minus prior, in points. For each rule we also counted how often the top wet pressure cell differed from its resting row. The two percentages are medians of those fractions over 12 runs. The last two columns count pairs closer to the reference with the current rule.

| $A/h$ | 32 cells | 48 cells | Top changed, prior % | Top changed, current % | Closer in amplitude | Closer in phase |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.40 | −11.50 | −7.40 | 0 | 0 | 0/12 | 0/12 |
| 0.48 | −15.87 | −10.36 | 0.0633 | 0.0049 | 1/12 | 3/12 |
| 0.50 | −16.08 | −10.05 | 0.7737 | 0.0330 | 5/12 | 1/12 |
| 0.52 | −15.02 | −9.24 | 2.7253 | 0.5431 | 8/12 | 1/12 |
| 0.60 | −3.88 | −3.80 | 11.5452 | 10.2724 | 12/12 | 5/12 |
| 0.72 | −2.22 | −2.81 | 20.8107 | 20.0938 | 5/12 | 6/12 |
| 0.80 | −2.18 | −3.23 | 25.1183 | 24.6448 | 4/12 | 12/12 |

![The amplitude difference is large around half a cell and narrows above it. At 0.48 cells the immediate effect of shifting the markers has the opposite sign to the full result.](damping.svg)

- **The gap depends on wave size.** The absolute gap was larger at 0.48 than 0.72 cells for all 12 combinations of seed, transfer and resolution, by a median 11.30 points. At the same physical amplitude, $A/L=0.015$, refining from 32 to 48 cells reduced the gap in all six comparisons. At 0.48 cells, more of the difference developed in the final 20 periods than in the first 20 in all 12 pairs.
- **The gap persists with a fixed top row.** At 0.40 cells the top never changed, yet both grids showed a gap. At 0.48 cells it changed at least once in 12 prior and 11 current runs. The largest adjacent drop in absolute gap occurred from 0.52 to 0.60 in all 12 scans. After dividing by interval width, the steepest drop was there in nine scans and from 0.50 to 0.52 in three. The [correction formula](../research/damping/METHODS.md#what-the-position-rule-changes) uses local marker volume. It never reads the wave amplitude. These results give no evidence of a switch at 0.50.
- **Accuracy depends on the starting error.** Under the current rule the harmonic fell in 83 of 84 pairs. Absolute amplitude error fell in 35, including all 12 pairs at 0.60 and none at 0.40. Phase error fell in 28. Both errors fell in 12 and both rose in 33. Peak speed fell in 76.

**The sign can reverse outside the scan.** The release archive also contains a [development test at 0.16 cells](ACCURACY.md#separating-height-and-position-corrections). At 32 cells, the current rule **raised** amplitude in all 12 jittered pairs, by a median 2.03 points. On the two regular layouts the histories matched exactly. Both rules still fell well short of the target. These older cases used other seeds. They help delimit the claim and are excluded from the new scan.

## Where does the loss enter?

At each step we copied the state just before movement. We applied the prior rule to one copy, the current rule to another and zero shift to a third. They shared **one velocity field and one pressure solve**. Only the assigned copy advanced to the next step.

Measure the first spatial mode using its displacement $H$ and horizontal velocity projection $V$, each normalized by the corresponding linear scale. For an ideal linear wave they trace a sine and a cosine. Use $J=H^2+V^2$ to follow that motion. It is an instantaneous diagnostic. The amplitude plotted above uses a whole period.

The **immediate** effect is the change in $J$ when switching rules on the same input. Sum this along each actual trajectory and average the two sums. The **history** term is what remains of the observed difference. It includes how earlier shifts affect later movement, transfer, pressure and subsequent shifts. The [exact definitions](../research/damping/METHODS.md#isolating-position-and-history) also give the one-sided versions.

Each entry is a median of 12 differences. The immediate and history terms add to the observed change **within each pair**. The projection row comes from [a separate split by operation](../research/damping/METHODS.md#an-independent-split-by-operation). The last three rows use the initial kinetic energy as their unit.

| Paired change | 0.48 cells | 0.72 cells |
| --- | ---: | ---: |
| Observed $J$ | −0.258 | −0.050 |
| Immediate | +0.017 | +0.009 |
| History | −0.276 | −0.061 |
| Projection in the separate operation budget | −0.261 | −0.035 |
| Kinetic energy including APIC gradients | −0.254 | −0.033 |
| Gravitational energy | −0.105 | −0.031 |
| Total energy | −0.360 | −0.084 |

The immediate change in $J$ had the opposite sign to the final difference in **83 of 84** scan pairs. We got the same count using either path alone. The history term dominated in 83 pairs. The exception was 48-cell APIC at 0.80 cells, seed 15485863. Both terms favoured a stronger wave. The harmonic gained 0.133 points. Changing the shift on a shared input never changed a marker’s stored translational velocity in these trials. The next transfer uses the new positions.

At 0.48 cells the median absolute difference between the projection term and the full change in $J$ was 0.0065. At 0.72 cells they differed in sign in four pairs. To find out how much the estimate of the surface matters, we changed the height used by the pressure solver directly.

**Total energy and this one mode can move in different directions.** That happened in two scan pairs. We included the kinetic contribution of the APIC velocity gradient and followed the height of every marker. The [full accounting](../research/damping/DETAILS.md#where-the-changes-accumulate) shows how large transfers between representations cancel. Adding back to the correct endpoint checks the arithmetic. It does not imply conservation.

### Checks on the interpretation

At 0.48 cells, allowing for [time staggering](../research/damping/METHODS.md#sensitivity-to-sampling-time) gave a maximum change of 0.00294 in the paired $J$ difference. The largest discrepancy with the squared window harmonic was 0.00578. At 32 cells, the median amplitude drop was **18.25, 15.87 and 12.28** points at 96, 192 and 384 intervals per period. The paired phase error improved in all six at the coarsest step and worsened in all six at the finest. At regular starting positions the median change across both resolutions was −13.37 points. [Timing and placement comparisons](../research/damping/DETAILS.md#timestep-and-initial-placement).

**Disabling the correction can leave holes.** Across the 16 matched controls, the current rule beat zero shift in 14 amplitude, 12 phase, 15 peak-speed and 16 interior volume-error comparisons. With zero shift eight runs lost pressure cells below the surface, for a total of 416 missing cell-steps. Neither position rule did so in its 156 runs.

For a concrete example take 48-cell APIC, seed 1299709 and $A/h=0.72$. The fine reference phase is −0.00854 cycles. Peak speed is in units of the prescribed maximum surface speed, $A\omega$.

| Position rule | Harmonic, % of target | Absolute phase error, cycles | Peak speed | Interior volume RMS | Missing cell-steps |
| --- | ---: | ---: | ---: | ---: | ---: |
| Prior | 101.43 | 0.039 | 1.38 | 0.00193 | 0 |
| Current | 97.93 | 0.023 | 1.30 | 0.00191 | 0 |
| Zero | 26.04 | 1.197 | 4.33 | 0.07056 | 174 |

The last raw phase under zero shift was +0.188 cycles. Following the window-to-window phase reveals an extra complete turn, giving +1.188 before subtracting the reference. This describes the projection of a weak, distorted signal. It is a poor estimate of the period of an undisturbed wave. The last column counts missing pressure cells below the top of a column, summed over steps. A recurring hole can contribute more than once.

**A small divergence on the grid can hide much larger divergence between grid faces.** Across 184,458,240 sampled interior cell-times in the 312 runs with the prior or current rule, every test had a full wet neighbourhood. Median RMS divergence was 0.000104 s⁻¹ on the grid, 0.02961 s⁻¹ between faces with trilinear interpolation and 0.000044 s⁻¹ for a [compatible spline](../research/damping/METHODS.md#geometry-and-divergence). The median ratio of trilinear to spline divergence was 663. The zero-shift controls had nine excluded cell-times with incomplete wet neighbourhoods. We measured derivatives on identical projected grids. No markers were advected with the spline. [Two worked examples](../research/damping/METHODS.md#what-a-small-divergence-leaves-open) show why we also need tests of flux and time integration.

## Can we recover the wave?

### Carrying the velocity to the new position

[Sato and colleagues](../research/damping/TRANSPORT.md) update velocity when a numerical correction shifts a particle. We borrowed that part of their narrow-band algorithm and tested it with Deluge's own shifts. In [64 runs](../research/damping/results/transport.tsv) the largest single velocity increment was 0.65% of $A\omega$. Contact handling skipped no updates.

With the current rule the median paired change in absolute harmonic error was **+0.05 points** at 0.48 cells and **+0.01** at 0.72. Across the 24 jittered cases, amplitude error fell in 10, phase error in 4 and peak speed in 17. With the update on both rules, the median absolute amplitude gap was still 13.62 points at 0.48. We found little support for adopting this isolated velocity update. [Breakdown by transfer and rule](../research/damping/DETAILS.md#velocity-update).

### Changing the surface that pressure sees

If the estimated surface leads the actual wave, pressure can start opposing the motion too early. On two new seeds we compared the pressure height with the marker moment. Our [linear work estimate](../research/damping/HEIGHT.md#measure-and-intervene) used the existing filter gain. Its paired change had the same sign as the change in $J$ in all eight cases at 0.48 cells and seven at 0.72 cells. The median absolute discrepancies were 0.025 and 0.013. This rough estimate leaves out transfer errors and nonlinear motion.

Next, at every step we replaced the first cosine coefficient of the pressure height with the corresponding quantity measured from the markers. We tried using it directly (unit gain) and scaling it by the expected response of Deluge’s filter at this wavelength (nominal gain). A [third test](../research/damping/COLUMN.md) sums marker volume through the entire depth and uses the smoother to adjust long waves without specifying the wavelength.

Each row uses eight comparisons per height, covering two seeds, two grids and both transfers. **Gap** means the median absolute difference between position rules, in points. **Δ error** and **Δ phase** measure changes in absolute harmonic error in points and absolute phase error in cycles against the unmodified current rule. Negative means closer.

| Pressure estimate | 0.48 gap | Δ error | Δ phase | 0.72 gap | Δ error | Δ phase |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary pressure height | 13.35 | — | — | 2.82 | — | — |
| Marker mode, unit gain | 0.77 | −3.55 | +0.0322 | 0.72 | +1.21 | +0.0159 |
| Marker mode, nominal gain | 0.76 | −3.43 | −0.0154 | 0.70 | +1.26 | −0.0238 |
| Whole column | 0.69 | −3.17 | −0.0107 | 0.62 | −0.56 | −0.0213 |

At 0.48 cells, nominal gain narrowed the gap in all eight cases and improved amplitude in seven. At 0.72 cells the amplitude improved in only two. Phase improved in all 16 cases. This intervention shows that the pressure estimate can alter the loss. It uses a known wavelength and an initial sampling bias, quantities we would have to estimate in a general flow.

The solver limits how far along a cell edge it will place the surface. These limits sometimes prevented the requested adjustment. Across the two one-mode tests the largest discrepancy in the targeted coefficient was 0.00057 cells. For whole columns the largest unintended change in mean depth was 0.00211 cells. [Coverage, clipping, peak speed and errors on both rules](../research/damping/DETAILS.md#pressure-height).

### Testing the whole-column estimate on reserved seeds

We kept the column calculation fixed and repeated the comparison on two reserved seeds. At 0.48 cells the absolute harmonic error fell in seven of eight comparisons, a median change of −3.27 points. At 0.72 cells it fell in five, a median change of −0.33 points. Across these 16 pairs, phase error fell in 15 and peak speed in nine. [Results by resolution](../research/damping/DETAILS.md#reserved-channels).

### Still water and square tanks

The [still-water control](../research/damping/results/balance.tsv) starts at zero velocity. With jitter, the whole-column estimate increased peak marker speed in **16 of 16 pairs**. The median peak rose from 1.68 to 2.23 mm/s. The RMS pressure-head error after the first projection rose in 15 pairs and final RMS speed rose in 11. On the four regular layouts peak speed rose slightly but stayed below 0.0012 mm/s.

In the [square tanks](../research/damping/results/square.tsv), the target is the **linear** solution. We compare two periods at four horizontal modes, three depths, two resolutions, two initial layouts and two transfers. Every run recorded the first three crossings. The error columns below use the median of each set. The change column uses the median of within-pair changes.

| Absolute error | Released | Whole column | Paired change | Improved |
| --- | ---: | ---: | ---: | ---: |
| Period, % of target | 0.312 | 0.163 | −0.210 | 73/96 |
| Phase, cycles | 0.00658 | 0.00315 | −0.00454 | 69/96 |
| Harmonic, points | 3.86 | 5.77 | +1.14 | 0/96 |

Amplitude fell and moved farther from the target in every square-tank case. This includes all 48 regular layouts. The median increase in absolute amplitude error was 2.75 points at 16 cells and 1.03 points at 32. Peak speed fell in 42, stayed equal in 23 and rose in 31. All upward cuts were resolved throughout both short controls and none clipped. These failures can occur without clipping or initial jitter.

Some of the drop is consistent with [a change in period at fixed starting velocity](ACCURACY.md#how-much-of-the-amplitude-change-follows-from-timing). We projected a lossless sine at each measured period onto the same second window. The measured harmonic fell by a median of 1.43 points across pairs. The model predicted a median fall of 0.73. The median **absolute difference between the changes** was 0.42 points, with 0.27 on regular layouts and 1.41 with jitter. In 14 pairs the model predicted a rise. This check cannot separate loss of energy from a changing wave shape, a biased starting velocity or errors in measuring the period.

![Predicted and measured sampling noise rise with depth. In all 96 square-tank comparisons, amplitude error increased, including 73 where period error decreased.](depth-noise.svg)

### Why a flat surface looks uneven

Consider two tanks with the same perfectly flat surface and the same horizontal grid. In the deeper tank we add layers of jittered markers **below** the surface. The volume deposited in a horizontal cell changes when a subcell offset changes the fraction of a marker assigned to that cell. Conservation of the total volume gives no guarantee that each column gets the right amount.

For independent placement errors the variance contributed by the layers adds. Our [calculation for the actual filter](../research/damping/NOISE.md) predicts that the RMS noise from the deposited contribution grows as the **square root of depth in cells** at fixed horizontal resolution. It has no fitted constants. Tripling the depth predicts a factor of 1.73. We measured 1.67 with each transfer in a 4 × 32 channel.

We checked 128 new seeds across six shapes and two transfers. The measured RMS of that contribution was within 3% of the prediction in all 12 configurations. The final modified height was noisier than the local estimate on **1,504 of 1,536** paired initial surfaces. This identifies an error in the input to the very first pressure solve. It does not tell us how much of the change after two or 40 periods follows from that error. The regular square tanks show that the dynamic response also warrants investigation.

## Pairing the initial offsets

The noise calculation suggested a test using [antithetic sampling](../research/damping/PAIRS.md). Within each full cell, keep the lower marker in each horizontal quadrant. Place the upper one with the opposite horizontal offset about the same subcell centre. Keep every vertical coordinate. This cancels the leading effect of jitter on long wavelengths. No pairs are enforced after initialization.

Under independent uniform jitter across pairs, [the variance calculation](../research/damping/PAIRS.md#does-pairing-help-only-because-of-the-chosen-filter) predicts a reduction for every nonconstant horizontal cosine mode. This holds for the deposited depth at initialization. The final pressure height and motion need separate tests.

On the same 1,536 cases, the new RMS prediction was within 3% in all 12 configurations. Pairing reduced the deposited contribution to RMS noise by **94.2% to 94.8%**. Even the released local height had **34.8% to 38.4%** less centred noise. The median absolute bias of the mean level rose from 0.00120 to 0.00132 cells. Including that bias still gave less mean-square error on every layout.

With the released pressure rule, median peak speed in a still tank fell from **1.68 to 0.99 mm/s**. Peak and final RMS speeds fell in 16 of 16 jittered pairs. Repeating the test with the whole-column rule gave a drop in median peak from 2.23 to 0.93 mm/s. Comparing the two pressure rules on these paired layouts, the whole-column rule still increased peak speed in six cases. [Still-water results](../research/damping/PAIRS.md#what-happened-in-still-water).

**Does a quieter start make a better wave?** We [repeated 12 moving cases](../research/damping/PAIRS.md#results-after-40-periods) at 32 cells, sampling the initial velocity at each new marker position. After 40 periods, harmonic error fell in seven and phase error in two. **None improved in both.** The median change in absolute amplitude error was −0.27 points, and in phase error it was +0.00149 cycles. The peak speed fell in seven. The four regular controls matched exactly.

## What to test next

**Keep the released solver settings.** The experiments isolate a useful signal in the pressure height. Matching a known mode needs information that a general flow does not supply. The column estimate increased unwanted motion in still water with ordinary jitter and worsened amplitude on all the square modes. Paired offsets help the quiet tank but leave a trade-off on moving waves.

1. **Start with equilibrium.** Check whether the pressure correction vanishes when a stationary, flat surface is sampled at different subcell offsets and marker densities. Vary depth, initial surface height and jitter independently. Keep the horizontal grid fixed. Then impose two simultaneous modes with no preferred wavelength. Record both errors against a separate reference. This would test whether a method is just recovering the one feature used to design it.
2. **Separate interpolation from time integration.** Check divergence and flux against the [exact values for the rotating tank](../research/damping/METHODS.md#an-exact-target-for-the-rotating-tank). Then advect markers in that prescribed velocity, first on a full interior stencil, then near a wall. Compare trilinear and compatible spline reconstructions at several timesteps and marker counts. Report cell coverage, drift in enclosed volume, phase and cost. The [interior identity and boundary constructions](../research/damping/METHODS.md#what-does-the-interface-contribute) motivate the experiment. They leave open how to supply the missing air-side velocities.
3. **Test volume correction separately.** Compare the released gradient with [implicit density projection](../research/damping/METHODS.md#should-a-position-change-carry-velocity) on identical initial data. Hold transfer, force settings and resolution fixed. Include the extra solve in the cost and report peak speed, pressure support, amplitude, phase and centre-of-mass drift. A pressure solve for the deposited density would be a new implementation.

Before changing defaults, freeze the candidate and use fresh layouts, capillary waves, moving solids and breaking fronts. The release and study share the same nonbreaking wave setup. Different seeds do not make this a test of every free surface.

## Evidence and scope

The [detailed comparisons](../research/damping/DETAILS.md) include both transfer methods, regular placements, timestep changes, clipping and counterexamples. [Source notes](../research/damping/METHODS.md#sources-and-scope) connect specific claims to papers and separate our derivations from the published work. [Reproduction instructions](../research/damping/README.md) cover the raw simulations and the shorter analysis from [individual tables](../research/damping/results/).

The three main seeds recur across displacements, grids and transfers. A sign count describes those cases. It gives no probability of benefit on another problem. At fixed $A/h$ the physical amplitude changes with the grid, and increasing resolution increases particle count. The nonlinear reference assumes smooth irrotational flow. The research drivers build in temporary directories. The library API, defaults and existing renders are unchanged.
