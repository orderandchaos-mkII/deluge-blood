# Wave stability and surface pressure

**Deluge v1.1.2** · [Interactive comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Comparison.html) · [Paired measurements and source](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Measurements.zip) · [Previous study](FREE_SURFACE.md)

How long can a wave keep moving before the solver changes its shape? In v1.1.1 a standing wave could look accurate for a dozen periods and almost disappear by period 100. At the same time a few markers were moving nearly ten times as fast as the reference wave. The new solver retains more amplitude and reduces those speed spikes in all twelve long runs below. Some currents and damping remain.

A second experiment holds the size of a cylindrical cavity fixed while refining the grid. At 256 cells per radius the worst pressure error in any one cell fell from **8.89% to 0.42%**. A pair of nearby cylinders is harder. The worst error at a three-cell gap is still **10.62%**.

[Waves](#standing-waves) · [Cavities](#fixed-size-cavities) · [Gaps](#neighbouring-cylinders) · [Splash](#visual-comparison) · [Column](#collapsing-column) · [Method](#marker-volume) · [Model checking](#model-checking) · [CPU cost](#cpu-cost) · [Reproduction](#reproduction)

## Standing waves

![The fundamental fades almost completely on v1.1.1. With v1.1.2 it retains 82.53% of the reference amplitude in the final window. The peak speed drops from 9.93 to 1.41 times the reference.](stability.svg)

The [Blood driver](../demos/waves/main.blood) starts with the [same velocity field](FREE_SURFACE.md#standing-waves) in a 1 cm channel of length $L$. Depth $D=L/2$, amplitude $A=0.02L$, gravity $g=9.81$ m/s², zero viscosity and zero surface tension. The channel holds **half a wavelength**. Use the linear finite-depth relation $k=\pi/L$, $\omega^2=gk\tanh(kD)$ and $P=2\pi/\omega$. The [reference derivation](https://ocw.mit.edu/courses/8-03sc-physics-iii-vibrations-and-waves-fall-2016/ef731c1b91d77a6db003f6c27e300d25_MIT8_03SCF16_Textbook.pdf#page=304) describes infinitesimal waves. Finite amplitude and discretization can change the period.

Each run uses midpoint advection, the subcell free surface and a step no larger than $P/192$ or half the solver bound at CFL 0.75, whichever is smaller. The channel spans four cells across, so its physical width changes with resolution. Each filled cell starts with eight equal-volume markers. The jittered layout uses stratified placement with jitter 0.72 and seed 93871. FLIP uses 98% FLIP and 2% PIC.

We track the fundamental directly from the markers. Subtract the initial mean of $\cos(ky)$ from its current mean and multiply the difference by $2D/A$. The final amplitude below is half the range of this signal during the last theoretical period, expressed as a percentage of $A$. Each window includes the first step reaching its end. Speed is the largest marker speed **anywhere in the entire run**, divided by $A\omega$. Neither measure requires a zero crossing, a mesh or a render.

| Cells along $L$ | Periods | Transfer | Placement | Final amplitude, v1.1.1 → v1.1.2 | Peak speed, v1.1.1 → v1.1.2 |
| ---: | ---: | --- | --- | ---: | ---: |
| 32 | 100 | APIC | Regular | 0.11% → 82.53% | 9.93 → 1.41 |
| 32 | 100 | APIC | Jittered | 0.80% → 90.91% | 4.25 → 1.26 |
| 32 | 100 | FLIP | Regular | 14.79% → 36.98% | 2.09 → 2.05 |
| 32 | 100 | FLIP | Jittered | 17.59% → 37.10% | 4.27 → 1.65 |
| 48 | 40 | APIC | Regular | 9.66% → 86.84% | 5.87 → 1.28 |
| 48 | 40 | APIC | Jittered | 1.18% → 90.15% | 5.41 → 1.18 |
| 48 | 40 | FLIP | Regular | 43.70% → 83.57% | 4.47 → 1.44 |
| 48 | 40 | FLIP | Jittered | 4.68% → 88.86% | 4.84 → 1.50 |
| 64 | 40 | APIC | Regular | 48.60% → 88.26% | 5.02 → 1.39 |
| 64 | 40 | APIC | Jittered | 43.77% → 89.97% | 5.77 → 2.07 |
| 64 | 40 | FLIP | Regular | 76.22% → 89.80% | 5.68 → 1.35 |
| 64 | 40 | FLIP | Jittered | 72.54% → 91.85% | 5.78 → 1.32 |

In the first row, as many as 183 markers exceeded twice the reference speed simultaneously on v1.1.1. Some reached 15.97 cells below the still surface in 16 cells of water. On v1.1.2, two runs in the table exceeded that threshold. The 32-cell regular FLIP case had at most two fast markers at once and the 64-cell jittered APIC case had one. Both excursions stayed within one cell below the still surface or above it. The ideal solution has no transverse motion. In both updated 100-period FLIP runs that component alone still exceeded $A\omega$.

The [energy diagnostic](../demos/waves/sustained.blood) uses the initial centre of mass as the potential reference. For equal marker masses it reports the minimum and maximum of

$$
\frac{\sum_p |v_p|^2+2g\sum_p(z_p-z_{p,0})}{\sum_p |v_{p,0}|^2}
$$

per window. A small shift of the centre of mass can make this negative. It omits the affine part of APIC kinetic energy. In the first row its range narrowed from −77.58…1.01 to 0.31…1.02. Use it to detect drift. It cannot establish energy conservation or phase accuracy.

### Sensitivity

The [controls](../demos/waves/sustained.blood) use 32 cells and 40 periods. Five more stratified seeds gave final amplitudes of 96.3–98.8% for APIC and 67.8–75.6% for FLIP in v1.1.2. One FLIP case, seed 27331, reached 2.52 times the reference speed. The tests below change a single setting on the regular APIC wave.

| Change | Final amplitude, v1.1.1 → v1.1.2 | Peak speed, v1.1.1 → v1.1.2 |
| --- | ---: | ---: |
| Width 2 cells | 4.1% → 96.9% | 4.62 → 1.45 |
| Width 8 cells | 1.7% → 96.0% | 7.08 → 1.35 |
| $A/L=1\%$ | 68.2% → 103.1% | 1.62 → 1.84 |
| $A/L=3\%$ | 3.7% → 82.9% | 4.09 → 1.23 |
| Step ceiling $P/96$ | 1.4% → 87.3% | 7.04 → 1.56 |
| Step ceiling $P/384$ | 44.5% → 97.6% | 2.64 → 1.25 |

The small-amplitude case overshoots and its peak speed increases. The long tests isolate gravity. For the shorter capillary and combined runs compare `cycles-*.csv` and `sampling.csv`. On the jittered 24-cell combined FLIP run the eight-period amplitude fell from 80.87% to 79.84% and peak speed increased from 1.31 to 1.37.

## Fixed-size cavities

The [drop driver](../demos/drops/main.blood) cuts an empty cylinder of radius $R=0.25$ m through a square volume of liquid with side $2.5R$ and depth $R/8$. Set $\sigma=\gamma/\rho=0.002$ m³/s² and gravity to zero. Compare the first pressure solve with the [Young–Laplace jump](FREE_SURFACE.md#drops-and-cavities) per unit density, $-\sigma/R$. The minus sign is for an empty cavity. The four placements combine a centred or translated axis, displaced by $(R/37,R/23)$, with regular or stratified markers (seed 64391, jitter 0.72).

Divide every pressure by its signed target. For each placement compute the absolute error of the mean ratio, the root mean square of the cell errors and the largest absolute cell error. Each entry is the **maximum over four placements**. Different columns can select different placements.

| Cells per radius | Mean error, v1.1.1 → v1.1.2 | RMS error, v1.1.1 → v1.1.2 | Worst cell, v1.1.1 → v1.1.2 |
| ---: | ---: | ---: | ---: |
| 16 | 1.903% → 1.902% | 2.610% → 2.610% | 4.189% → 4.189% |
| 24 | 0.770% → 0.255% | 0.938% → 0.440% | 2.198% → 1.547% |
| 32 | 0.241% → 0.115% | 0.644% → 0.432% | 2.014% → 0.864% |
| 48 | 0.537% → 0.040% | 1.185% → 0.280% | 2.521% → 1.139% |
| 64 | 1.544% → 0.122% | 1.638% → 0.249% | 3.532% → 1.084% |
| 96 | 0.578% → 0.040% | 0.902% → 0.112% | 2.947% → 0.366% |
| 128 | 1.133% → 0.029% | 2.009% → 0.097% | 4.456% → 0.303% |
| 160 | 0.580% → 0.013% | 1.705% → 0.100% | 5.392% → 0.307% |
| 192 | 1.277% → 0.025% | 2.370% → 0.113% | 8.419% → 0.566% |
| 256 | 1.109% → 0.043% | 2.281% → 0.077% | 8.890% → 0.415% |

The worst local error still rises from 32 to 48 and from 128 through 192 cells per radius. This sweep establishes no convergence order. In the [earlier four-layer test](FREE_SURFACE.md#finer-grids-and-different-marker-placements) at 192–384 cells per radius, the worst cell over 20 placements fell from 14.10% to 1.08%. That test changes the physical width with resolution.

Static pressure and motion give different answers. For the [stretched drop](FREE_SURFACE.md#drops-and-cavities) at 24 cells per radius the period error relative to the linear quadrupole prediction rose from +3.17% to +3.68%. At 12 cells per radius the largest centre-pressure error of the resting drop over one reference period rose from 0.29% to 0.67%.

## Neighbouring cylinders

The [paired test](../demos/drops/gap.blood) places two separate cylinders of liquid with radii $R$ and $R/2$ in air. Their pressure targets per unit density are $\sigma/R$ and $2\sigma/R$. There are 32, 64 or 96 cells per larger radius and four cells through the cylinder depth. Each trial leaves at least 23 cells of lateral clearance. We compare regular placement with jitter 0.76 and seed 70213. At each gap below we rotate the line of centres from 0° to 90° in 15° steps. The gap is the geometric distance in cell widths before sampling.

| Gap | Cylinders measured | Mean error, v1.1.1 → v1.1.2 | RMS error, v1.1.1 → v1.1.2 | Worst cell, v1.1.1 → v1.1.2 |
| ---: | ---: | ---: | ---: | ---: |
| 2 | 84 | 8.213% → 1.173% | 13.115% → 1.696% | 75.114% → 8.947% |
| 3 | 84 | 1.903% → 1.173% | 2.803% → 1.696% | 16.053% → 10.617% |
| 4 | 84 | 1.636% → 1.479% | 2.218% → 2.106% | 5.661% → 5.546% |
| 8 | 84 | 1.172% → 1.172% | 1.696% → 1.696% | 5.430% → 5.428% |

The eight additional axis-aligned gaps from 6 to 48 cells bring the total to 216 pairs. Across all 432 cylinder measurements the worst local error decreased in 373, increased in 36 and was unchanged within $10^{-7}$ in 23, using fractional error. The worst remaining case is the smaller cylinder with 16 cells per radius at 15° and a three-cell gap. Each run takes one step from rest. These data cannot predict when droplets in motion will merge.

## Visual comparison

The Splash tab in the [offline comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Comparison.html) shows the same [drop impact](../demos/showcase/main.blood) at 2.5, 72.5, 142.5, 212.5 and 240 ms of simulated time. Select a version to inspect it at full width. Both solvers use the same camera path, 10 mm grid, APIC transfer, stratified markers with seed 42 and six samples per pixel. At frame 57, compare the small ripples on the front wall of the crown. By frame 96 individual droplets follow different trajectories.

Both runs ended with 167,531 markers. A separate still render at frame 57 matched the corresponding sequence frame byte for byte in each version. This checks repeatability and illustrates what can change when rebuilding a cache. Physical accuracy needs a separate reference.

## Collapsing column

All six water cases in the [eight-cell slice](../README.md#3-validation-against-a-collapsing-column) and all six in the [square reservoir](AUDIT.md#square-reservoir) passed the same bands used for v1.1.1. The largest error in travel time from station 1.44 to 3.00 fell from +11.37% to +9.95% in the slice and from +11.48% to +11.42% in the square. Both maxima occurred at 24 cells with APIC. The front remains late. At 48 cells with APIC the square's time to 4.11 moved slightly further from experiment, from +3.36% to +3.38%.

The six inviscid controls matched v1.1.1 to the reported precision. Their separate regression bounds allow the 48-cell final height to remain about 6.6% low. The [test](../demos/dam_break/verify.blood) compares pooled and serial runs of the slice at each sample and on the final checkpoint. These are single-seed results. The [earlier seed study](FREE_SURFACE.md#collapsing-column) belongs to v1.1.1.

## Marker volume

A velocity field can be divergence-free on the staggered grid while its interpolant changes local volume between grid points. [Roy-Chowdhury, Shinar and Schroeder](https://www.cs.ucr.edu/~craigs/papers/2022-interp-variants/paper.pdf#page=1) explain this distinction. [Kugelstadt et al.](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf#page=1) solve an additional pressure equation to correct accumulated density error. Deluge uses a local, explicit position correction. The thresholds below are empirical.

With `ghost_surface` enabled, [deposit](../fluid/capillary.blood) marker volumes on cell centres using the same wall-folded trilinear weights $w_{ip}$ as the surface height estimate. Let $c_i$ be the deposited volume divided by cell volume. Two changes use this field.

1. **Preserve a submerged pressure row.** Marker centres can straddle a cell even when it is nearly full. Treating that cell as air releases the local pressure head. Allow a pressure row without a marker centre only at an interior, nonsolid cell with $c_i\geq 0.75$ and $c_j\geq 0.5$ at every nonsolid face neighbour. Decide all changes before writing the mask. At variable density use the ratio of summed face inertia to summed face volume. An outlet guard stays air. A real air pocket below the sampling scale may be indistinguishable from a hole in the marker distribution.
2. **Limit local crowding.** In a pressure cell start with $e_i=c_i-1$. Ignore deficits next to an unmarked open neighbour with $c_j<0.25$, since the interface may cut the cell. Set the defect to zero outside the pressure domain. For each axis take the larger absolute pressure impulse on either face shared with liquid, in velocity units. Sum those three values to get $J_i$. Compute the [bounded correction](../fluid/volume.blood) in grid coordinates $q_p=x_p/h$.

$$
d_i=\operatorname{clamp}(e_i,-1/8,1/8)\min\left(1/8,\sqrt{J_i\Delta t/h}\right),
\qquad
\delta x_p=-h\sum_i d_i\nabla_{q_p}w_{ip}.
$$

A constant pressure offset cancels. Uniform free fall with zero pressure gradient gets no shift. Each derivative blends differences of two values bounded by $1/64$, so each displacement component is at most $h/32$. Add it to the [advection displacement](../fluid/grid.blood) before the usual 0.97-cell travel limit and contact handling. The shift does not directly alter transfer velocities, marker weights or the FLIP residual. Future transfers will see the new positions. This is a numerical correction and can change energy and angular momentum.

The [tests](../fluid/volume_tests.blood) compare the displacement with differences of the deposition function in eight octants and 128 local wall configurations. A hydrostatic case removes marker centres from two adjacent submerged cells while preserving their volume support. It checks the pressure head and density in both cells.

## Curvature

[Han, Evrard and Desjardins](https://arxiv.org/pdf/2304.08643) compare curvature estimates from volume fractions and distinguish exact static inputs from advected ones. Deluge differentiates a deposited marker field. The numerical choices below were tested here and use neither exact geometric fractions nor a paraboloid fit.

**Scale.** Start with the [local curvature](FREE_SURFACE.md#curvature) and form connected patches with the existing surface graph. The [wider estimates](../fluid/curvature_scale.blood) use two box passes along each axis at radius three, then two more at radius seven. Both stages use reflected samples at the ends of nonsolid runs and double-precision running sums. Each stage adds $2r(r+1)/3$ to the per-axis variance in cell units, starting from $3+1/6$. The slope and interface offset estimates use this cumulative variance.

Large, gently curved patches can accept the wider estimate. A change in normal, weak gradient or displaced interface reduces confidence. Use the lowest confidence on the patch, with the previous scale as an upper bound. Applying different weights at adjacent vertices could itself introduce a jump. The [surface filter](../fluid/curvature.blood) then acts on the revised samples.

**Separation.** A wide stencil can see liquid on the other side of a gap. [Coyajee and Boersma](https://www.sciencedirect.com/science/article/pii/S0021999109001363) track separate interfaces with multiple marker functions. Here we [label connected liquid](../fluid/curvature_band.blood) during each pressure solve, starting at opposing surfaces across one to five cells of air along a grid axis. Connectivity uses open liquid faces. A label has no lifetime beyond that solve.

For distinct bodies, evaluate the local curvature in a band covering the derivative and smoothing stencils. Assign volume outside the pressure mask to the strongest adjacent wet sample using separable weights $[1,2,1]$. Exclude paths blocked by solid corners and split exact ties. The correction fades in between 512 and 1,536 pressure cells per body. It has half weight for a five-cell gap and full gap weight for one to four cells. Wider estimates still use the shared field and must agree with the local one. The [band tests](../fluid/curvature_band_tests.blood) compare the local result with a full independent field across a split, join and second split.

A single connected liquid can approach itself across an air gap. This separation rule cannot distinguish those branches. Small splashes also rely on the ordinary filter. Extra work depends on how many distinct bodies approach one another. The volume correction stores one float per grid cell. The first qualifying separation allocates an additional float and byte per cell, plus variable-length lists reused on later steps.

## Model checking

Blood 0.0.22 ships the [`verify` package](https://github.com/anomalyco/blood/blob/v0.0.22/pkg/verify/space.blood#L176-L207). In exact mode it visits reachable model states breadth first. A [safety violation](https://github.com/anomalyco/blood/blob/v0.0.22/pkg/verify/model.blood#L682-L694) carries a witness. The `explore` call in our tests requires a proof. A limit or an unknown result fails the test.

The [two models](../fluid/verify_tests.blood) recreate a representative solver state for each transition and execute the real operations. Both check exhaustion and exact counts.

| Model | Reachable states | Transitions | Invariant |
| --- | ---: | ---: | --- |
| Four slots on the minimum-X boundary, two speeds, clear | 634 | 5,706 | Preserve insertion order, last speed, face indices and reverse lookup, including empty states before and after allocation. |
| Two pivots at distinct quarter turns, including a swap | 12 | 84 | The entire interior mask matches the two footprints and two fixed pegs, including one inside a possible footprint. |

As a sensitivity check, apply one deliberate fault at a time in a temporary copy. The v1.1.1 model tests passed all four faulty variants. The expanded tests failed as expected. Skipping a reverse-table clear and writing the wrong replacement speed each took two actions. Losing a peg and retaining a vacated mask each took one. The [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Measurements.zip) includes the four patches, logs and a reproduction script under `models/`.

These results cover the chosen abstractions and transitions. They exclude arbitrary hidden histories, other geometries, continuous rotation and the fluid equations. The experiments above supply separate evidence about numerical behaviour.

## CPU cost

Each version ran the same seven commands four times on a shared Apple M2 Max. We alternated the order in pairs, compared the repeated CSVs byte for byte within each version and recorded user CPU, system CPU and elapsed time with `/usr/bin/time -p`. These are **median user CPU seconds** for each whole command. They include the diagnostics. The machine was also running other simulations. The raw timings and `time.sh` are in the [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Measurements.zip).

| Command | v1.1.1 | v1.1.2 | Change |
| --- | ---: | ---: | ---: |
| `waves 24` | 7.240 | 7.990 | +10.4% |
| `waves sustained 32 2` | 5.015 | 5.520 | +10.1% |
| `drops rest 8` | 5.630 | 6.080 | +8.0% |
| `drops shapes 16` | 1.075 | 1.155 | +7.4% |
| `drops fine 192` | 2.335 | 2.545 | +9.0% |
| `drops width 96` | 3.135 | 3.395 | +8.3% |
| `drops pair 32` | 3.035 | 3.480 | +14.7% |

The largest increase was in the paired-cylinder sweep. Elapsed times were more variable. These measurements cover the selected simulation cases and exclude rendering.

## Reproduction

Use the full v1.1.2 repository, the v1.1.1 tag and Blood 0.0.22. The reference runs used build `609f4152` on an Apple M2 Max with macOS arm64 and `--opt 3`. Run both versions with the same drivers. Each scope needs a fresh directory. The two scopes together write 44 CSV files with 2,398 data rows per version. The longest tests can take hours.

```sh
tools/blood pkg fetch
tools/measure.sh .work/new-stability stability
tools/measure.sh .work/new-surface surface
baseline=$(mktemp -d .work/baseline.XXXXXXXX)
git archive v1.1.1 | tar -xf - -C "$baseline"
cp demos/waves/*.blood "$baseline/demos/waves/"
cp demos/drops/*.blood "$baseline/demos/drops/"
cp tools/measure.sh "$baseline/tools/"
(
    cd "$baseline"
    tools/blood pkg fetch
    tools/measure.sh ../old-stability stability
    tools/measure.sh ../old-surface surface
)
```

For a shorter check, run the [individual commands](../demos/README.md#standing-waves) or use the [release script](../tools/verify-release.sh). To repeat just the model checks, or to regenerate the column tables, use the following commands in either checkout.

```sh
tools/blood check
BLOOD_NO_VERDICT_CACHE=1 tools/blood --frozen test -k 'verify model' --engine native --release --guard
mkdir -p .work
tools/blood --frozen build dam.main --opt 3 -o .work/dam-study
.work/dam-study verify full > .work/validation.txt
.work/dam-study span > .work/span.csv
```

The [archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Measurements.zip) also contains the standalone Blood chart generator, timing runs and source changes. Download the [HTML comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Comparison.html) and open it in a browser to switch between resolutions, layouts, pressure tests and splash renders. The charts work offline.
