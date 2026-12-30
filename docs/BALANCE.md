# Still water, rotation and mixed waves

**Deluge 1.2.3** · December 2026 · [Illustrated report](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.3/Deluge-Surface-Balance.pdf) · [Data and Blood code](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.3/Deluge-v1.2.3-Surface-Balance.zip) · [Methods and sources](../research/balance/METHODS.md) · [Reproduce](../research/balance/README.md)

At 8½ cells of water, a level pool started moving sideways. Two neighbouring pressure samples disagreed on which side of the surface they occupied by about one part in ten million. The pressure solver converged, yet a face accelerated sideways by **half a gravity step**. Changing the interface calculation reduced this to two millionths of a gravity step in the same pool.

The fix applies automatically with `ghost_surface` enabled, including `Options.water()`. It leaves the choice of markers, transfer method, tolerances and public API intact. **Small waves still lose amplitude.** A separate experiment improved their height but made them arrive at the wrong time.

[Pressure at the waterline](#pressure-at-the-waterline) · [Surface tension](#surface-tension) · [Still water](#still-water) · [Rotation](#rotation) · [Two waves at once](#two-waves-at-once) · [Checks and limits](#checks-and-limits)

## Pressure at the waterline

Take a 10 mm tank, 16 cells along its length and height, four across. Fill it from the bottom to 8½ cells with the regular public seeder. Use APIC, gravity, no viscosity or surface tension, and $\Delta t=0.075\sqrt{h/g}$. A pressure centre at the free surface sees half a cell of liquid through its trilinear basis function. In single precision the 64 values ranged from 0.49999976 to 0.50000024. Both solvers kept the same 56 upper pressure samples.

| After one step | v1.2.2 | v1.2.3 |
| --- | ---: | ---: |
| Highest sideways conductance in this layer | 1,000 | 2.000001 |
| Largest horizontal face speed / $g\Delta t$ | 0.500331 | 0.00000200 |
| Largest marker speed / $g\Delta t$ | 0.296666 | 0.00000461 |
| RMS pressure head error in the top samples, cells | 0.000903 | 0.00000131 |
| Reported RMS residual / $g\Delta t$ | 0.00000173 | 0.00000174 |

A small residual says the pressure satisfies the equations we assembled. It cannot tell us whether those equations describe a flat surface.

### Where the sideways motion came from

At one crossing the top liquid sample measured 0.5 and its sideways neighbour measured 0.49999988. Linear interpolation put the sideways interface right on the first sample. The vertical estimate also gave zero distance. The old floor of 0.001 cell made the sideways and upward paths equally conductive. Almost half the pressure impulse went each way.

The [height calculation](../fluid/height.blood) now looks for the normal profile $(1,\tfrac12,0)$ at the crossing and checks its four neighbours in the surface plane. A well-supported, nearly level surface can use a normal distance as small as $10^{-6}$ cell. The lower bound rises with departures from this profile. A neighbouring column that narrowly misses the connection test uses a sideways distance estimated from the same plane. Thin sheets and ambiguous normals keep the existing local treatment. The [method note](../research/balance/METHODS.md#the-short-distance-rule) gives the full conditions.

![The old velocity spike at zero offset, a shifted spike with a rejected threshold, and the local correction across 43 offsets](balance.svg)

The experiment varies the waterline by up to 1/256 cell on either side of a pressure centre. Each point is the maximum across three depths, two lengths, two marker counts, two transfer methods and two orders of summation. A first attempt moved the wet/dry threshold by $2^{-16}$ cell equivalents. The spike shifted with it. Several curves coincide away from the crossing.

| Maximum over the sweep | v1.2.2 | v1.2.3 |
| --- | ---: | ---: |
| Horizontal face speed / $g\Delta t$, 2,064 cases | 0.500331 | 0.00000285 |
| Marker speed / $g\Delta t$ | 0.400542 | 0.00000825 |
| Absolute pressure head error, cells | 0.00100021 | 0.00001151 |
| Horizontal face speed / $g\Delta t$, 432 additional scale checks | 0.500545 | 0.00000393 |
| Marker speed / $g\Delta t$ in the scale checks | 0.400705 | 0.00010535 |

The second set spans 8 to 256 cells in height and lengths of 10, 73 and 1,000 mm. These are **worst values**, potentially from different cases. In the first set the marker speed fell in 441 pairs, stayed equal in 1,110 and rose in 513. The largest increase was $3.98\times10^{-6}$ of a gravity step. The maximum head error within each case never increased.

## Surface tension

A short cut introduces a second problem. With a capillary jump $J$, the velocity update needs $(P-J)/\theta$, where $P$ is the scaled pressure and $\theta$ is the fractional distance. At $\theta=10^{-6}$, even the rounding error in a subtraction can matter. We therefore [solve directly for the difference](../fluid/capillary.blood) on shortened rows with a jump. The caller still sees the full scaled pressure. This change of variable leaves the matrix and the liquid density weights intact.

To test it, put a level patch next to a step. Surface tension there produces a real pressure jump and motion. We measured the sum of signed face velocities in each wet cell **after** projection, then took the RMS across cells. Its units are m/s. Dividing by cell size would give a divergence in s⁻¹.

| 144 stepped surfaces with tension | Median RMS, m/s | Largest RMS, m/s | Median ratio to solver residual |
| --- | ---: | ---: | ---: |
| v1.2.2 | 3.70 × 10⁻⁸ | 2.064 × 10⁻⁷ | 3.77 |
| Short cuts with absolute pressures | 9.21 × 10⁻⁶ | 4.438 × 10⁻⁵ | 1,517 |
| v1.2.3 with relative pressures | 2.46 × 10⁻⁸ | 2.066 × 10⁻⁷ | 2.61 |

The middle row disables only the change of pressure variable. Relative pressure removes the large numerical penalty of using a shorter cut. Compared with v1.2.2 the measured RMS fell in 120 cases and rose in 24. The worst RMS was slightly higher. The maximum error in any single cell fell from $1.22\times10^{-6}$ to $9.84\times10^{-7}$ m/s.

A [separate check](../research/balance/METHODS.md#uniform-boundary-pressure) applies the same pressure everywhere on a flat surface. The water should stay still. Among 144 positive offsets the largest face speed fell from 4.44 gravity steps with the change of variable disabled to $4.82\times10^{-5}$ with it enabled. This comparison isolates rounding on short cuts. It uses prescribed pressures, so it cannot assess the curvature estimate.

## Still water

The [original plan](../research/balance/PLAN.md) asked whether balancing the initial particle deposits would reduce currents without knowing a wavelength. We tried reflecting random offsets into neighbouring cells around each shared grid vertex. Opposite particles then contribute complementary weights to the pressure samples. The [construction](../research/balance/METHODS.md#mirrored-placement) works on our rectangular starting pools. Its balance need not survive advection.

We compared four placements across 24 depths, with 8 or 64 markers per full cell. Fractional strata at the top carry their actual volume. Of 2,400 first steps per solver, 448 continued for one nominal period. The table uses the **original solver** and equal jitter amplitudes of 0.72.

| Markers per cell | Matched pairs | Median peak with independent offsets | With mirrored offsets | Worst independent | Worst mirrored |
| --- | ---: | ---: | ---: | ---: | ---: |
| 8 | 96 | 2.007 mm/s | 0.000127 mm/s | 6.179 mm/s | 1.638 mm/s |
| 64 | 32 | 0.381 mm/s | 0.000150 mm/s | 1.475 mm/s | 0.0182 mm/s |

The half layers revealed the pressure defect. On the regular lattice the largest **first-step** marker speed across 96 cases fell from 2.752 to 0.0000494 mm/s with the patch. Only six of these rows changed. The 768 independently jittered rows and 768 rows with fixed upper vertical offsets matched the earlier solver exactly.

### A remaining error in partial layers

A quiet velocity field can still hide marker movement. At other fractional heights the pressure head retained a bias of up to **0.00415 cell**. The [volume correction](../fluid/volume.blood) can move the markers even when their deposits match an integrated plane. The largest drift of the regular pool's vertical centre of volume was **0.00838 cell** in one period. Total marker volume stayed constant.

In another trial a more general estimate of the missing surface volume eliminated measurable drift in 28 resting controls. With very small waves, amplitude error increased by as much as 7.11 percentage points. That method remains in the [experiment](../research/balance/variants/volume.diff).

## Rotation

In a square tank, modes (2,1) and (1,2) exchange roles under a quarter turn. We ran each pair on the same particles, then made a third run by rotating the initial positions and velocities with the wave. All three used the same solver. The 84 triples cover two grid sizes, three depths, both transfers and seven layouts. The 48 overlapping controls reproduced the [previous measurements](../research/damping/results/square.tsv).

| Largest absolute gap after two periods | Turn only the wave | Turn the wave and particles |
| --- | ---: | ---: |
| Amplitude, percentage points | 2.981 | 0.00113 |
| Phase, cycles | 0.01644 | 0.00000194 |

The original random layout accounts for most of the apparent directional difference in these tests. The rotated answers still differ slightly. This experiment covers 90° rotations about the vertical axis in square tanks.

## Two waves at once

Start from flat water and add the velocities of modes 1 and 2, or 2 and 3. Reverse the higher component in half the cases. Deluge receives only the particles and settings. A separate nonlinear potential-flow calculation predicts the two surface signals. Each component uses its own final linear period, ending after eight periods of the fundamental.

![Eight paired groups show lower median amplitude error and higher median timing error when the starting particles are mirrored](mixed-waves.svg)

In 48 matched simulations at 16 and 32 cells, the two components give 96 comparisons. Reflected placement decreased amplitude error in **81**, increased phase error in **86** and increased the cumulative RMS signal error in **81**. All eight group medians favoured amplitude and penalised phase. Changing the timestep from 192 to 384 intervals per fundamental produced the same tradeoff in the smaller repeat, with 27 of 32 amplitude errors falling and 30 of 32 phase errors rising.

Phase becomes hard to interpret as a wave dies out. In a follow-up check, we kept the 66 comparisons where both particle runs and the reference retained at least half the nominal amplitude. Mirroring increased phase error in all 66. **The library keeps its existing placement options.**

## Checks and limits

* **Mixed waves.** On this build the entire 112-run matrix, 48 finer-step repeats and 32 trials with reserved seeds produced byte-identical output before and after the pressure patch. This covers 3,072 component readings per solver. The [reserved criteria](../research/balance/CHECKS.md) flagged no change. At 24 cells the centred grid rounded the requested channel width from three to four cells. The 48-cell grid is six across.
* **A wave starting on the crossing.** Against linear theory at $A/L=10^{-5}$ the median absolute amplitude error fell from 49.76 to 5.17 percentage points and the phase error from 0.1896 to 0.00287 cycles. Phase improved in all 24 cases. At 0.002 and 0.01 the results went both ways. The largest increase in amplitude error was 0.87 percentage points. These tests last one period.
* **Finite model.** Blood's [model check](../fluid/centre_model_tests.blood) exhausts 240 states and 720 transitions. It runs actual pressure assembly for six signed normals, four transverse directions and ten support profiles. [Numerical regressions](../fluid/centre_tests.blood) separately cover stale pressure guesses, density weights, jump cancellation, serial and pooled projection and switching off tension. This finite check makes no claim about arbitrary particle fields.
* **Cost.** Under steadier load the median CPU time for each of the six moving-wave commands changed by less than 0.7%. The [timing record](../research/balance/RECORD.md#timing-and-instruction-counts) includes the noisier first run and instruction counts. The pressure workspace uses 16 extra bytes for each liquid cell with both a surface row and resolved height on the measured arm64 build.
* **Compiler.** The [checkpoint comparison](../research/balance/RECORD.md#same-starting-state) separates small changes in the launch velocity from the subsequent evolution on two Blood versions. Use 0.0.22 to reproduce the solver comparison.

Read the [run record](../research/balance/RECORD.md) for rejected candidates, overlaps and the limits of the comparison. The [previous damping experiment](DAMPING.md) looks at a different placement rule over 40 periods.
