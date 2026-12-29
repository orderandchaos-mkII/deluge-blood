# Particle transfer and wave timing

This study records the **v1.2.0** implementation and results. For v1.2.1, see [wave accuracy and still water](ACCURACY.md), including changes to pressure heights, marker spacing, filter storage and model coverage.

Deluge 1.2.0 adds an optional FLIP velocity filter. It also changes the way midpoint advection and APIC sample sparse liquid near air. The two changes can be tested separately.

[Compare the runs offline](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Comparison.html) · [Download the measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Measurements.zip) · [API](../API.md#filtered-flip) · [Reproduction](#reproduction)

[Gravity](#gravity-waves) · [Surface tension](#waves-with-surface-tension) · [Filter](#the-velocity-filter) · [Sparse droplets](#sparse-droplets) · [Model checking](#model-checking) · [Pressure](#pressure-and-marker-spacing) · [Column](#collapsing-column) · [Splash](#splash-comparison) · [CPU cost](#cpu-cost)

## Which transfer should I use?

The water preset uses APIC. Keep it as a starting point for scenes dominated by surface tension. In the 48-cell capillary test, fully filtered FLIP overshot the target amplitude by 22.57%. A small PIC contribution can help, at the cost of damping.

Try filtered FLIP for a gravity wave that needs to keep moving over a long take. Check peak speeds as well as the visible shape. If the wave must meet an object at a particular instant, check its timing against a reference.

```blood
let options = deluge.Options.water()
options.transfer = .Flip { fraction: 1.0 }
options.flip_filter = 1.0
```

The filter defaults to zero. The settings above select the strongest fit and no PIC blend. To mix in 2% PIC, change `fraction` to `0.98`. To reproduce the **wave driver**, use the commands below. The water preset includes viscosity and the wave study uses none.

![Amplitude and sideways speed of a standing gravity wave across 100 reference periods](transfer.svg)

## Gravity waves

A wave can have the right height and be in the wrong place. With 32 cells along the channel and regular markers, fully filtered FLIP finished at **97.63%** of the target height. It had reached **106.54%** in period 51. By period 100 its first harmonic lagged by **0.465 cycles**, almost half a period. A shot timed to the analytical wave could show a trough when a crest was expected.

The regular layout also illustrates a difference between the largest error anywhere and the motion of the bulk liquid. The exact wave has no sideways velocity. With filtered FLIP the worst sideways speed of any marker was 10.05% of the reference surface speed. The highest instantaneous RMS across all markers was just 0.20%. With the usual 98% FLIP blend those figures were 60.16% and 2.07%.

| Placement | Transfer | Final amplitude | Phase in cycles | Peak sideways speed | Peak RMS sideways speed |
| --- | --- | ---: | ---: | ---: | ---: |
| Regular | APIC | 77.45% | −0.4217 | 0.1806 | 0.00573 |
| Regular | 98% FLIP | 31.83% | −0.2394 | 0.6016 | 0.02065 |
| Regular | Filtered FLIP | 97.63% | −0.4646 | 0.1005 | 0.00196 |
| Jittered | APIC | 89.70% | −0.3594 | 0.1518 | 0.00748 |
| Jittered | 98% FLIP | 43.16% | −0.2336 | 1.0654 | 0.03276 |
| Jittered | Filtered FLIP | 85.58% | −0.3204 | 0.1323 | 0.00651 |

These six rows all use 32 cells and 100 periods. Peak speeds are in units of $A\omega$. “Filtered FLIP” means both fraction and filter strength equal one. Switching from 98% FLIP changes **two** controls. The comparison below separates them.

### Separating the filter from the blend

Hold the FLIP fraction fixed and read down the filter strengths. These are **40-period** gravity tests at 32 cells. A fraction of 0.98 mixes in 2% PIC at every step.

| FLIP fraction | Filter strength | Regular amplitude | Jittered amplitude | Regular peak speed | Jittered peak speed |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0.98 | 0 | 71.62% | 73.11% | 1.508 | 1.841 |
| 0.98 | 1 | 89.10% | 71.28% | 1.109 | 1.212 |
| 1 | 0 | 9.54% | 5.35% | 6.949 | 9.578 |
| 1 | 0.5 | 92.38% | 94.16% | 1.632 | 1.344 |
| 1 | 1 | 106.08% | 93.67% | 1.288 | 1.289 |

With the 2% PIC blend, turning on the filter reduced peak speed in both layouts. The amplitude improved only on the regular grid. With no PIC blend or filter, the first marker faster than $2A\omega$ appeared in period 6 on the regular layout and in period 2 with jitter. The standing wave decayed even as the local speeds grew. Half filter strength kept both amplitudes within eight percentage points of the target at period 40.

### Sensitivity to placement, step and height

Repeating the jittered test with six seeds, APIC finished closer to the target amplitude than fully filtered FLIP in all six pairs. The filter gave lower peak sideways speeds in all six. Median amplitudes were 97.88% for APIC, 94.92% for filtered FLIP and 71.89% for 98% FLIP. The filtered amplitudes ranged from 93.67% to 97.45%. One 98% FLIP run, seed 88807, reached $2.022A\omega$.

With regular markers the step size mattered. Limiting the step to $P/96$, $P/192$ and $P/384$ gave filtered amplitudes of **90.55%, 106.08% and 115.71%**. The corresponding peak RMS sideways speeds were 0.00214, 0.00196 and 0.00057. Smaller steps reduced sideways motion while the last run overshot the target height.

At $P/192$, halving the initial amplitude from 2% to 1% of the tank length reduced the filtered result to 66.30% of its own target. Raising the starting amplitude to 3% gave 95.33%. At 32 cells, 1% spans just 0.32 cell. A single damping rate would describe these trials poorly.

### Resolution and the previous release

The table pairs final amplitude with phase in cycles at period 100. None of these runs crossed the half-cycle wrap between consecutive periods.

| Length and layout | APIC | 98% FLIP | Filtered FLIP |
| --- | ---: | ---: | ---: |
| 48, regular | 80.04%, −0.2123 | 69.94%, −0.2542 | 92.70%, −0.2395 |
| 48, jittered | 83.61%, −0.2091 | 73.44%, −0.2387 | 101.83%, −0.2438 |
| 64, regular | 72.31%, −0.1313 | 78.12%, −0.1492 | 99.22%, −0.1725 |
| 64, jittered | 75.03%, −0.1236 | 74.93%, −0.1538 | 100.70%, −0.1715 |

At 64 cells both filtered runs stayed within 1.5% of target amplitude in **every** period. Both lagged by about a sixth of a cycle at the end. At all three resolutions and both placements, filtered FLIP had the lowest peak and RMS sideways speeds among these three settings. No marker in any of the 18 histories exceeded $2A\omega$. The largest speed, $1.974A\omega$, occurred with jittered APIC at 64 cells.

The sampling changes also affect existing shots. At 32 cells with regular markers and 98% FLIP, the maximum speed fell from 2.052 to 1.508 compared with v1.1.2. Final amplitude fell too, from 36.98% to 31.83%. With jittered APIC at 64 cells the peak sideways speed **increased** from 0.189 to 0.370. The two releases use identical driver settings here. Neither an improvement in one metric nor an increase in resolution guaranteed a better result in the others.

## Waves with surface tension

For this test we keep the physical width fixed at one eighth of the tank length. All markers start on the regular lattice. **Of the three settings tested at every resolution, APIC came closest to the target amplitude each time.** With pure surface tension, fully filtered FLIP lost more than half the target amplitude at 16 cells and overshot it at 48. A small amount of PIC damping improved the 48-cell result but increased the error at 32 cells.

| Length | Periods | APIC | 98% FLIP | Filtered FLIP | 99% FLIP with filter |
| --- | ---: | ---: | ---: | ---: | ---: |
| 16 cells | 16 | 86.54% | 40.74% | 48.25% | — |
| 32 cells | 16 | 96.16% | 57.79% | 108.93% | 78.19% |
| 48 cells | 16 | 103.35% | 68.48% | 122.57% | 98.68% |
| 64 cells | 8 | 99.35% | 85.88% | 108.33% | — |

The table gives final amplitudes. At 32 cells this geometry coincides with the [four-cell regression channel](#checking-the-four-cell-channel). The two drivers agreed in all eight shared columns. At 48 cells the solver took 31,430 steps in 16 periods. With full filter strength, changing the FLIP fraction from 1 to 0.99 to 0.98 gave **122.57%, 98.68% and 77.64%**. Peak speeds fell from 1.751 to 1.274 to 1.197 in units of $A\omega$. Gravity changes the result too. With both forces at 32 cells, APIC finished at 95.13% and fully filtered FLIP at 101.46%.

We ran unfiltered 100% FLIP for just three periods as a stress test. At 48 cells the amplitude after three periods was 101.02%, yet 51 markers exceeded twice the reference speed on one step. The fastest reached 2.372 times the reference. With the filter enabled at the same fraction, the three-period peak was 1.321.

The [pressure predictor](#predicting-short-ripples) is a separate change. Switching it on reduced the 48-cell APIC peak sideways speed from 1.535 to 0.033. Amplitude went from 97.66% to 103.35%. At 64 cells with filtered FLIP the peak total speed rose from 1.627 to 1.717. The archive includes matched runs with prediction disabled for every surface-tension case here.

## What the wave measures

The [driver](../demos/waves/main.blood) starts a standing wave as it passes through equilibrium. The tank is $L=10$ mm long, $L/8$ wide and half full to depth $D=L/2$. This keeps all physical dimensions constant across resolutions. Cells have side $h=L/n$. Eight equal markers start in each filled cell, giving 16,384, 55,296 and 131,072 markers at 32, 48 and 64 cells along the channel. Each run keeps every marker. The regular layout places markers on a half-cell lattice. The other layout uses stratified sampling with jitter 0.72 and seed 93871 unless stated otherwise.

For wavenumber $k=\pi/L$, the linear [finite-depth dispersion relation](https://ocw.mit.edu/courses/8-03sc-physics-iii-vibrations-and-waves-fall-2016/ef731c1b91d77a6db003f6c27e300d25_MIT8_03SCF16_Textbook.pdf#page=304) gives

$$
\omega^2=(gk+\sigma k^3)\tanh(kD),\qquad P=2\pi/\omega .
$$

Here $\sigma$ is surface tension divided by density. Gravity runs use $g=9.81$ m/s² and zero surface tension. Capillary runs set $g=0$ and $\sigma=7.28\times10^{-5}$ m³/s². Combined runs use both. With $A=0.02L$, the reference surface displacement is $A\cos(ky)\sin(\omega t)$. This is a small-amplitude approximation. Finite amplitude as well as discretization can change the measured phase.

Each run uses midpoint advection, a subcell free surface, no viscosity or residual advection, and the multigrid preconditioner. The step is the smaller of $P/192$ and half of `step_bound(speed,0.75)`. The latter includes the capillary limit. We sample after every step, including the first step to reach or pass each window end. The [control runs](../tools/measure.sh) vary the blend, filter strength, seed, step size or starting amplitude.

### Height and timing

The mean of $\cos(ky)$ over a uniformly filled volume equals $A/(2D)$ at the positive extreme of the reference wave. We subtract the starting mean to remove the initial sampling offset, then divide by $A/L$. This [marker signal](../demos/waves/main.blood) measures the first spatial mode. It can include changes in marker density. No mesh or rendered image enters the measurement.

- **Amplitude** is half the difference between the largest and smallest sampled values in each reference period, as a percentage of the target. It can stay high while a wave falls behind.
- **Harmonic amplitude** and **phase** come from [integrating a piecewise-linear interpolant](../demos/waves/signal.blood) against sine and cosine at the reference frequency. We split a segment crossing a period boundary at that exact time. For signal $q$ and time $u=t/P$, let $S=2\int q(u)\sin(2\pi u)\,du$ and $C=2\int q(u)\cos(2\pi u)\,du$ over one period. The amplitude is $\sqrt{S^2+C^2}$. Phase is $\operatorname{atan2}(C,S)/(2\pi)$ cycles, wrapped to half a cycle either side of zero. Positive values indicate a lead. Phase becomes unreliable when the harmonic vanishes.
- The **small curves** in the [offline comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Comparison.html) reconstruct $S\sin(2\pi u)+C\cos(2\pi u)$ for the last period. The dashed reference is $\sin(2\pi u)$. These curves omit higher frequencies.

### Local motion and energy

Speeds are divided by the reference vertical surface speed $A\omega$. The analytical flow lies in the $y,z$ plane. We report both the largest absolute sideways velocity $|v_x|$ of any particle and the largest instantaneous root mean square of $v_x$ across the particles. The [fast-marker probe](../demos/waves/velocity.blood) tracks excursions above a speed of $2A\omega$. The single fastest particle, the largest simultaneous count and the deepest excursion can occur on different steps. Mean height shift uses the starting centre of mass and is measured in cells.

The [energy diagnostic](../demos/waves/sustained.blood) divides the sum of particle kinetic energy and gravitational energy relative to the initial mean height by the initial particle kinetic energy. It omits stored affine energy in APIC and surface energy. It can be negative when markers settle. With gravity disabled it measures only translational kinetic energy. A standing capillary wave can have almost zero kinetic energy at its turning point. Use amplitude, timing, sideways speed and height drift together when assessing a run.

## The velocity filter

[FLIP](https://www.sciencedirect.com/science/article/pii/0010465588900203) adds an interpolated grid increment to a particle’s old velocity. A particle can carry a large velocity that cancels against its neighbours during deposition. The pressure solve sees the net grid velocity and can leave that hidden motion untouched. Mixing in PIC damps the residual. It also damps resolved motion over many small steps.

The [new option](../fluid/flip.blood) estimates how much of the old velocity can be explained by a local affine field. The idea draws on [Jiang, Schroeder and Teran](https://arxiv.org/abs/1603.06188), [Ding, Shinar and Schroeder on MAC grids](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf) and the [moving least squares formulation of Hu et al.](https://yuanming.taichi.graphics/publication/2018-mlsmpm/). The placement of the fit in FLIP, the regularization and its implementation here are Deluge choices. The filter stores no per-particle affine state. Deluge’s [APIC implementation](../fluid/affine.blood) remains a separate transfer.

[Hammerquist and Nairn’s XPIC](https://www.cof.orst.edu/cof/wse/faculty/Nairn/papers/XPICPaper.pdf#page=1) addresses the same trade-off by changing the particle update through a hierarchy of projections. [Fu et al.’s PolyPIC](https://www.math.ucdavis.edu/~jteran/papers/FGGJT17.pdf#page=2) generalizes the local velocity representation stored on particles. Deluge fits the old particle velocities at grid corners each step. The new option sits alongside the ordinary MAC transfer.

Let $m_p$ be marker volume times relative density. For multiple phases the density ratio is clamped to $[0.05,20]$, as in [momentum deposition](../fluid/phase.blood). A constant factor in all masses cancels. At each grid corner $i$, let $N_{ip}$ be the trilinear weight, $d_{ip}=(x_p-x_i)/h$, $w_{ip}=m_p N_{ip}$ and $W_i=\sum_p w_{ip}$. Skip corners with $W_i=0$. Solve

$$
\min_{a_i,B_i}\quad
  \frac{1}{W_i}\sum_p w_{ip}\lVert v_p-a_i-B_i d_{ip}\rVert^2
  +10^{-4}\lVert B_i\rVert_F^2.
$$

Centre the first and second moments and solve the resulting three-by-three system in double precision. Adding $10^{-4}I$ to the covariance corresponds to a scale of 0.01 cell. It gives a unique solution for a sheet, a line or a single marker. Only the slopes are penalized. The fit therefore preserves the mass-weighted mean at each corner. A linear shear is slightly attenuated, and angular momentum can change.

Write $f_{ip}=a_i+B_i d_{ip}$. The blend $s$ is `flip_filter` and $b$ is the effective FLIP fraction after any floor drag. Let $G_p$ sample the staggered field at the original marker position, $u^0$ be the pre-force velocity and $u^+$ the projected velocity. Before velocity limits or collisions,

$$
L v_p=\sum_i N_{ip} f_{ip},\qquad
v_p^+=G_p u^+ + b\left[(1-s)v_p+sL v_p-G_p u^0\right].
$$

The [step](../fluid/solver.blood) deposits the original marker velocities, applies forces and projects the grid before filtering. The quantity in brackets is also the residual used by `residual_advection`. It enters both stages of [midpoint advection](../fluid/grid.blood). With the default `residual_advection = 0`, a change in filtered velocity influences the next deposition.

### What the fit preserves

The intercept equation gives $\sum_p w_{ip}(v_p-f_{ip})=0$. Summing over corners and using $\sum_i N_{ip}=1$ proves linear momentum conservation for **the fit alone**, in exact arithmetic. For the same fixed positions and positive masses, the normal equations give

$$
\sum_p w_{ip}\,v_p\cdot f_{ip}
=\sum_p w_{ip}\lVert f_{ip}\rVert^2+10^{-4}W_i\lVert B_i\rVert_F^2 .
$$

Cauchy–Schwarz bounds the fitted squared norm at each corner by the input squared norm. Convexity of the squared norm then bounds the interpolated result and its blend with the input for $0\le s\le1$. This limits the kinetic energy of the isolated filter. The full update also includes the grid increment, contact, external forces and possibly position corrections. The simulation can gain energy.

[Tests](../fluid/flip_tests.blood) check opposing velocities at one point, shear in a sheet, all three slopes, unequal volumes, clamped densities, applied acceleration and a weighted restart. Markers from different phases can share a fit. The kernel has no visibility test for a sheet thinner than a grid cell. Smoothing can remove real small-scale motion along with numerical noise.

### What happens to rotation?

Consider four equal markers at $(\pm a,\pm a,0)$ in cell units around one grid corner. Give them a rigid spin about the vertical axis and a uniform translation. At the nodes shared by both x positions, the x variance is $a^2$. Ridge regression scales the slope of $v_y$ by $a^2/(a^2+10^{-4})$. The outer nodes see a single x and reproduce that component exactly. Trilinear interpolation gives the shared and outer nodes weights $1-a$ and $a$. The same calculation applies to $v_x$ with x and y exchanged.

For filter strength $s$ the fraction of angular momentum left about the centre after **one isolated fit** is

$$
1-s(1-a)\frac{10^{-4}}{a^2+10^{-4}} .
$$

At full strength, a square one cell wide retains 99.98% of its spin. A square only $1/32$ of a cell wide retains **71.40%**. The [test](../fluid/flip_tests.blood) checks four spacings at strengths 0.25 and 1 and verifies the translation in each case. This example shows why the filter can erase real motion below grid scale. It excludes advection, pressure and the PIC blend.

### Memory and parallel work

A stable counting sort groups indices by the lower z plane without rearranging marker data. Each worker accumulates a plane of fits, computes corrections for its own sorted interval and reads all contributors on both sides of a split. The final pass writes velocities only after every reader has finished. A plane crossing a split can be computed more than once.

For $n$ markers and $w$ active filter workers, the main scratch arrays use $16n+176w\,n_x n_y$ bytes at their current lengths, with the padded grid dimensions. Allow extra space for plane offsets, vector storage and previously allocated capacity. PIC, APIC and zero FLIP fraction skip the filter. The serial allocation test covers a warmed solver at fixed size.

## Sparse droplets

A single marker starts at $(0.0625,0.5625,0.5625)$ in a unit box with $h=0.125$. Each velocity component is either +1 or −1. With no forces and $\Delta t=0.0625$, the marker should move half a cell per axis each step. Its first midpoint is a quarter of a cell away. On each staggered component, two transverse directions lose a quarter of the interpolation weight to empty air. In v1.1.2 the first displacement was $(3/4)^2=56.25\%$ of the expected distance. The velocity itself was still correct on that first step.

The [new sampler](../fluid/grid.blood) marks a component as missing only on an air–air face without enough deposited inertia to normalize momentum. A stationary wall, prescribed zero flux or supported zero velocity remains a real sample. Renormalize the trilinear weights over the available corners when their sum exceeds $10^{-6}$. Fill missing corners with that value. Otherwise use the first-stage velocity for the midpoint or zero for the missing APIC samples. Face normalization, the opposite face of a wet cell, wall slip and the exterior pressure impulse use the same momentum denominator. Its threshold is strictly greater than $10^{-6}$. This matters in a mixture, where a small volume can carry enough mass to support a velocity. The solver discards momentum below or at the threshold before using the array as velocities. The volume estimate for compression remains independent of density.

The [APIC gradient](../fluid/affine.blood) uses the same local extension to avoid a fictitious shear.

[Bridson and Müller-Fischer](https://www.cs.ubc.ca/~rbridson/fluidsimulation/fluids_notes.pdf#page=34) explain why advection needs values outside the liquid. [Boyd and Bridson](https://www.cs.ubc.ca/~rbridson/docs/boyd-tog2011-multiflip.pdf#page=8) describe a wider velocity extension for MultiFLIP. Deluge uses just the current eight corners. No global sweep is performed. One byte per padded cell stores the three component flags for a midpoint or APIC step.

The [regression test](../fluid/midpoint_tests.blood) repeats four steps for all eight directions with PIC, 98% FLIP and APIC. All 96 new position and velocity samples matched the analytical trajectory exactly on the test machine. The coordinates and step are deliberately representable in binary. Other tests cover partial support, both phase densities, moving faces, walls and open guards. The general solver still uses single-precision marker coordinates.

## Model checking

Deluge pins Blood’s [`verify` package](https://github.com/anomalyco/blood/blob/v0.0.22/pkg/verify/space.blood#L176-L207) at v0.0.22 as a test dependency. Exact exploration visits reachable states breadth first. Its [proof check](https://github.com/anomalyco/blood/blob/v0.0.22/pkg/verify/model.blood#L682-L694) can return a counterexample when an invariant fails. Deluge uses it to exercise operations with a small, explicit state space. It cannot certify arbitrary floating-point simulations.

The [filter model](../fluid/flip_model_tests.blood) gives each of four slots four choices, either empty or in one of three separated parcels. A switch chooses one or two work intervals. Each state has twelve possible slot changes and one switch. The test visits **512 states and 6,656 transitions**. On each transition it reconstructs the source and destination using one scratch workspace. It compares the real sort against a direct scan and checks fitted velocities against independent means for coincident markers.

Starting empty with one interval, let A and B place the first and second markers in the same parcel. Their x velocities are 1 and 2. “Split” switches to two work intervals.

| Deliberate fault in an isolated copy | Shortest failing sequence |
| --- | --- |
| Reverse the order within a plane | A → B |
| Omit contributors across the worker split | Split → A → B |
| Keep stale velocity corrections on reuse | A → B → Split |

The order matters. In the second case each worker keeps its own velocity when both should get 1.5. In the third case the first worker applies the 0.5 correction twice. A separate Blood test retrieves each counterexample with `try_explore` and replays every action, checking that only the last one breaks the invariant.

The [archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Measurements.zip) includes the patches, replay tests and logs. The model checks consecutive pairs of inputs in a reused workspace. It simulates partitions serially. Native tests compare actual workers on larger marker sets. See the [earlier models](STABILITY.md#model-checking) for boundary and marker metadata checks.

## Pressure and marker spacing

Re-running the [earlier capillary check](STABILITY.md#surface-tension) after the air-sampling change exposed a regression. At 32 cells the wave looked plausible for ten periods. In period 11 a particle exceeded $1.89A\omega$. In period 16 the peak reached $6.48A\omega$ and the amplitude grew to 139.97%. The archive calls this run **gain-one**. It keeps the new sampling with the v1.1.2 spacing coefficient and no velocity prediction. We then changed one thing at a time.

When `ghost_surface` is on, a [position correction](../fluid/volume.blood) acts on the marker volume error. Let $J$ be the sum over axes of the larger adjacent absolute liquid pressure increment on each axis, expressed in speed units. With surface tension, define $c_\sigma=\sqrt{\sigma/(r h)}$ where $r$ is relative density. We changed the last term in the rate limit from $J/c_\sigma$ to $2J/c_\sigma$.

$$
R = \min\left(\frac18,\sqrt{J\Delta t/h},\frac{2J}{c_\sigma}\right)
$$

Without tension the last term drops out. The gain of two is an empirical choice. It allows faster correction of small spacing defects where the capillary limit is active. The local defect is still clamped to $[-1/8,1/8]$ before multiplication by $R$. A difference of two neighbours therefore moves a marker by at most $h/32$ per axis before contact. It adds no direct velocity impulse. The new positions affect subsequent deposition, curvature and pressure.

The [unit tests](../fluid/volume_tests.blood) check the rate, a density change and the upper bound. The [wave checks](../demos/waves/main.blood) keep the original speed and height limits for the four-cell-wide APIC channel. Every crest and every negated trough must be strictly between 0.88 and 1.12, and the maximum speed must stay below $1.65A\omega$. The channel has a different physical width at each resolution. The fixed-width study above is a separate test.

### Predicting short ripples

With the larger spacing correction on its own, the 32-cell channel passed. At 48 cells the speed reached $1.65273A\omega$ in period 16. Wave height alone would have missed the problem.

For small slopes a moving surface changes curvature in proportion to the negative surface Laplacian of its normal speed. [Hysing, equation 10](https://www.mathematik.tu-dortmund.de/papers/Hysing2005a.pdf) uses a velocity term in a semi-implicit finite element formulation. Deluge uses an **explicit** correction to the pressure jump. It reads pre-projection velocities, works on the [surface graph](../fluid/curvature.blood) and applies an extra spatial difference to concentrate its effect at short wavelengths. The time step restriction still applies.

Let $S$ be the graph’s weighted neighbour average, including the centre, and let $D_i$ be the row sum of its unnormalized weights $w_{ij}$. Average the two MAC faces of each component to get a cell velocity $u_i$. For outward normals $n_i$, compute

$$
q_i = \frac{1}{D_i}\sum_j w_{ij}\,(u_i-u_j)\cdot\frac{n_i+n_j}{2},
\qquad
\delta(h\kappa)_i = \frac{2\Delta t}{h}\big[(I-S)q\big]_i .
$$

A translation cancels even when neighbouring normals differ. An isolated row receives zero. The second traversal pairs equal and opposite increments before normalization, so the degree-weighted sum of the change vanishes on each connected component. This is a statement about graph weights. They need not equal physical surface areas.

On a flat patch with constant normal, $q=(I-S)u_n$. For a mode of $S$ with eigenvalue $\lambda$, the response is proportional to $(1-\lambda)^2$. On an interior grid-aligned plane a sinusoid along a grid axis has $\lambda=\cos^2(kh/2)$, giving a $\sin^4(kh/2)$ response. Smooth, resolved waves see little of this correction. We chose a coefficient of two empirically. There is no proof that it dissipates energy for an arbitrary moving interface.

[Pressure assembly](../fluid/capillary.blood) adds this term to the filtered dimensionless curvature before scaling by $\sigma\Delta t/h^2$. Both the right-hand side and the pressure gradient use the same corrected jump. [Tests](../fluid/curvature_tests.blood) cover the sign, face centring, link order, unequal degrees and motion along the surface.

### Checking the four-cell channel

These are the two failed intermediate versions and all five runs with the final solver. “Off” disables velocity prediction. The 1.2.0 rows use gain two with prediction on. Peak speed is in units of $A\omega$. Heights span every crest and negated trough in the trial, with unit target. The last column gives the first period to miss either limit. The [Controls tab](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Comparison.html) includes all 18 trials, including v1.1.2.

| Length | Solver | Periods | Amplitude | Min height | Max height | Peak speed | Test |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| 24 cells | 1.2.0 | 8 | 96.70% | 0.9666 | 0.9965 | 1.2234 | Pass |
| 32 cells | Gain 1, off | 16 | 139.97% | 0.7977 | 1.4322 | 6.4807 | Miss at 11 |
| 32 cells | 1.2.0 | 16 | 96.16% | 0.9457 | 0.9955 | 1.4614 | Pass |
| 40 cells | 1.2.0 | 12 | 98.77% | 0.9866 | 1.0011 | 1.3708 | Pass |
| 48 cells | Gain 2, off | 16 | 100.13% | 0.9932 | 1.0144 | 1.6527 | Miss at 16 |
| 48 cells | 1.2.0 | 16 | 102.97% | 1.0047 | 1.0305 | 1.5779 | Pass |
| 56 cells | 1.2.0 | 12 | 97.82% | 0.9767 | 1.0048 | 1.5065 | Pass |

The earlier release also passed this channel. At 32 cells the absolute amplitude error fell from 5.12 to 3.84 percentage points. At 48 cells it rose from 2.74 to 2.97 points and changed sign. The guard catches large departures over the stated duration. It does not establish convergence or stability for longer runs.

## Collapsing column

The [Martin and Moyce experiment](https://doi.org/10.1098/rsta.1952.0006) gives a separate check on front speed and falling height. The initial base is 57.15 mm long and the water is twice that deep. We time two intervals from the leading marker reaching 1.44 base lengths, ending at 3.00 and 4.11. A positive error means a slower front. See [definitions, reference tables and interpolation](AUDIT.md#collapsing-column-experiment).

We use [FieldCraft’s comparison bands](https://tangency-labs.github.io/fieldcraft/oracle.html) of 16% and 14% on the intervals and 5% on both $H(2)$ and the fall in height from time 1 to 2. Deluge adds a 5% check on $H(1)$. These tolerances are useful comparisons across solvers. They do not measure experimental uncertainty.

In the eight-cell slice, the largest absolute timing errors were **9.05%** at the first station and **2.17%** at the second. The [previous release](STABILITY.md#collapsing-column) reached 9.95% and 5.48%. At 24 cells the new APIC result moved from 1.451338 to 1.439506 against a target of 1.320. Both the 12- and 48-cell trials were closer. All nine water runs in the slice kept the absolute height errors below 0.88%. The inviscid controls at 48 cells still fell too far. $H(2)$ was low by 6.60% with APIC and 6.55% with 98% FLIP.

### Holding the width constant

An eight-cell slice gets narrower in metres as the resolution increases. We also ran a [square reservoir](../demos/dam_break/span.blood) whose width stays at 57.15 mm. It contains 1,769,472 markers at 48 cells along the base. The water preset keeps its default seed of 42. Each transfer was tested at 12, 24 and 48 cells.

All nine square runs passed. The largest timing errors at the two stations were **+8.10%** and **+2.22%**, both at 24 cells with 98% FLIP. Absolute height errors stayed below 0.84%. Switching from slice to square changed the first interval’s error by at most 1.21 percentage points and the second by at most 0.63 points. The largest timing errors still occurred at the middle resolution. The geometry change alone does not explain the trend.

At 48 cells, APIC gave the closest times in the square. At the first station the two FLIP times differed by only 0.0008. For 98% FLIP alone, changing from the leading marker to the median of twelve strip fronts shifted the result by 0.0034. Here are the dimensionless measurements at that resolution.

| Transfer | Time to 3.00 | Time to 4.11 | H(1) | H(2) | Fall |
| --- | ---: | ---: | ---: | ---: | ---: |
| Reference | 1.3200 | 2.1400 | 0.8060 | 0.5000 | 0.3060 |
| APIC | 1.3994 | 2.1433 | 0.8019 | 0.4967 | 0.3052 |
| 98% FLIP | 1.4076 | 2.1625 | 0.8019 | 0.4967 | 0.3052 |
| Filtered FLIP | 1.4084 | 2.1666 | 0.8019 | 0.4969 | 0.3050 |

## Splash comparison

A drop hits a shallow pool at an angle. The [scene](../demos/showcase/main.blood) uses a 2.40 × 2.40 × 1.10 m tank, 10 mm cells and an initial drop velocity of (1.00, 0.08, −1.60) m/s. We widened the tank and adjusted the throw for this test. The previously released films keep their original takes.

The [offline comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Comparison.html) shows frames 1, 29, 57, 85 and 96 from each run. They share the initial 167,501 markers, seed 42, material, lens path and render settings. Each frame is 960 × 540 with twelve samples per pixel. The camera follows simulated time. At 24 frames per second, the 200 ms impact plays over four seconds.

| Transfer | Closest approach to a side or ceiling, in cells | Most marker centres outside the image |
| --- | ---: | ---: |
| APIC | 37.18 | 33 |
| 98% FLIP | 22.42 | 28 |
| Filtered FLIP | 39.51 | 3 |

Both checks cover the 96 frame times, including skipped exposures. Some spray leaves the image, at most 0.020% of marker centres at any frame. The pool rests on the floor, which is excluded from the clearance measurement. The images show how the choice of transfer changes the splash. We have no measured silhouette for this scene.

## CPU cost

These are serial gravity-wave runs on an Apple M2 Max with macOS 14.6.1 and Blood 0.0.22 at `--opt 3`. We used the regular lattice and the same measurement driver for both releases. Each cell gives the **median user CPU seconds** for the whole command, followed by the range across six runs. Initialization, diagnostics and CSV output are included. The simulator took 769 steps at 32 cells and 385 at 48 cells.

| Release and transfer | 32 cells, 4 periods | 48 cells, 2 periods |
| --- | ---: | ---: |
| 1.1.2, APIC | 2.250 (2.17–2.31) | 3.870 (3.83–3.92) |
| 1.1.2, 98% FLIP | 2.145 (2.11–2.18) | 3.680 (3.66–3.71) |
| 1.2.0, APIC | 2.505 (2.46–2.53) | 4.285 (4.24–4.33) |
| 1.2.0, 98% FLIP | 2.335 (2.29–2.35) | 3.970 (3.92–4.09) |
| 1.2.0, 100% FLIP | 2.320 (2.25–2.37) | 4.020 (3.98–4.05) |
| 1.2.0, filtered FLIP | 3.700 (3.63–3.74) | 6.285 (6.25–6.37) |

Relative to v1.1.2, APIC cost 11.3% and 10.7% more at 32 and 48 cells. The increases for 98% FLIP were 8.9% and 7.9%. Holding the FLIP fraction at one in v1.2.0, the filter added **59.5%** and **56.3%** to the medians. The same fit runs at every positive strength.

At each size we balanced the six commands so each ran once in each position and followed each other command once within a round. Repeated runs of a given command produced identical CSVs. The [archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Measurements.zip) includes `time.sh` and all 72 samples. The machine was shared. The results describe these short, single-threaded simulations. Parallel speed, rendering cost and timings on other hardware can differ.

## Verification

All 350 workspace tests passed on macOS arm64 in separate native release runs with guards, AddressSanitizer, UndefinedBehaviorSanitizer and ThreadSanitizer. We also built all nine v1.1.2 demo packages unchanged with the new libraries. The README solver example also ran all 96 steps with the filter settings shown above. The generated host header matched the previous release byte for byte. These checks cover source compatibility for those clients. A change to a particle trajectory can propagate throughout a shot. Rebuild simulation caches when upgrading.

The measurement archive supplies `platform.sh` for a smaller comparison on macOS and Linux arm64. It generates eight wave histories and two column results in nine CSV files, with 169 data rows. The platform manifests identify the exact output of each run. Agreement on a short sequence does not guarantee matching long trajectories across compilers or hardware.

## Reproduction

Use the [v1.2.0 checkout](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.2.0) with Blood 0.0.22. See the [demo guide](../demos/README.md) for toolchain setup and shorter checks. The transfer sweep creates 75 CSVs, covering 3,406 reference periods and six water-column trials. Use a fresh output directory. A full run can take hours.

```sh
tools/blood pkg fetch
tools/measure.sh .work/transfer-results transfer
```

For an individual case, `waves transfer` takes length in cells, number of periods, seed, APIC or FLIP fraction, filter strength, then optional step divisor, amplitude ratio and force selection. Zero seed selects the regular lattice. The CLI accepts 16, 32, 48 and 64 cells. A fraction of zero selects PIC. A positive filter requires a positive FLIP fraction.

```sh
mkdir -p .work/transfer
tools/blood check
tools/blood --frozen build waves.main --opt 3 -o .work/transfer/waves
.work/transfer/waves transfer 32 100 0 apic 0
.work/transfer/waves transfer 32 100 0 0.98 0
.work/transfer/waves transfer 32 100 0 1 1
.work/transfer/waves transfer 32 40 93871 1 0.5 192 0.02 gravity
.work/transfer/waves transfer 48 16 0 0.99 1 192 0.02 capillary
.work/transfer/waves cycles 48 16 capillary
tools/blood --frozen build dam.main --opt 3 -o .work/transfer/dam
.work/transfer/dam filtered 24
```

The two 48-cell commands differ in transfer and channel width. `cycles` uses APIC in the earlier four-cell channel. `transfer` uses six cells across at that resolution. For regression checks, `waves verify` includes 40 periods with filtered FLIP at 32 cells for **both** layouts. It checks every period for height, harmonic amplitude, phase, peak speed, peak and RMS sideways speed, and mean height shift. [The bounds](../demos/waves/transfer.blood) apply only to these two cases.

The [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Measurements.zip) includes the driver for the sparse trajectory, all raw runs and summary tables, model fault tests, the [source changes](https://github.com/orderandchaos-mkII/deluge-blood/compare/v1.1.2...v1.2.0), timing commands and Blood source for the plots. Its build script combines the old solver with the new wave driver for the comparison. The only driver edit on v1.1.2 replaces the assignment to the new field with an assertion that the requested filter strength is zero.
