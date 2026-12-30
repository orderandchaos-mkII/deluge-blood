# Methods, references and controls

[Findings](README.md) · [Reproduction](REPRODUCE.md) · [Test plans](PLAN.md) · [Selection record](DEVELOPMENT.md)

## Scope

The release is [Deluge v1.2.3](https://github.com/orderandchaos-mkII/deluge-blood/tree/a8f4591673dee9df46d514628acce81c1624a735). We compiled its single-liquid solver both unchanged and with [research hooks](probes.diff). The hooks exist only in a temporary workspace. The baseline calls `Solver.step`. All variants use a regular staggered grid with pressure at cell centres and normal velocities at faces. This is the marker-and-cell (MAC) layout. The affine particle-in-cell (APIC) transfer represents a local velocity and a linear variation at each particle.

The unit of comparison is a pair of simulations with the same grid, step count, starting positions and initial velocities. All runs use the serial CPU path, eight markers per initial full cell, fixed individual mass, static slip walls, multigrid preconditioning, at most 160 pressure iterations, relative tolerance 10⁻⁵ and absolute tolerance 10⁻⁹. The release uses midpoint advection. The selected method changes how the particles move. Vortex simulations use zero gravity and surface tension. The lattice places two markers per axis per cell. Stratified jitter uses the release's deterministic offsets at strength 0.72. Particles are never reordered, added, removed, reseeded or rescaled for this experiment.

State and transfer arithmetic follow the released single-precision solver. Time accumulation and reference diagnostics use double precision. The clock consists of fixed floating-point intervals. The [original whirlpool](../../docs/ACCURACY.md#rotating-tank) shortened a step to land on a target time. Comparing on an identical fixed clock avoids restarting a multistep method at each reporting time. At width 48 this changes the regular release result from about 22.30% to 22.35%. Repeatedly moving an almost symmetric lattice can amplify small changes.

## A rotating flow with a known answer

Start with the two-dimensional Taylor–Green solution in [section 4.2 of *A Semi-implicit Finite Volume Scheme for Incompressible Two-Phase Flows*](https://link.springer.com/article/10.1007/s42967-024-00367-0). Use a box of length 1 along y and z and 1/4 along x. Our stretched and reversed cases follow by direct substitution. With positive integers p and q, sign s, kinematic viscosity ν, and $B=s\exp[-\nu\pi^2(p^2+q^2)t]/\max(p,q)$, set

$$
\begin{aligned}
u &= 0,\\
v &= Bq\sin(p\pi y)\cos(q\pi z),\\
w &=-Bp\cos(p\pi y)\sin(q\pi z),\\
P &= \frac{B^2}{4}\left[q^2\cos(2p\pi y)+p^2\cos(2q\pi z)\right].
\end{aligned}
$$

Pressure is per unit density. The y and z derivatives cancel in the divergence. The advective acceleration is the negative gradient of $P$. Each nonzero velocity component is an eigenfunction of the Laplacian with eigenvalue $-\pi^2(p^2+q^2)$, so its time derivative equals the viscous term. Normal velocity and the wall-normal derivative of tangential velocity vanish at the corresponding boundaries. This gives an exact incompressible Euler solution when ν is zero, and a Navier–Stokes solution for nonzero ν.

| Driver name | p | q | s | ν |
| --- | ---: | ---: | ---: | ---: |
| `unit` | 1 | 1 | 1 | 0 |
| `stretch` | 1 | 2 | 1 | 0 |
| `reverse` | 1 | 1 | −1 | 0 |
| `decay` | 1 | 1 | 1 | 1/256 |

For width n along y, the cell width h is 1/n. The nominal fixed step is h/4, with h/8 also tested at n = 24 in confirmation. Each observation index j corresponds to time j/2, within rounding. The exact velocity enters the solver only in the initial condition. The [driver](driver/main.blood) checks the particle count, clock, finite speeds and residuals and stores four samples per run. The [measurement code](driver/measure.blood) uses the following conventions.

* **Relative particle velocity error** is $\sqrt{\sum_i\lVert v_i-v(x_i,t)\rVert^2/\sum_i\lVert v(x_i,t)\rVert^2}$. It includes all particles. The primary sample uses their positions after the move. The previous-position diagnostic substitutes the positions immediately before the last move in both sums, at the same target time. The maximum particle error is an absolute vector norm.
* **Relative face error** uses the same quotient on all interior MAC faces, comparing each stored scalar to the corresponding reference component. This includes unsupported locations. Dividing by the reference norm of the field keeps the zero x component well defined. Divergence is the RMS of signed net face speeds divided by h over every box cell. The pressure residual is the solver's own RMS over its pressure equations. The quantities have different domains and units.
* **Streamline drift** is the RMS change in $\sin(p\pi y)\sin(q\pi z)$ since seeding. It vanishes for exact trajectories because the gradient of that label is perpendicular to the velocity. It misses phase errors along a streamline. Cross-flow speed is the RMS of the velocity along x.
* **Sampled energy ratio** divides $\frac{1}{2N}\sum_i\lVert v_i\rVert^2$ by its initial value. The exact spatial mean energy is $B^2(p^2+q^2)/8$. The target ratio is $\exp[-2\nu\pi^2(p^2+q^2)t]$. Sampling, velocity and trajectory errors can all affect the ratio. It excludes sub-particle affine energy and potential energy. The energy score is the absolute difference between measured and target ratios.
* **Maximum missing cells** counts the largest deficit in the pressure domain at any step. In a closed full box all interior cells belong to it. The separate path study counts cells lacking actual particle centres at each snapshot. A cell can carry pressure without containing a particle centre.

## The experimental step

[Ding, Shinar and Schroeder, *Affine particle in cell method for MAC grids and fluid simulation*, section 2.4.1](https://www.cs.ucr.edu/~craigs/papers/2019-mac-apic/paper.pdf#page=7) discuss the ordering of motion and projection. [Jiang and Schroeder, *Second order accurate particle-in-cell discretization of the Navier–Stokes equations*, equations 1–8](https://www.cs.ucr.edu/~craigs/papers/2023-second-order-c/paper.pdf#page=4) provide the multistep construction. We use their time-discretization idea. Their full method includes higher-order polynomial transfers and a particular pressure and viscosity splitting. The order they demonstrate does not transfer automatically to this experiment.

### Time integration

The [trial](trial.blood) tracks each marker's previous velocity and nine affine entries. With constant step d and unchanged marker identity, use a first-order start. After startup, move with the two-step Adams–Bashforth velocity

$$
x_{n+1}=x_n+d(3v_n-v_{n-1})/2+\delta_n.
$$

Here $\delta_n$ is the position correction already calculated at the previous projection. The existing travel and collision rules still apply. The marker code records the largest uncorrected component speed used for motion times d/h. A separate check records the maximum marker speed times d/h. These are diagnostics of the requested motion, not an exact record of displacement after position correction and contacts.

The backward differentiation formula with two previous samples (BDF2) gives

$$
\frac{3v_{n+1}-4v_n+v_{n-1}}{2d}=a_{n+1},\qquad
v_{n+1}=\frac{4v_n-v_{n-1}}{3}+\frac{2d}{3}a_{n+1}.
$$

Deposit $(4v_n-v_{n-1})/3$ at the new marker location. Apply the same linear combination to the affine coefficients. Run the existing force and pressure stage with coefficient $2d/3$. On the first step use $v_n$, the initial affine coefficients and d. Sample the projected field and its affine gradients at the new positions without moving again. Physical time advances by d. On the release path the grid projection precedes the final move. The [timing controls](results/sampling.tsv) address this difference.

The new history costs 12 floats per particle. The implementation stores no restart or synchronization protocol. It assumes a fixed step, one fluid and stable indices. It also retains the release's spatial interpolation and viscosity algorithm. It is not a general BDF2 discretization of the complete free-surface problem.

### Coverage and missing velocities

The [interior test](support.blood) saves the previous liquid mask before deposition. A marker-free cell can remain liquid if it and every voxel in its previous 3 × 3 × 3 neighbourhood were liquid or stationary walls, with the central cell itself liquid. This happens before computing the volume defect. The standard present-volume rule remains active. In an already full stationary box the result stays full by induction. The selected method never queries the analytic geometry or velocity to repair a field. Its prior accepts a physical assumption about topology. A newly opened void, a moving wall, reseeding or outflow could invalidate it.

An interior liquid–liquid face with deposited mass below or equal to the release's normalization threshold, 10⁻⁶ in transfer units, has an unreliable velocity. Just before pressure assembly, after the existing viscosity stage, estimate that component by simultaneous averaging of its same-component neighbours. Hold supported faces fixed. Use zero normal velocity at a wall, omit the reflected self-neighbour for tangential slip and omit neighbours with air on both sides. Iterate until the largest change is at most 10⁻⁷ in velocity units or after 96 sweeps. At convergence with sufficient fixed neighbours this is a discrete harmonic extension. The cap need not guarantee convergence. The iteration neither injects particle mass nor enforces energy conservation.

This local mask rule and face extension are engineering hypotheses. The [study tests](vortex_tests.blood) include an air pocket, an open layer and reconstruction across an unsupported block. A Blood model check uses the actual previous-mask and support routines on 81 reachable states with 162 transitions. It varies one of 27 positions at a time between air, water and wall inside an otherwise full neighbourhood, testing two consecutive classifications on the same storage. This covers a single exceptional neighbour, including the central cell. It does not exhaust combinations of multiple air cells, moving boundaries or the dynamics of a free surface.

### Development controls

Only `release volume`, `history volume`, `release laplace` and `history laplace` entered the four-way confirmation. For interpreting the [development commands](cases/development) the remaining arguments have these meanings.

| First method argument | Change |
| --- | --- |
| `release` | Standard projection, velocity gather and midpoint motion |
| `first` | First move from the seeded velocities, then the released midpoint gather and move at the beginning of each step before projection |
| `extrapolate` | Two-step motion, single-step velocity update |
| `velocity` | Two-step motion and velocity update, without affine history in the transfer |
| `history` | Two-step motion, velocity and affine history |
| `quadratic`, `tent` | History with wider [experimental APIC transfers](spline.blood) |

The quadratic B-spline and wall reflections draw on [Ding et al., sections 2 and 4.1](https://www.cs.ucr.edu/~craigs/papers/2019-mac-apic/paper.pdf). The second kernel averages a linear hat over a particle half a cell wide, following the shape function of [Bardenhagen and Kober, section 3.2, equation 40](https://www.sci.utah.edu/~guilkey/MPMPubs/BardenhagenKober%20copy.pdf#page=9). We used different per-axis second moments for the affine fit. These are tests of spatial support. Neither is the polynomial transfer of Jiang and Schroeder.

| Pressure and velocity argument | Change |
| --- | --- |
| `volume` | Release rule |
| `full` | Supply the exact box mask after computing volume defects |
| `known`, `exact` | Supply the exact mask before computing defects, with a single face repair in `exact` |
| `prior` | Prior interior plus a positive present central volume |
| `core`, `patched` | Prior interior plus half the expected local volume, with single repair in `patched` |
| `advected`, `repair` | Prior interior plus positive local volume, with single repair in `repair` |
| `filled` | Release mask plus single repair |
| `memory` | Prior interior without a current volume requirement |
| `laplace`, `weak` | Memory plus harmonic extension at the normalization threshold or up to one marker of mass, respectively |

The single repair averages two-sided neighbour predictions only where both neighbours on an axis have support. An exact mask uses information about a closed test box unavailable in a general free-surface calculation. [Development notes](DEVELOPMENT.md) give the chronology and unsuccessful alternatives.

## An independent three-dimensional field

The [cube plan](cube/PLAN.md) uses the initial velocity in the [NASA-hosted benchmark, section 8.3](https://ntrs.nasa.gov/api/citations/20160001635/downloads/20160001635.pdf#page=47). That benchmark studies a compressible calculation. Only its Taylor–Green initial condition motivates our separate incompressible Euler reference. Use $X=\pi(x+1/2)$, $Y=\pi y$, $Z=\pi z$ and $\tau=\pi t$. Initially

$$
\mathbf u=(\sin X\cos Y\cos Z,-\cos X\sin Y\cos Z,0),\qquad
P=\frac{(\cos 2X+\cos 2Y)(2+\cos 2Z)}{16}.
$$

Each component is odd across its normal wall and even across a tangential wall. The periodic solution thus restricts to a slip cube. The third component of $\partial_\tau\mathbf u$ initially equals $\sin(2Z)(\cos(2X)+\cos(2Y))/8$. This is a direct test of newly generated motion.

The independent [series program](cube/reference/series.blood) imports no Deluge code. Following the Euler recurrence in [Morosi, Pernici and Pizzocchero, equations 2.5 and 3.2](https://arxiv.org/pdf/1203.6865#page=12), write the Fourier coefficient of order m at wavevector k as $-i a_{m,k}$. In our normalization $a_{0,k}=(k_x,-k_y,0)/8$ on the eight signed triples $(\pm1,\pm1,\pm1)$, and zero otherwise. With the projection $P_k=I-kk^T/|k|^2$ for nonzero k,

$$
a_{m,k}=-\frac{1}{m}P_k\sum_{j=0}^{m-1}\sum_{p+q=k}(a_{j,p}\cdot q)\,a_{m-1-j,q}.
$$

The initial mean is zero and the convolution at the origin is checked. Each axis frequency at order m has absolute value at most m+1 by addition. The code retains all signs and all nonzero modes at each order and uses non-cyclic convolution. It checks reflection parity and divergence. A [separable evaluation](cube/reference/evaluate.blood) uses the symmetry to sample MAC faces. Direct signed Fourier sums cross-check selected points. The [client](cube/probe/main.blood) reads these arrays after each output state is reached.

Specific kinetic energy is 1/8. Mean squared curl in the dimensionless coordinates starts at 3/4. Its coefficient at order $\tau^2$ is 5/64. In fact the squared norm of the first time coefficient is 1/64. The first coefficient has $|k|^2=8$ and the initial modes have $|k|^2=3$. Energy conservation cancels the second-order cross term with the initial modes, so the curl coefficient is $(8-3)/64$. The tests evaluate both the first acceleration and this later scalar identity.

The first 12, 18 and 24 order comparison failed the planned 10⁻⁷ relative agreement criterion at t = 1/4. The worst vertical difference between orders 18 and 24 was about 4.8 × 10⁻⁶. Before testing the solver we raised the three orders to 24, 32 and 40. The maximum difference between 32 and 40 was 1.23 × 10⁻⁹ across components and 6.49 × 10⁻⁹ vertically, rounded up. [All eight reference checks](results/observations/reference.tsv) retain both attempts. Small differences between truncated series cannot certify the true error. We use these short times only.

At n cells per side, the solver takes fixed steps h/4. The reference has exact unit extent and times 1/8 and 1/4. Representing h in single precision introduces relative rounding below 10⁻⁷. Compare all $3(n-1)n^2$ interior faces. The vertical quotient has its own denominator, the summed squares of vertical reference speeds. For each metric use the smaller of the nominal and one-step-later release errors evaluated against the same target. [Both observations](results/observations/cube.tsv) remain available. The trial contributes its nominal value only.

The [additional interpolation check](cube/BLEND.md) replays the two release observations against the unmodified solver. It saves the length of their difference and directly measures the error of their midpoint. For each relative norm, we minimize the squared error of a linear blend over the closed interval. We verify the quadratic expression at the midpoint against the pointwise calculation and recheck both endpoints against the original runs. This diagnostic gives the release access to the reference for choosing a fraction. It does not apply to the maximum absolute error. See the [observations](results/observations/blend.tsv) and [calculated minima](results/blend-pairs.csv).

## Long particle paths and passive dye

The [path test](paths/main.blood) selects the midpoint index of each of 1,009 bins in the original marker array. It integrates the steady analytic field with classical fourth-order Runge–Kutta at two step sizes, resetting neither reference. For each observation interval of about 0.5 it uses 64 and 128 equal subdivisions of the actual elapsed time. Differences are measured in the same coordinates as the solver, including transverse displacement. The largest difference over tracked points and times is below 10⁻⁶ of the long side. A test on z = 0 starting at y = 1/2 uses the exact trajectory $y=(2/\pi)\arctan(\exp(\pi t))$. The diagnostic also tests the stationary point.

The [no-shift control](paths/CONTROL.md) sets the position correction to zero without changing the velocity projection that preceded it. The next deposit then differs. The resulting trajectory comparison measures the entire feedback loop. [Kugelstadt, Longva, Thuerey and Bender](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf) describe the distinction between a divergence-free velocity and uniform particle density and present an implicit correction. We retain Deluge's local correction in the selected method.

The [passive trackers](paths/dye/track.blood) sample the unchanged evolving velocity by trilinear or four-point tensor Lagrange interpolation with reflected wall parity. They take an Euler predictor and an explicit trapezoidal corrector with the incoming and outgoing fields. After correction they sample the outgoing field again at the corrected location. Their first velocity is the seeded marker's velocity. They supply no solver input. The analogous tests on sampled ideal face values isolate motion under interpolation and time discretization of a known field. [Van Hinsberg et al.](https://doi.org/10.1103/PhysRevE.87.043307) motivate examining interpolation separately from field accuracy in a different setting. No claim of divergence-free interpolation or exact volume preservation follows from the tracer results.

## Free-surface challenge

The [wave plan](waves/PLAN.md) uses the linear dispersion relation in [MIT 18.357, lecture 19, equation 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf#page=1). The [client](waves/main.blood) starts with the water preset and disables viscosity. Choose gravity g = 9.81 m/s² or zero, and surface tension per unit density σ = 0.0000728 m³/s² or zero, retaining at least one force. The tank has nominal length L = 0.01 m, width L/4, depth $D=L/2$ or $D=L/2+h/2$, and $k=\pi/L$. The actual cell width determines the reference dimensions. Then

$$
\omega^2=(g+\sigma k^2)k\tanh(kD),\quad A=0.005L,\quad
\eta=sA\cos(ky)\sin(\omega t),\quad
\phi=\frac{sA\omega\cos(ky)\cosh(kz)\cos(\omega t)}{k\sinh(kD)}.
$$

The launch sign s is +1, −1 or 0. Initialize velocities with $\nabla\phi$ at the actual starting positions. Use the same intervals for all signs and both solvers. Each time step respects the speed and force bound. Log 64 evenly spaced samples per period. The observables are

$$
H=\frac{2D}{A}\left[\langle\cos(ky)\rangle-\langle\cos(ky_0)\rangle\right],\qquad
V=-\frac{2Dk}{A\omega}\langle v_y\sin(ky)\rangle.
$$

With volume-uniform sampling these have linear targets $s\sin(\omega t)$ and $s\cos(\omega t)$. The averages include all particles. We report RMS discrepancy over 64 times and both signs. The third launch measures numerical motion from rest. Its results are never subtracted from the wave scores. The full-field measure instead uses RMS vector error at the current particles divided by the constant initial peak reference speed $A\omega/\tanh(kD)$. It uses the same nonzero scale at rest. This measure is different from the vortex relative norm.

For an opposite pair, the half difference gives the sign-reversing response and the half sum gives the common response. The squared error over both launches is the sum of the squared error of the former and the mean square of the latter. The reducer checks this identity independently for height and velocity. Nonlinear waves can contribute to both parts. The [full-interval control](waves/CLOCK.md) and [sample timing analysis](waves/SAMPLING.md) were designed after seeing the wave results. They do not alter the original scores.

For the timing analysis we use fourth-order centred differences of the sign-reversing height error on the middle 56 samples at two stencil widths. The comparison is to the sign-reversing velocity error. A cubic through four saved velocities estimates the raw signal half a solver step earlier and later. The release's discrepancy decreased with the later sample in 36 of 36 cases. The trial's increased in 36 of 36. This is consistent with different sample times. Numerical repositioning, interpolation and unresolved high-frequency motion can also enter the difference. We did not infer exact production timestamps from a fitted phase.

## Grid and step choices with the released solver

The [settings comparison](SETTINGS.md) rearranges the original runs. The [follow-up](steps/PLAN.md) exercises the public step directly. Each comparison holds flow and layout fixed except when the initial placement is the subject. We first reduce across seeds in each layout comparison. We use the individual seeds when comparing grids and steps. We treat seed 42 as a subset of the jittered runs. A smaller step at fixed resolution increases the number of grid transfers per orbit as well as changing the time integration.

[Ding, Shinar and Schroeder, sections 3.1.6 and 3.2](https://www.cs.ucr.edu/~craigs/papers/2019-mac-apic/paper.pdf#page=16) examine how repeated transfers accumulate dissipation under refinement. Their argument separates the idealized transfer and the more complicated path that includes a pressure solve. It motivates testing both controls. It does not predict an error for Deluge's moving particles or isolate the cause of a reversal. Each extra step also reevaluates the surface and the position correction.

The [new reduction](analysis/steps.blood) checks repeated lattice trajectories against the earlier observations. The 32- and 48-cell one-roll cases must agree at all four snapshots. The wave cases at the original step must match the 2,304 existing lattice observations including both signs and rest. For the halved wave step, require the number of steps to double and the single-precision step to halve, with an unchanged frequency, initial height moment, peak launch speed and measurement clock. The same observation indices then refer to the same times. The wave criterion checks maximum absolute height error and maximum peak speed from rest as well as the medians of height and velocity errors. Each decision is limited to the indicated group.

## Sensitivity to finite wave amplitude

After observing a near tie in the step comparison, we [solved a separate nonlinear free-boundary problem](nonlinear/README.md). It uses the same launch and actual sample times, reconstructs a velocity potential on the moving interface and includes full curvature. The [original plan for this check](nonlinear/PLAN.md) fixes the comparison, tolerances and refinements. This changes the targets for the height and velocity moments only. The full-field, rest and timing checks retain their original definitions.

## Limits on interpretation

This is local numerical verification. There are no measurements of a real liquid in this study. The Euler cube and nonlinear waves use numerical references. In the analytic rotating flows only two spatial directions vary. The four confirmation flows share a family of functions and reversed cases reuse the same geometry. The phases and processor times are not independent statistical samples. Local hashes document which files defined the tests. They provide no external timestamp. No proposed change to the public solver follows solely from a passing table.
