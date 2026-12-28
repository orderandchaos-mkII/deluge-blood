# Free-surface pressure and motion

**Deluge v1.1.1** · [Download the measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.1/Deluge-v1.1.1-Measurements.zip) · [Compare the splash renders](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.1/Deluge-v1.1.1-Comparison.html)

The [v1.1.2 follow-up](STABILITY.md) extends these tests to 100 periods, fixed-size cavities and pairs of neighbouring cylinders. The results below describe v1.1.1.

In the [v1.1.0 audit](AUDIT.md), a standing wave got its period right to 0.14% while the fastest marker moved at **3.13 times** the reference speed. A cylindrical cavity missed the expected mean pressure by only 0.033%, yet one cell missed by **18.09%**. Those two runs motivated this change to Deluge's Blood solver.

With the same settings, the new peak speed is **1.12 times** the reference and the worst error in that cavity is **2.50%**. The cavity's mean error rose to 0.249%. These examples show why the tests check whole trajectories and individual pressure cells alongside averages.

For the standard 0.5% and 2% standing waves, every tested grid with at least 12 cells along the channel gave less than 2% absolute period error. The stretched drop needed 24 cells across its **radius** to get below 5% in this sweep. For a different scene, repeat at a finer spacing and compare the quantity that matters in the shot. A good period alone can conceal a local current.

[Waves](#standing-waves) · [Resting water](#resting-water) · [Drops and cavities](#drops-and-cavities) · [Collapsing column](#collapsing-column) · [Method](#how-the-boundary-works) · [Reproduction](#reproduction)

## Standing waves

The [wave experiment](../demos/waves/main.blood) uses a 1 cm channel of length $L$, depth $D=L/2$ and width four cells. It uses APIC transfer, midpoint advection, a regular marker lattice and slip walls. Set $k=\pi/L$ and $\sigma=\gamma/\rho$, the surface tension divided by density. The small-amplitude [finite-depth dispersion relation](https://ocw.mit.edu/courses/8-03sc-physics-iii-vibrations-and-waves-fall-2016/ef731c1b91d77a6db003f6c27e300d25_MIT8_03SCF16_Textbook.pdf#page=304) gives

$$
\omega^2=(gk+\sigma k^3)\tanh(kD),\qquad P=2\pi/\omega.
$$

The initial vertical velocity at the surface is $A\omega\cos(ky)$. Track the fundamental by averaging $\cos(ky)$ over the markers, subtracting its starting value and multiplying by $2D/A$. The reference is $\sin(\omega t)$. This measurement is independent of surface meshing and rendering. The ordinary run uses the smaller of $P/192$ and half the solver step bound at CFL 0.75. It measures the period between the first and third interpolated zero crossings.

### Local speed

The 2% gravity wave has $A/L=0.02$, $g=9.81$ m/s² and zero surface tension. The table gives **v1.1.0 → updated** at 64 cells along $L$ with 65,536 markers. Speed is in units of $A\omega$. The last column counts the most markers simultaneously above $2A\omega$. Both measurements cover the whole run, including the time after the first period.

| Maximum step | Signed period error | Peak speed | Markers above 2 |
| --- | ---: | ---: | ---: |
| $P/96$ | +0.152% → +0.041% | 3.661 → 1.148 | 102 → 0 |
| $P/192$ | −0.142% → +0.052% | 3.127 → 1.125 | 78 → 0 |
| $P/384$ | −0.002% → +0.060% | 2.102 → 1.140 | 16 → 0 |
| $P/768$ | +0.008% → +0.053% | 1.448 → 1.120 | 0 → 0 |

Across the same four step limits at 32, 48 and 64 cells, the largest peak fell from 3.702 to 1.148. The largest absolute period error fell from 0.670% to 0.181%. The two smallest steps at 64 cells had slightly more accurate periods in v1.1.0. The new solver has no speed cap.

### Period and displacement

The standard sweep covers gravity, capillarity ($\sigma=0.0000728$ m³/s²) and both together at $A/L=0.005$ and 0.02. The three period columns show signed errors at 2%. Positive means slow. The last column gives the largest first-period RMS elevation error in units of $A$ over all six runs on that grid.

| Cells along $L$ | Gravity | Capillary | Both | Worst RMS |
| ---: | ---: | ---: | ---: | ---: |
| 8 | +7.25% → +4.42% | +28.64% → +11.46% | +14.19% → +6.72% | 0.4957 → 0.2221 |
| 12 | +4.04% → +1.85% | +9.24% → +1.53% | +6.14% → +1.71% | 0.2160 → 0.0478 |
| 16 | +2.51% → +0.88% | +5.44% → +0.89% | +3.70% → +0.83% | 0.1382 → 0.0274 |
| 24 | +1.30% → +0.38% | +2.29% → +0.34% | +1.51% → +0.38% | 0.0763 → 0.0139 |
| 32 | +0.64% → +0.15% | +2.05% → −0.13% | +1.13% → +0.28% | 0.0541 → 0.0108 |
| 48 | +0.17% → +0.17% | +1.10% → −0.61% | +0.70% → −0.04% | 0.0302 → 0.0141 |
| 64 | −0.14% → +0.05% | +0.42% → −0.10% | +0.49% → +0.14% | 0.0187 → 0.0037 |

Absolute period error and first-period RMS error decreased in all 42 runs before rounding. Individual speeds still need separate checks. For example, the 32-cell capillary peak at 2% rose from 1.292 to 1.481.

The additional 12 capillary runs vary $A/L$ over 1%, 3%, 4% and 6% at 24, 32 and 40 cells. The largest absolute period error fell from 14.47% to 3.40%. Four peaks rose. At 40 cells and 6% the peak went from 1.313 to 1.819. The linear reference becomes less representative as steepness increases.

### Sustained motion

A window ends with the first step to reach each multiple of the theoretical period. Each step belongs to one window. The table shows half the range of the measured mode in window eight, as a percentage of $A$. The right column is the maximum speed across **all eight** windows, in units of $A\omega$. The driver keeps measuring even if the mode never crosses zero.

| Cells | Forcing | Eighth-window half-range | Peak speed |
| ---: | --- | ---: | ---: |
| 16 | Gravity | 84.74% → 96.01% | 2.684 → 1.074 |
| 16 | Capillary | 100.03% → 93.03% | 1.145 → 1.044 |
| 16 | Both | 93.02% → 86.74% | 2.265 → 1.193 |
| 24 | Gravity | 43.74% → 98.98% | 2.979 → 1.095 |
| 24 | Capillary | 96.25% → 96.77% | 8.558 → 1.254 |
| 24 | Both | 79.47% → 97.95% | 5.242 → 1.085 |
| 32 | Gravity | 8.84% → 98.80% | 7.691 → 1.272 |
| 32 | Capillary | 69.41% → 97.67% | 5.193 → 1.481 |
| 32 | Both | 136.57% → 97.54% | 9.576 → 1.241 |

The coarsest capillary and combined waves lose more amplitude with the new solver. In a further 12-period gravity test at 32, 48 and 64 cells the final half-ranges were 99.01%, 99.04% and 97.18%, up from 2.19%, 18.92% and 9.88%. The 64-cell peak was still **2.26** across that run, down from 8.55. It first passed twice the reference speed in period 11.

![The 64-cell gravity wave keeps nearly its full amplitude for twelve periods. The updated peak speed still rises in the last four periods.](gravity.svg)

### Transfer and marker placement

After selecting the filter parameters, we repeated three cases with 98% FLIP, stratified markers or both. The jitter was 0.72 with seed 93871. Each row reports the same eighth-window half-range and eight-period peak as above. Regular APIC is the reference in the preceding table.

| Forcing | Transfer | Markers | Eighth-window half-range | Peak speed |
| --- | --- | --- | ---: | ---: |
| Gravity, 32 cells | FLIP | Regular | 45.23% → 94.92% | 6.291 → 1.318 |
| Gravity, 32 cells | APIC | Stratified | 7.11% → 94.91% | 5.863 → 1.796 |
| Gravity, 32 cells | FLIP | Stratified | 50.54% → 92.98% | 5.334 → 2.158 |
| Capillary, 24 cells | FLIP | Regular | 74.58% → 71.56% | 1.091 → 1.120 |
| Capillary, 24 cells | APIC | Stratified | 95.14% → 97.11% | 1.465 → 1.114 |
| Capillary, 24 cells | FLIP | Stratified | 76.45% → 72.58% | 1.166 → 1.183 |
| Both, 24 cells | FLIP | Regular | 76.40% → 80.53% | 1.826 → 1.054 |
| Both, 24 cells | APIC | Stratified | 101.98% → 96.70% | 4.004 → 1.169 |
| Both, 24 cells | FLIP | Stratified | 89.48% → 80.87% | 4.068 → 1.308 |

The gravity wave retains more amplitude in every layout. Both capillary runs with FLIP lose more amplitude and have slightly higher peaks with the new solver. A single seed cannot estimate the spread over random placements.

## Resting water

The [pool tests](../demos/waves/pool.blood) sample the centre, edge and corner of the top pressure layer in a half-full 1 m cube with 8, 16 and 32 cells per side. For regular markers with the ghost surface enabled, the largest relative pressure error at steps 1 and 32 was below $7\times10^{-7}$. The largest speed at those samples was below $2.6\times10^{-7}$ m/s.

With stratified markers the surface is only statistically level. We used the water preset on a 16³ grid with jitter 0.72 and seeds 42, 839, 5401, 71 and 9682. Run 128 steps over $2\sqrt{1\,\mathrm{m}/g}$. Each entry is the worst over time and seeds as a percentage of $\sqrt{gh}$.

| Offset from half full | RMS speed | Peak speed |
| ---: | ---: | ---: |
| $-0.375h$ | 1.270% → 1.371% | 15.668% → 13.353% |
| 0 | 0.752% → 0.602% | 6.555% → 5.226% |
| $+0.375h$ | 1.319% → 1.036% | 11.779% → 8.809% |

The largest peak fell at every level. The lower fill has a higher worst RMS speed. For the same fill the worst time-averaged RMS speed fell from 0.902% to 0.841%.

## Drops and cavities

A liquid sphere in vacuum should have gauge pressure $2\gamma/R$ and a cylinder $\gamma/R$. The signs reverse for an empty cavity in liquid. These are the [Young–Laplace pressure jumps](https://web.mit.edu/2.21/www/Lec-notes/Surfacetension/Lecture3.pdf#page=1). The [drop experiment](../demos/drops/main.blood) uses $R=0.25$ m, $\sigma=0.002$ m³/s², zero gravity and zero explicit viscosity. Cylinders span four cells between neutral walls. Air has prescribed pressure and no simulated inertia.

Divide each pressure by its signed target. The three error measures below are the absolute error of the cell mean, the RMS of the cell errors and the largest absolute error in any cell. Each entry is the maximum over four placements and radii of 6, 8, 12, 16 and 24 cells. The three maxima may occur in different runs.

| Geometry | Mean error | RMS error | Worst-cell error |
| --- | ---: | ---: | ---: |
| Liquid sphere | 0.157% → 0.149% | 0.766% → 0.499% | 5.085% → 3.206% |
| Spherical cavity | 0.500% → 0.406% | 0.510% → 0.411% | 5.314% → 3.498% |
| Liquid cylinder | 1.095% → 1.173% | 2.629% → 2.327% | 15.184% → 6.655% |
| Cylindrical cavity | 1.538% → 1.465% | 2.159% → 1.907% | 18.087% → 7.722% |

The 18.087% error came from a regular cylindrical cavity offset by $(0.37,0.22)h$ at 24 cells per radius. In that exact trial it fell to 2.500%. The largest remaining error in this group, 7.722%, is in a centred cavity at 12 cells. A separate 24-run spherical check includes radius four. Its worst error fell from 5.085% to 3.659%.

### Finer grids and different marker placements

The standard placements combine a centred or translated shape with regular markers or jitter 0.72 and seed 42. The second set uses offsets $(-0.285,0.425,0.32)h$ and $-0.475$ times that vector, with regular markers or jitter 0.84 and seed 16987. The cylinder ignores the axial offset.

| Runs | Geometry and radius in cells | Worst mean error | Worst RMS error | Worst-cell error |
| ---: | --- | ---: | ---: | ---: |
| 80 | Standard placements, both shapes and signs, 6–24 | 1.538% → 1.465% | 2.629% → 2.327% | 18.09% → 7.72% |
| 144 | New placements, both signs, spheres 7–20 and cylinders 7–160 | 1.869% → 1.486% | 11.179% → 2.549% | 365.91% → 7.31% |
| 20 | New placements, cylindrical cavities 192–384 | 2.806% → 3.694% | 16.868% → 4.795% | 901.63% → 14.10% |

The worst cell and peak marker speed improved in **244 of 244** matched runs. RMS pressure error improved in 241 and absolute mean error in 112. Every pair had the same number of active cells, with no isolated pressure cells. This is one step at one fifth of the capillary step bound, with relative and absolute solver tolerances of $10^{-6}$ and $10^{-9}$.

The large percentages on fine grids are relative to a small pressure jump in solver units. The updated worst-cell errors at 192, 224, 256, 320 and 384 cells per radius are 8.29%, 10.89%, 9.77%, 14.10% and 13.77%. These data show persistent sampling error and do not establish convergence. A fixed four-cell span also changes the physical width as the grid is refined.

### Resting and stretched drops

For the quadrupole mode of a free drop, the [Rayleigh–Lamb expression in Chang et al., equation 1](https://cecas.clemson.edu/~jbostwi/wp-content/uploads/2017/07/cbsdPRE2013.pdf#page=1) with mode two and zero gas density gives $P_2=2\pi\sqrt{R^3/(8\sigma)}$. We use this as a clock for the resting sphere and as a small-amplitude reference for a drop stretched by 8% along one axis at constant volume. The latter test measures the axial second moment about the centre of mass. Its period runs from the first to the third interpolated zero crossing.

The first three columns of results take maxima over the same four standard placements and one $P_2$ from rest. Speed is a percentage of $\sqrt{\sigma/R}$. The motion tests use half the capillary step bound and ordinary solver tolerances of $10^{-4}$ relative and $10^{-8}$ absolute. The oscillation column uses one centred, regular placement.

| Cells per radius | Centre pressure error | RMS speed | Peak speed | Stretched period error |
| ---: | ---: | ---: | ---: | ---: |
| 6 | 0.330% → 0.245% | 1.718% → 1.333% | 4.642% → 3.658% | +36.56% → +31.24% |
| 8 | 0.306% → 0.168% | 1.183% → 0.799% | 3.713% → 2.154% | +20.84% → +19.79% |
| 12 | 0.298% → 0.291% | 1.071% → 0.886% | 3.968% → 2.555% | +8.92% → +6.64% |
| 16 | 0.209% → 0.236% | 0.770% → 0.691% | 4.389% → 3.601% | +6.88% → +5.63% |
| 24 | 0.286% → 0.220% | 0.716% → 0.589% | 5.297% → 3.515% | +4.69% → +3.17% |

Peak speed fell in 19 of 20 resting trials. At radius six, placement one, the peak rose from 1.928% to 1.929%. The period is still substantially too long on coarse grids. The small-amplitude result does not account for the finite stretch or the sampled initial shape.

## Collapsing column

We also repeated the [Martin and Moyce comparison](AUDIT.md#collapsing-column-experiment) with the original station definitions and regression bands. These are the **updated** water runs. Time starts at station 1.44. The final column is the fall in height.

| Transfer | Cells per base | ΔT to 3.00 | ΔT to 4.11 | H(1) | H(2) | Fall |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Experiment | | 1.320 | 2.140 | 0.806 | 0.500 | 0.306 |
| FLIP 0.98 | 12 | 1.365443 | 2.175475 | 0.804159 | 0.497439 | 0.306720 |
| FLIP 0.98 | 24 | 1.438452 | 2.264305 | 0.801364 | 0.495830 | 0.305534 |
| FLIP 0.98 | 48 | 1.459518 | 2.240374 | 0.801876 | 0.496815 | 0.305061 |
| APIC | 12 | 1.365501 | 2.159993 | 0.804111 | 0.497285 | 0.306827 |
| APIC | 24 | 1.470109 | 2.286513 | 0.801282 | 0.495660 | 0.305622 |
| APIC | 48 | 1.439730 | 2.211046 | 0.801808 | 0.496725 | 0.305082 |

All six water runs passed the existing checks. The largest arrival error was +11.37% at station 3.00 for 24-cell APIC. At 48 cells the first FLIP interval moved further from experiment, from +9.94% to +10.57%. The six inviscid controls agreed with v1.1.0 to the printed precision. The serial and pooled runs agreed at the sample points and on the final checkpoint.

We also repeated the 12- and 24-cell water cases with both transfers and the [same eight seeds](AUDIT.md#sensitivity-to-marker-placement) in the eight-cell slice and a square reservoir. All 64 runs met the comparison bands. At 24 cells the interval to station 3.00 was 8.85% to 11.71% longer than measured across the 32 runs. The arrival delay persisted in both geometries. In the 24-cell square, the mean FLIP interval moved further from experiment, from 1.4453 to 1.4554. See `columns/` in the [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.1/Deluge-v1.1.1-Measurements.zip) for individual runs and the additional Blood client.

## How the boundary works

### Height and impulse

Bridson and Müller-Fischer discuss [ghost pressure](https://cg.informatik.uni-freiburg.de/intern/seminar/animation%20-%20Grid%20Fluids%20-%20SIGGRAPH%20Course%20-%202007.pdf#page=51) and [velocity extrapolation](https://cg.informatik.uni-freiburg.de/intern/seminar/animation%20-%20Grid%20Fluids%20-%20SIGGRAPH%20Course%20-%202007.pdf#page=67). Pressure is prescribed at the interface, which may lie between grid samples. A moving marker can sample velocities outside the pressure domain. [Aslam](https://www.sciencedirect.com/science/article/pii/S0021999103004170) describes polynomial extrapolation using auxiliary PDEs. Deluge uses a direct one-cell extension. The specific height estimates, selection rules, cutoffs and checks below are our numerical choices.

1. **Locate the cut.** The [boundary code](../fluid/capillary.blood) scatters marker volume to cell centres. On a resolved column, let $x=c_\ell-1/2$ in the liquid and $y=1/2-c_a$ in the air. The two-cell estimate is $x+c_a$. The previous three-cell sum let sampling error one cell deeper move the interface. For two regular markers per axis, the linear hat changes support a quarter cell from either centre. Blend between $x+c_a$, $x$, $1-y$ and $x/(x+y)$ using the clipped weights $4x$ and $4y$. Near a shallow crossing use the half-volume interpolation. Thin sheets and wall contacts have separate rules.
2. **Correct the pressure.** The transverse $[1,2,1]$ filter uses differences of valid two-cell sums and tapers off within an eighth of a cell of a row change. Clamp the distance to 0.001–1 cell. The assembly and velocity projection use the same face conductance and capillary jump. A very small cut makes the diagonal large. On capillary rows with zero stored pressure use the initial estimate $b_i/A_{ii}$ so the jump contributes less to the initial residual used by the relative stopping test. Nonzero warm starts and the solver tolerances are unchanged.
3. **Continue the impulse.** For a face between two air cells with marker support, use the pressure increment on a parallel liquid face. With two samples, extend by one more difference, $u_0+(u_0-u_1)$. With one, use $u_0$. Average up to four parallel contributions once. Where none exists, continue along the normal, averaging opposing contributions in narrow gaps. Multiphase increments use the projection's density weights. The extension leaves marker mass, the original FLIP sample, solid faces and the pressure equations alone. Linear extrapolation can overshoot in rapidly varying flow.

The [pressure tests](../fluid/pressure_tests.blood) rotate and reflect these stencils, block individual neighbours and exercise competing contributions. The [slab test](../fluid/curvature_tests.blood) checks both interfaces at 19 translations along each axis, including the cut floor.

### Curvature

[Popinet's study](https://www.ljll.fr/~frey/papers/interfaces-free_surfaces/Popinet%20S.%2C%20An%20accurate%20adaptive%20solver%20for%20surface-tension%20driven%20interfacial%20flows.pdf#page=1) is a useful benchmark for force balance in a stationary drop. Its method uses geometric volume fractions and height functions. Deluge keeps the [marker-based normal and curvature estimate](AUDIT.md#estimating-curvature) and changes the filtering of the jump along the interface.

The [surface graph](../fluid/curvature.blood) joins compatible normals along short wet paths, reflecting at shared walls. Its symmetric link weights include a factor $\max(0,n_i\cdot n_j)^{64}$. Let $S$ be its row-normalized average with self weights. Each connected component gets a single polynomial in $X=I+(8/7)(S-I)$. Symmetry makes the vertex degrees a left eigenvector of $S$ at eigenvalue one. Each polynomial has unit response there, so the degree-weighted mean jump on a fixed component is preserved up to roundoff. This property alone says nothing about how accurately the markers sampled the true mean curvature.

The polynomials use [Jackson damping, equation 71 in Weiße et al.](https://arxiv.org/pdf/cond-mat/0504627#page=9). Two 48-term low passes use angles $2\pi/17$ and $2\pi/22$ with gain $1+(133/24)(1-X)$. On a plane along a grid axis, $1-X\approx 2(kh)^2/7$. The gain offsets the leading attenuation from the indicator variance $3+1/6$ in cell units. Two normalized zero-angle kernels, with 48 and 144 terms, have no extra gain. The recurrence shares one traversal per degree and stops at 48 unless a component needs the long kernel.

Use degree-weighted averages of the normals and of the **signed** curvature in cell units. Write $c=|\overline n|^2$, $b=|\overline{\kappa h}|$, and let $N$ count vertices. Define $t=\min(1,\max(0,x))$ and $E(x)=t^2(3-2t)$. The table gives the empirical weights.

| Response | Weight |
| --- | --- |
| Aligned normals, $2\pi/17$ | $a=E(3c-1)$ |
| Tight bend, $2\pi/22$ | $l=(1-a)E((16b-0.5)/0.75)$ |
| Long kernel | $f=(1-a)E(2-96b)E(N/144-1)$ |
| Short kernel | $1-a-l-f$ |

The two bend ranges are disjoint. A plane and a large cylinder can both have very small $b$. Their mean normals distinguish them. A prototype using $b$ alone returned to the detail filter on fine cylinders, with more than 100% local error at 224 cells per radius. A separate prototype choosing the response per vertex excited a 3% capillary wave at 24 cells to over 16 times its reference speed. The [filter tests](../fluid/curvature_tests.blood) check the responses against independent cosine sums, isolate disconnected surfaces and distinguish a flat sheet from a ring at the same mean curvature.

A surface merging or splitting can change the response across a whole component. Fine detail on a connected, strongly curved sheet can be attenuated. The thresholds were developed with these experiments. They warrant testing on other geometries, contact angles and marker distributions.

## Reproduction

Use the full repository, Blood 0.0.22 and the pinned dependencies. These measurements were made on Apple M2 Max, macOS arm64, Blood build `609f4152` with `--opt 3`. The [v1.1.0 measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Measurements.zip) supplies the original controls. For the extra cases we compiled the same new drivers with the [unchanged v1.1.0 solver](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.1.0/fluid). The comparisons above use unrounded CSV values.

Run both versions from the v1.1.1 repository root with fresh output directories and the v1.1.0 tag available. The [measurement script](../tools/measure.sh) checks row counts and refuses to merge results into an existing directory. Each run produces 38 CSV files with 566 data rows. The longest drop cases can take several minutes.

```sh
tools/blood pkg fetch
tools/measure.sh .work/surface-new surface

baseline=$(mktemp -d .work/surface-old.XXXXXXXX)
git archive v1.1.0 | tar -xf - -C "$baseline"
cp demos/drops/*.blood "$baseline/demos/drops/"
cp demos/waves/*.blood "$baseline/demos/waves/"
cp tools/measure.sh "$baseline/tools/"
(
    cd "$baseline"
    tools/blood pkg fetch
    tools/measure.sh ../surface-v1.1.0 surface
)
```

The [wave](../demos/README.md#standing-waves) and [drop](../demos/README.md#free-drops) commands also work individually. For the separate [column experiment](../demos/README.md#dam-break), run `dam verify full` and `dam span`. `FULL_DAM=1 FULL_SPAN=1 tools/verify-release.sh` runs both inside the release checks.

### Verification

All 310 workspace tests passed in guarded native builds on macOS and Linux arm64. The macOS runs with AddressSanitizer and UndefinedBehaviorSanitizer passed separately. The standalone two-library package passed its 276 tests on both systems. The Linux compiler was Blood 0.0.22 build `8172ba85`. Its `speeds 64`, `shapes 24` and `sampling` CSVs matched all 92 data rows from macOS byte for byte. The Wasm module passed validation and the [Node smoke test](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.1.1/.github/workflows/ci.yml) covering particle export, meshing and a small render.

As a visual check we ran the [surface-tension study](../demos/README.md#showreel) with `showcase tension OUTPUT 96 960 540 6 28` on both versions. Each simulation ended with 167,531 markers. Frame 57 matched its separately rendered `still` byte for byte within each version. The crown and the spray differ between solvers. These images have no measured ground truth.

### Cost

We timed four runs per driver and version with `/usr/bin/time -p`, alternating the order of each pair. The entries are median user CPU seconds with the range in parentheses. These are whole commands, including initialization and output to the null device. Other numerical checks shared the machine. All four ranges overlap.

| Command | v1.1.0 | Updated |
| --- | ---: | ---: |
| `waves 24` | 5.690 (5.48–6.18) | 5.620 (5.35–6.28) |
| `drops rest 8` | 4.930 (4.68–5.00) | 4.680 (4.61–5.00) |
| `drops shapes 16` | 0.885 (0.88–0.95) | 0.940 (0.92–0.97) |
| `drops fine 192` | 1.940 (1.93–1.98) | 1.970 (1.97–1.97) |

The regression thresholds in the drivers are engineering checks. They cover the stated inputs and observables. They do not certify arbitrary free-surface flows or predict the error of a rendered shot.
