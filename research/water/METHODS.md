# Methods and sources

[Findings](README.md) · [One-step derivation](impulse/README.md) · [Run record](RECORD.md) · [Reproduction](REPRODUCE.md)

## Resting water

For hydrostatic equilibrium in a uniform liquid, $\nabla p=\rho{\bf g}$. On a plane interface the Young–Laplace pressure difference is zero. The physical reference is zero velocity with free slip, no imposed disturbance and no contact-line model. The stratified marker cloud represents a noisy approximation to the initial interface. A departure from rest measures the entire discrete representation and evolution. It need not be a defect in the linear system solver.

See [University of Hawaiʻi, *Fluid statics*](https://uhslc.soest.hawaii.edu/ocn620/notes/statics.html) for hydrostatic balance and [MIT 18.357, *Stress Boundary Conditions*, equation 5.17](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/b7bb0b648454d24f99424cc25156e7d3_MIT18_357F10_Lecture5.pdf#page=4) for surface tension. [Popinet (2009)](https://www.sciencedirect.com/science/article/abs/pii/S002199910900240X) demonstrates balance in a [stationary droplet test, section 6.2.1](https://gerris.dalembert.upmc.fr/papers/tension.pdf#page=22), using a geometric volume-of-fluid method. That result does not establish equilibrium for Deluge's moving markers.

The [matrix driver](driver/pools.blood) starts with [`Options.water()`](../../fluid/error.blood), APIC, midpoint advection, free-slip walls, ghost pressure and the multigrid preconditioner. Gravity is 9.81 m/s², $\gamma/\rho=0.0000728$ m³/s² and kinematic viscosity $10^{-6}$ m²/s. Each wet cell has eight nominal markers of volume $h^3/8$. The fill includes either a whole or a half layer at the top. We specify box dimensions just below the grid extents so `Grid.new` rounds to the requested counts. Assertions check the resulting grid, marker count, nominal volume, step bound and time step index.

* The [initial plan](PLAN.md) fixes the seeds, switch combinations and limits. In `base.tsv` a row with both forces and viscosity active (`gravity=true`, `tension=true`, `viscosity=true`) and `tight=false` uses the original preset apart from the specified seed or lattice. The label `jitter` in the matrix and `plain` in subsequent tables designate the same 0.72 stratified placement.
* At each fill run all eight tension, viscosity and pressure-setting combinations with gravity. Add two zero-gravity controls with viscosity at ordinary tolerance, one with and one without tension. The default iteration cap, relative tolerance and absolute tolerance are 60, 0.001 and 0.000001. The tighter values are 160, 0.00001 and 0.000000001. Each lattice appears once per setting.
* Every treatment in a tank uses $\Delta t=0.2\,\mathrm{step\_bound}(0,0.75)/r$ from the full preset, with $100r$ steps. The [transfer cases](CONFIRMATION.md) also use $r=2$. They hold physical duration fixed within a tank. Different tank sizes also change cell size, duration and the ratio of gravity to capillarity.
* The three [variant diffs](variants/) each change one stage in a fresh archived copy. `no-jump` skips the capillary pressure jump after the heights are resolved. `no-limit` removes the capillary speed from the position correction limiter. `no-shift` zeros the displacement field before gathering. The original pressure and curvature path remains in place for the latter two. Turning off tension in the preset affects both the jump and the limiter.

Let $N$ be the initial marker count and $K$ the number of steps. The particle statistic in m/s is

$$
u_{\rm rms}=\sqrt{\frac{1}{K N}\sum_{k=1}^{K}\sum_{p=1}^{N}\lVert{\bf v}_{p,k}\rVert^2}.
$$

`first`, `last` and `peak` are maxima of particle speed at step 1, at the final step and over all steps respectively. `initial_bias` is signed mean marker height minus half the nominal depth, in cells. `drift` is the largest absolute change of mean height from its own initial value. Equal marker volumes make this the vertical centre-of-volume motion. Fixed marker count and nominal volume do not guarantee a constant reconstructed liquid surface.

For `flux` recompute the signed sum of outward normal face velocities of each wet cell, then take RMS over those cells and the maximum through time. It has units of m/s. Divide by $h$ for a discrete divergence in s⁻¹ or multiply by $h^2$ for a volume rate in m³/s. `reported` is the maximum RMS residual returned by the pressure solver. `iterations` is the sum through time and `peak_iterations` the largest count on a single step. The [face measurement](../balance/driver/shelf.blood) is independent of the pressure solver's stopping test.

## Adjusting the initial positions

The [placement experiment](SAMPLING.md) changes how the same volume is sampled. The idea of correcting density using particle positions appears in [Macklin and Müller (2013)](https://matthias-research.github.io/pages/publications/pbf_sig_preprint.pdf). [Kugelstadt et al. (2021)](https://www.vci.rwth-aachen.de/publications/0000/0537/) develop implicit density projection for hybrid simulation. [Boregowda and Liu](https://arxiv.org/abs/2403.07779) treat particle initialization for smoothed particle hydrodynamics. Their kernels, objectives and time integration differ from this experiment. None supplies the placement rule or performance claims here.

In cell coordinates $x_p$ write $w_i$ for the release trilinear deposit to cell $i$, including the wall folds. Set $C_i=\sum_p w_i(x_p)/8$. For each occupied half-cell stratum use its midpoint $m_p$ to form $T_i=\sum_p w_i(m_p)/8$. A tent is linear on each half-cell interval and the product is trilinear, so this equals its volume integral over the filled strata in an aligned box. It is not an exact target for arbitrary cut geometry.

Minimize $\tfrac12\sum_i(C_i-T_i)^2$ with a simultaneous update. [`marker_shift`](../../fluid/volume.blood) returns $d_p=-\sum_i(C_i-T_i)\nabla w_i(x_p)$. The [experimental update](relax.blood) is

$$
x'_p=m_p+\operatorname{clamp}(x_p-m_p+d_p/8,-0.24,0.24).
$$

The $1/8$ accounts for the marker's volume in cells. We recompute the full deposit between passes. Every marker stays in its original stratum. The [numerical gradient test](driver/checks.blood) compares one update with symmetric finite differences of the full objective for all 960 coordinates of a 320-marker sample, including walls. The displacement for the difference is $1/64$ cell. Each absolute discrepancy must be below $10^{-5}$ cell.

`before` and `after` are RMS errors in the volume fractions over **all interior grid cells**, including air. `shift` is RMS Euclidean travel from the original positions and `scatter` is RMS Euclidean distance from the stratum midpoints, both in cells. `clips` counts clamped coordinate updates over all passes. Half jitter uses 0.36. The one-, four-, sixteen- and sixty-four-pass trials all start from 0.72 jitter. There is no adjustment after initialization beyond the release's normal solver operations.

## Standing waves

Each inviscid experiment starts with zero surface displacement and maximum wave velocity. Set $L=0.01$ m, $D=L/2$, $k=\pi/L$, $\sigma=\gamma/\rho$ and $A/L=0.005$ or 0.015. In the tension-only case $g=0$, in the gravity-only case $\sigma=0$, and the combined case uses both. The [MIT 18.357 lecture on water waves](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/resources/mit18_357f10_lecture19/) gives the finite-depth dispersion relation in [equation 19.4 on the first page](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf). Bush uses $\sigma$ for surface tension. Here $\sigma$ already includes division by density. For our standing wave we use

$$
\omega^2=(gk+\sigma k^3)\tanh(kD),\quad
\eta(y,t)=A\cos(ky)\sin(\omega t),\quad
\phi(y,z,0)=\frac{A\omega}{k\sinh(kD)}\cos(ky)\cosh(kz).
$$

Measure $z$ from the floor. After any placement change evaluate $\nabla\phi$ at the **actual** positions. Each placement samples the same continuous field, so discrete launch energy and moments can differ. APIC uses its default initial affine state. Viscosity is zero. Use the tighter pressure settings above. The wavelength in the [mode code](driver/response.blood) is the physical channel length multiplied by two.

For period $P=2\pi/\omega$, let $B$ be `step_bound` at the analytical speed bound $A\omega/\tanh(kD)$ and CFL 0.75. Use $r\max(192,\lceil 2.2P/B\rceil)$ steps per period for four periods. The driver sets each step from the desired absolute time minus the current solver clock. It checks the running speed bound before advancing. The 16-cell runs at $r=1$ use 192, 416 and 271 intervals per period for gravity, tension and both respectively. The allowed clock error is below $10^{-9}$ period. Refinement uses a fixed physical width $L/4$.

The measured first cosine moment relative to its initial value is

$$
H(t)=\frac{2D}{AN}\sum_p\left[\cos(k y_p(t))-\cos(k y_p(0))\right].
$$

For a uniform liquid filling the continuum graph to first order, integrating the cosine from the floor to the displaced surface gives $\sin(\omega t)$ after normalization. A finite set of markers approximates this integral. This is a bulk moment, with no rendered mesh or ray tracing involved.

[`project_band`](../balance/driver/probe.blood) integrates the piecewise linear trace against sine and cosine over the most recent full period. `strength` is the norm of the two coefficients and `lead` is the signed phase in cycles, positive for a lead. `height_error` is $|\mathrm{strength}-1|$ and `phase_error` is the absolute wrapped phase. `rms` uses trapezoidal weights on the **squared sample errors** from launch to that row's cycle. `maximum` is the largest absolute sample error over that interval. `peak` is the largest particle speed relative to the analytical bound. All displacement errors use units of $A$. Finite amplitudes, time integration and quadrature can all contribute.

### Opposite launches

Repeat with the velocity negated and set to zero on the same positions. Gravity and surface tension remain as in the moving test. Write $O=(H^+-H^-)/2$, $E=(H^++H^-)/2$, and $S=\sin(\omega t)$. With the same quadrature weights,

$$
\tfrac12(\lVert H^+-S\rVert^2+\lVert H^-+S\rVert^2)=
\lVert O-S\rVert^2+\lVert E\rVert^2.
$$

These are mean squares. `combined` is the square root of the left side. `subtracted` replaces $E$ by $E-H^0$ on the right. `helpful` counts seeds for which that replacement reduces the even RMS. `even_fraction` is the median of the per-seed ratio $\lVert E\rVert^2/\mathrm{combined}^2$. The odd terms can contain nonlinear contributions. A focused-wave experiment by [Chen et al. (2018)](https://doi.org/10.1017/jfm.2018.339) provides precedent for phase inversion. Their wave loads and this marker measurement are different observables.

The [second observable](driver/reversal.blood) is the odd part of $-2Dk\sum_p \sin(ky_p)v_{y,p}/(A\omega N)$ compared with $\cos(\omega t)$. `velocity` reports the cumulative RMS discrepancy and `velocity_initial` the actual normalized launch value. Advection and position shifts can make the velocity moment differ from the normalized time derivative of the position moment. For the complete signed table `strength` and `lead` describe $O$ at period 4. `peak` and `clock_error` take maxima across all three launches.
