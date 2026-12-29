# What the standing-wave experiment measures

[Results and interpretation](../../docs/DAMPING.md) · [Reproduction](README.md) · [Design](PLAN.md) · [Velocity transport](TRANSPORT.md) · [Pressure experiment](HEIGHT.md) · [Column depths](COLUMN.md) · [Static noise](NOISE.md)

## Sources and scope

We looked for work on particle–grid transfer, marker volume drift, particle repositioning, interpolation of staggered velocities and inviscid standing waves. This is a targeted review. Page numbers refer to the linked manuscripts. The choice of cases, comparison of two Deluge position rules, measurements of the pressure domain, per-step accounting and pressure intervention are our work.

### What should the wave do?

- **Jon Wilkening and Jia Yu (2012), [Overdetermined shooting methods for computing standing water waves with spectral accuracy, §2.1](https://math.berkeley.edu/~wilken/papers/water2.pdf#page=4).** Their free-boundary equations give the kinematics and dynamics of an irrotational surface. We integrate an initial-value problem in a closed channel using a cosine expansion in [Blood](../../demos/waves/reference.blood). The authors instead find periodic solutions by shooting. Enforcing a sinusoid of constant amplitude and period as ground truth would count physical frequency shifts as error.
- **Andrea Colagrossi, Benjamin Bouscasse and Salvatore Marrone (2015), [Energy-decomposition analysis for viscous free-surface flows](https://pubmed.ncbi.nlm.nih.gov/26651775/).** Their standing waves vary viscosity and amplitude and separate physical viscous contributions. Our inviscid diagnostic measures numerical changes in a different discretization. The viscous decay rates do not apply here.

### Can we locate the energy change?

- **Ounan Ding, Tamar Shinar and Craig Schroeder (2020), [Affine particle in cell method for MAC grids and fluid simulation, §3](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf#page=9).** Their Fourier analysis isolates transfer on a periodic domain with the same pattern of particles in each cell. We therefore separate scatter, pressure and gather, then test the full evolution with walls and a moving free surface. Their [§5.2.3](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf#page=34) distinguishes particle and face-mass kinetic energies and includes an affine contribution. We evaluate that contribution with the trilinear weights of each staggered component.
- **Patrick Mullen et al. (2009), [Energy-Preserving Integrators for Fluid Animation](https://www.geometry.caltech.edu/pubs/MCPTD09.pdf#page=2).** Their energy-preserving Eulerian schemes use a specified discrete inner product. Deluge changes representation within each step. One must specify the norm and its mass weights before interpreting a change. The accounting identity below checks that every change has been assigned. It confers no conservation property.
- **Han Jiang and Craig Schroeder (2024), [Second order accurate particle-in-cell discretization of the Navier–Stokes equations, §5.1](https://www.cs.ucr.edu/~craigs/papers/2023-second-order-c/paper.pdf#page=22).** Their analysis explicitly leaves free surfaces, irregular boundaries and moving boundaries outside the demonstrated scope. A more accurate transfer in isolation cannot establish a convergence order for this channel.

### Should a position change carry velocity?

- **Tassilo Kugelstadt, Andreas Longva, Nils Thuerey and Jan Bender ([2021](https://doi.org/10.1109/TVCG.2019.2947437)), [Implicit Density Projection for Volume Conserving Liquids, Algorithm 1](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf#page=3) and [equations 9–11](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf#page=4).** An incompressible velocity constrains the rate of change of volume. Existing spatial errors can survive the solve. Their algorithm evaluates density after advection, solves a separate pressure equation for it, corrects position while keeping particle velocity, then carries out the ordinary velocity projection. [Surface and wall conditions](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf#page=5) matter because a low deposited density next to air may be correct. Their [§4.4](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf#page=9) leaves kinetic energy and vorticity at large timesteps open. They give us a candidate for a future comparison. Deluge's [bounded local gradient](../../fluid/volume.blood) uses the distribution before movement and a scale from the velocity solve. It has no density Poisson solve.
- **Takahiro Sato et al. (2018), [Extended Narrow Band FLIP for Liquid Simulations, §3.2.2](https://pub.ista.ac.at/group_wojtan/projects/2018_Sato_XNBFLIP/XNBFLIP.pdf#page=5).** In their narrow band a pairwise shift changes the point where velocity is sampled. They report a modest energy benefit from also adding the grid velocity Jacobian times the displacement. [Our test](TRANSPORT.md) borrows that term alone, with Deluge's displacement and contact handling. A benefit in the narrow band need not survive the change of shift, stencil and diagnostic.

### What does the interface contribute?

- **Stéphane Popinet (2009), [An accurate adaptive solver for surface-tension-driven interfacial flows, Fig. 4 and the height-function algorithm](https://www.ljll.fr/~frey/papers/interfaces-free_surfaces/Popinet%20S.%2C%20An%20accurate%20adaptive%20solver%20for%20surface-tension%20driven%20interfacial%20flows.pdf#page=17).** Volume-of-fluid heights can be reconstructed by accumulating fractions in columns with an oriented interface. Deluge deposits marker volumes with overlapping hats. They lack the exact volume-fraction data assumed in that construction. Our [pressure experiment](HEIGHT.md) uses an integral of marker positions only for the first spatial cosine of a single-valued surface. It leaves the general geometry problem open.
- **Craig Schroeder, Ritoban Roy Chowdhury and Tamar Shinar (2022), [Local divergence-free polynomial interpolation on MAC grids, equations 16–17](https://www.cs.ucr.edu/~shinar/papers/2022_div_free.pdf#page=6) and [equation 23](https://www.cs.ucr.edu/~shinar/papers/2022_div_free.pdf#page=8).** Their continuous tensor-product reconstruction makes the divergence a weighted sum of nearby discrete divergences. We evaluate the derivative of the non-interpolating quadratic/linear scheme in wet interiors. This probe leaves both the grid solve and trajectories unchanged.
- **Jing Jin and Craig Schroeder (2026), [Divergence-free interpolation of MAC grid data over irregular domains](https://doi.org/10.1016/j.jcp.2026.114924), and [Jin's dissertation, chapters 2–4](https://escholarship.org/content/qt0b93t24v/qt0b93t24v.pdf#page=6).** The journal paper treats the two-dimensional gap near irregular boundaries. Chapter 3 develops three-dimensional extensions using tetrahedra and cubes. A continuous extension needs boundary data and compatible fluxes. A changing liquid–air surface with missing velocity faces still needs its own test. [Chapter 4, summarized on PDF page 31](https://escholarship.org/content/qt0b93t24v/qt0b93t24v.pdf#page=31), studies initial quadrature errors in the material point method by adjusting volumes or positions. This motivates checking sampling before any advection. Our offset pairs have equal marker volumes and require no optimization.

### What should a volume constraint preserve?

- **Ziyin Qu, Minchen Li, Fernando de Goes and Chenfanfu Jiang (2022), [The Power Particle-In-Cell Method, pp. 7–8](https://www.math.ucla.edu/multiples/publication/qu2022powerpic.pdf#page=7).** Power PIC solves a transport problem that allocates prescribed marker volumes to cells. The liquid–air model introduces unknown air volumes and a surface estimate. The [Taylor–Green test, Fig. 11](https://www.math.ucla.edu/multiples/publication/qu2022powerpic.pdf#page=10) compares kinetic energy at a given simulation resolution. Power APIC lost more energy than APIC with linear weights and less than APIC with quadratic weights there. This is a useful rotating-flow control. It supplies no decay rate for a free surface.
- **Zohar Levi ([2026](https://doi.org/10.1016/j.cag.2026.104532)), [Cell-Constrained Particles for Incompressible Fluids, §§4–5](https://zoharl3.github.io/publ/fluid26.pdf#page=5).** This method constrains particle counts in cells during reassignment. Section 4.1 relaxes the interior rule at surfaces to allow the front to move. Counting centres, summing overlapping marker weights and extracting a liquid isosurface can yield different volumes. A constant global particle count alone establishes none of the local constraints.

Here each marker represents a constant volume. We can ask whether the deposited field stays near one in the interior, whether the pressure domain changes near the surface and whether the volume moment follows a reference wave. Each question has a separate observable. The [column test](COLUMN.md) borrows the idea of an integrated depth from height functions. Its quadratic deposition, long-wave correction and choice of which cuts to move are specific to this experiment. We did not implement Power PIC, cell reassignment or implicit density projection.

The [initial-noise calculation](NOISE.md) uses [stratified sampling variance, Pharr, Jakob and Humphreys, §2.2.1](https://pbr-book.org/4ed/Monte_Carlo_Integration/Improving_Efficiency). We derived the response of the quadratic stencil and the reflected pressure smoother for Deluge. The calculation concerns a static plane of liquid before advection. A [second calculation](PAIRS.md#prediction) uses the antithetic sampling idea of [Hammersley and Morton (1956)](https://www.cambridge.org/core/journals/mathematical-proceedings-of-the-cambridge-philosophical-society/article/abs/new-monte-carlo-technique-antithetic-variates/69A9BBEDC6A4F1B1AF7E0764CD422E15). We tested the predicted variance of the deposited contribution by pairing horizontal offsets of vertically adjacent markers. [Gabrielli and Joyce (2008)](PAIRS.md#why-the-first-moment-matters) explain the corresponding long-wave cancellation for point particles.

## Channel and reference

The [driver](../../demos/waves/main.blood) starts a half-full, closed tank with a level surface. The length $L$ is 10 mm, width $L/8$ and depth $D=L/2$. Gravity is $9.81$ m/s². There is no viscosity, surface tension, moving solid, reseeding or external drive. The velocity field is uniform in the transverse direction at initialization. Along the tank let $k=\pi/L$, $\omega^2=gk\tanh(kD)$, $P=2\pi/\omega$. With $z$ measured up from the bottom the starting velocity potential is

$$
\phi(y,z,0)=\frac{A\omega}{k\sinh(kD)}\cos(ky)\cosh(kz).
$$

Thus the top starts with vertical velocity $A\omega\cos(ky)$. The label $A/h$ gives the prescribed displacement scale. The measured excursion can differ. With $n$ cells along the channel, $h=L/n$ and $A/h=nA/L$. Each full cell starts with eight equal-mass markers. Jitter uses amplitude 0.72 in the release [layout](../../demos/waves/transfer.blood), distinct from $A/h$. Seed zero denotes regular placement.

The particle runs use free-slip walls, multigrid preconditioning and midpoint advection. Only the explicit pressure interventions modify the v1.2.1 [pressure heights](../../fluid/height.blood). APIC carries an affine velocity gradient. Fully filtered FLIP uses FLIP fraction 1 and velocity fit 1. The code checks that the step bound leaves the prescribed interval $P/m$ unchanged in single precision. Each period ends at the first crossing of the theoretical boundary. The driver may take an extra step over a whole run because $P/m$ is rounded to a float.

### Why disable surface tension?

The small length is convenient for comparison with the other drivers. It is not evidence that surface tension would be weak. In [MIT 18.357, *Interfacial Phenomena*, chapter 19, equation 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/04759cfc15c79928ca9f72a18b3864dd_MIT18_357F10_lec_all.pdf#page=79), the linear restoring term for a flat liquid under air is $(gk+\sigma k^3/\rho)\tanh(kD)$. The [water preset](../../fluid/error.blood) specifies $\sigma/\rho=7.28\times10^{-5}$ m³/s². For the 10 mm channel the ratio of capillary to gravitational terms would be

$$
\frac{\sigma k^2}{\rho g}=\frac{7.28\times10^{-5}(\pi/0.01)^2}{9.81}\simeq0.7324.
$$

Including that term would multiply the linear frequency by about 1.316. The water preset also includes viscosity. Our test deliberately isolates the gravity response so both particle and reference solvers integrate the same idealized problem. See the [separate experiments with surface tension](../../docs/ACCURACY.md#waves-with-surface-tension) for other force settings.

### Measurements

For $N$ equal-mass markers, define $H$, the normalized displacement, and $V$, the normalized horizontal-velocity projection, by

$$
H=\frac{L}{NA}\sum_p [\cos(ky_p)-\cos(ky_{p,0})],\qquad
V=-\frac{\pi}{N A\omega}\sum_p v_{y,p}\sin(ky_p).
$$

Integrating the cosine through a uniform liquid of depth $D+\eta$ gives its first surface coefficient divided by $2D$. Since $2D=L$, the linear wave gives $H=\sin(\omega t)$. Differentiating the particle sum gives $\dot H=\omega V$ when marker velocity equals position velocity. Marker shifts, FLIP advection, irregular quadrature and higher modes can violate this idealization. The instantaneous proxy $J=H^2+V^2$ need not equal energy. We difference each run against its own initial $J$.

The [release signal](../../demos/waves/signal.blood) integrates the **piecewise-linear** displacement against sine and cosine over each interval of exactly one linear period, splitting a step that crosses the boundary. We use the length of that coefficient vector as the temporal harmonic and its angle in cycles as phase. Positive phase leads the sine. Track successive windows to unwrap jumps exceeding half a cycle. The half-range uses the sampled crest and trough in that window. The window harmonic and the endpoint $H$ are different measurements. The driver computes cosines in `f32` and sums in `f64`. The budget independently evaluates the two moments in `f64` from the single-precision state.

For a pure sine sampled at $m$ equally spaced points per period, the linear interpolant attenuates the fundamental by $[\sin(\pi/m)/(\pi/m)]^2$. One way to see this is to integrate the centered triangular basis over its two intervals, then translate it to every sample. At 96, 192 and 384 points this alone reduces the reported amplitude by 0.03569, 0.00892 and 0.00223 percentage points. The experiment applies no correction. The two position rules use the same sampling grid. Accuracy comparisons against a finer reference include this measurement effect.

### Sensitivity to sampling time

After seeing early endpoint budgets we added two checks. First compare $J$ with the square of the window harmonic in units of the target. This contrasts an endpoint diagnostic with one averaged over a period. Second, consider a linear oscillator updated by a velocity kick followed by a drift. For $\delta=2\pi/m$ the map is

$$
V'=V-\delta H,\qquad H'=H+\delta V'.
$$

Expanding the two squares gives $J'-J=\delta(H'V'-HV)$. Thus this map preserves $I=J-\delta HV$ exactly. With the same initial state, the paired change of $I$ differs from that of $J$ by at most $\delta(J_c+J_p)/2$ at the endpoint. This follows from $2|HV|\le H^2+V^2$. We report the actual change for our measured $H,V$. Deluge uses midpoint advection and its pressure and marker operations differ from this ideal map. The exercise tests sensitivity to one convention for time staggering. It supplies neither a conserved energy for Deluge nor an alternative decomposition of the one-step effects.

### Reference resolution

Use the [independent potential-flow calculation](../../docs/ACCURACY.md#an-independent-calculation-in-blood) at 32 cosine nodes and 1,536 time intervals per period. It shares the signal integrator and the prescribed initial data with the particle driver. It has no particle transfer, discrete air mask or pressure cut. This is a numerical reference for a smooth, two-dimensional, irrotational wave. It cannot validate the particle solver for breaking waves or for thin sheets.

We added the two mixed refinement cases after specifying the diagonal check in the plan. Across the 12 decimal inputs, the largest absolute changes at period 40 were as follows. Amplitudes are in percentage points and phase in cycles. The differences measure sensitivity to discretization. They give no bound on the continuum error.

| Nodes and intervals | Harmonic | Half-range | Phase |
| --- | ---: | ---: | ---: |
| 24 × 768 to 32 × 768 | < 4 × 10⁻¹³ | < 4 × 10⁻¹³ | < 3 × 10⁻¹⁶ |
| 24 × 1,536 to 32 × 1,536 | < 9 × 10⁻¹³ | < 9 × 10⁻¹³ | < 4 × 10⁻¹⁶ |
| 24 × 768 to 24 × 1,536 | 0.0004183 | 0.0006718 | 1.513 × 10⁻⁹ |
| 32 × 768 to 32 × 1,536 | 0.0004183 | 0.0006718 | 1.513 × 10⁻⁹ |
| 24 × 768 to 32 × 1,536 | 0.0004183 | 0.0006718 | 1.513 × 10⁻⁹ |

The pure-sine interpolation calculation predicts 0.0004183 points for 768 to 1,536 samples. This accounts for the scale of the measured change. At the fine resolution the largest sampled relative energy drift was $4.25\times10^{-12}$ or less. Reference inputs use the decimal ratio in double precision. In the particle solver $A/L$, $L$ and the initial velocity field undergo single-precision rounding. [Reference endpoints and checks](results/reference.tsv).

## Isolating position and history

Only the function `volume_defect` differs in the main comparison. It supplies a local error in the deposited volume. The prior version comes from [v1.2.0](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.2.0/fluid/volume.blood). The [current version](../../fluid/volume.blood) attenuates small corrections with weak neighbouring support. Both use the same pressure-driven scale, position limits and contact rules. The other differences between releases are excluded.

### What the position rule changes

For a cell containing a marker centre let $c_i$ be the deposited volume in cell units and $r=c_i-1$. Both rules suppress a negative residual if an open, unoccupied face neighbour contains less than 0.25 cell of volume. Otherwise the prior rule returns $r$. Let $s$ be the smallest deposited volume among the open face neighbours, capped above at one and set to one if there are none. The current rule is equivalent in real arithmetic to

$$
m=\min(1,8|r|),\qquad f=\min(1,\max(0,4s-2)),\qquad
r_c=r[m+f(1-m)] .
$$

At $c_i=1.025$ with $s=0.5$, the prior defect is 0.025 and the current defect is 0.005. At $s=0.75$ both return 0.025. The number 0.5 here is a **local volume fraction**. It measures how much marker volume reaches a neighbour. Nominal wave displacement is a separate quantity. The code never reads $A/h$.

In these gravity runs [the common scaling step](../../fluid/volume.blood) clips each defect to $\pm 1/8$ then multiplies by a pressure-dependent rate of at most $1/8$. A difference of two such values therefore has magnitude at most $1/32$. The bilinear average of parallel differences respects the same bound on each component of a marker shift, in cells, before [travel limits and collisions](../../fluid/grid.blood). A smaller local defect need not give a smaller difference across a face. The [pressure mask construction](../../fluid/capillary.blood) also treats cells without marker centres separately.

### Following both histories

[The observer](observe.blood) retains the marker-occupied mask before the pressure solver adds and removes cells. It reconstructs the prior defect on this same input, handles promoted cells as in the release and scales both fields with the same pressure solution. The code calls the ordinary gather on copies with the two fields and a zero field. Each has the same departure state, fitted velocities, midpoint and collision handling. Only one result continues. The no-shift arm of a single step is distinct from the 16 trajectories that run with zero defect throughout.

Write $T_c(s)$ and $T_p(s)$ for one complete step under the current and prior policies. For each visited path $r$ form

$$
D_r=\sum_i [J(T_c(s_i^r))-J(T_p(s_i^r))],\qquad D=(D_c+D_p)/2.
$$

Let $\Delta$ be the difference of the two observed changes of $J$ over the run. We call $\Delta-D$ the **history term**. It is the difference in the change of $J$ resulting from evaluating an average of the two one-step changes on different inputs. It includes the response of subsequent transfers, the pressure solve, advection and subsequent shifts. The mean splits interactions equally. Both one-sided values remain available. No local contrast propagates a perturbation into future steps.

### An independent split by operation

For one step let $(H,V)$ be the departure moments. Let $(H_0,V_0)$ denote the no-shift endpoint and $(H_1,V_1)$ the chosen endpoint. Sample the pre- and post-projection horizontal grid velocities at departure positions to get $V_b,V_a$. Apply the same tangential free-slip extension to a copy of the pre-projection velocity for this measurement. Use the gathered no-shift velocities on the old positions for $V_f$. With $F=V_0+V$, sum these exact differences.

| Term | Increment |
| --- | --- |
| Incoming transfer and grid preparation | $(V_b-V)F$ |
| Projection | $(V_a-V_b)F$ |
| Outgoing transfer, fit and contact | $(V_f-V_a)F$ |
| Travel | $(V_0-V_f)F+H_0^2-H^2$ |
| Position correction | $H_1^2+V_1^2-H_0^2-V_0^2$ |

The sum is $J_1-J$. Group incoming and outgoing terms because FLIP retains marker information between them. The allocation uses a common multiplier, so it is a convention. It cannot identify which change caused the pressure solver to see a different input. The position term in this table uses the zero field on a **single path**, whereas $D$ compares current to prior on **both paths**.

## Kinetic and gravitational accounting

All particles start with the same mass. Divide energies by the initial translational kinetic energy, cancelling the common mass and the factor one half. Define $S=\sum_p \lVert v_{p,0}\rVert^2$, $K=\sum_p \lVert v_p\rVert^2/S$ and $U=2g\sum_p(z_p-z_{p,0})/S$. The APIC gradients are initially zero.

In Deluge's [affine scatter](../../fluid/affine.blood) let $c_{paj}$ be the change in component $a$ per cell in direction $j$. Let $d_{paj}$ be the fractional coordinate on that component's staggered lattice. Each two-point hat is a Bernoulli distribution over the two indices. Its displacement from the marker has zero mean and variance $d(1-d)$. The tensor product makes the mixed covariances zero. Expanding the squared local affine field and summing its stencil therefore gives the additional term

$$
B=\frac{1}{S}\sum_{p,a,j} c_{paj}^2 d_{paj}(1-d_{paj}).
$$

This is the component-wise second moment in [Ding et al., §5.2.3](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf#page=34) expressed for cell-scaled gradients. It remains defined when a fractional coordinate is exactly zero. Filtered FLIP has $B=0$. The marker energy change is $K+B-1+U$. A tiny shift of the centre of mass can dominate $U$ for a small wave. Its sign and magnitude cannot by themselves diagnose the fate of the fundamental.

For face $f$ with positive deposited mass $m_f$ and scalar momentum $p_f$, use $\sum_f p_f^2/m_f$ immediately after scatter. On the normalized velocity field use $\sum_f m_f u_f^2$. Divide both by $S$. A component on an empty face contributes zero. Retain the deposited masses through the grid operations. The pre-solve energy uses the actual grid before the auxiliary slip extension used for the mode measurement.

| Stored value | Difference of normalized quantities |
| --- | --- |
| `scatter` | Deposited grid minus departing $K+B$ |
| `forces` | Pre-projection grid minus deposited grid, including acceleration, wall handling and assembly |
| `project` | Projected, slip-extended grid minus pre-projection grid |
| `gather` | No-shift endpoint translation plus post-fit affine variance at departure positions, minus projected grid |
| `move_affine` | Variance at no-shift positions minus variance at departure positions with the same post-fit coefficients |
| `move_height` | Potential change on the no-shift move |
| `shift_motion` | Translation and affine variance at the selected endpoint minus the no-shift endpoint |
| `shift_height` | Potential difference between those two endpoints |

The eight terms telescope. The large hydrostatic parts of `forces` and `project` tend to cancel, so we report their sum. In particular a pressure projection orthogonal in one grid norm need not be orthogonal in this deposited-mass norm. A single step's `direct_height` compares both shifted endpoints with each other. It is a separate contrast and must stay outside the sum. The observer records the largest absolute discrepancy between each cumulative sum and the corresponding direct endpoint change at **every step**.

## Geometry and divergence

For each pre-advection pressure mask, count the highest wet cell of each vertical column relative to the resting row. A column-time is one column at one step. `off` counts column-times with a different top, `ever_off` counts distinct columns that change from rest, `turnover` counts changes of top index between steps and `holes` counts missing wet cells below the top. `affected` counts wet cells with marker centres whose two unscaled defects differ. There can be more than one per column. Deposited-volume error `bulk_rms` is the root mean square of indicator minus one over all columns and steps from the bottom through two rows below the resting top. It includes wall-adjacent cells. Neither this error nor a fixed marker count measures the volume of a reconstructed render mesh.

At eight steps per period [the interior probe](interior.blood) uses a smaller block with one layer removed at each wall, including the bottom, and two rows removed at the resting top. Test all 27 neighbours including the centre for wetness. This yields up to $(n/8-2)(n-2)(n/2-3)$ centres per sample. One centre contributes one discrete divergence and eight subcell samples at all sign choices of $(h/4,h/4,h/4)$.

Let $D_a$ be the high-minus-low face velocity divided by $h$ in component $a$. The discrete divergence is $\sum_a D_a$. In the trilinear velocity field the normal derivative is constant along the normal inside a pressure cell. It interpolates $D_a$ only along the other two axes. At the specified offsets the transverse weights are $9,3,3,1$ divided by 16. Thus the three components can use different neighbouring cells even when every discrete divergence is zero.

In the [quadratic/linear reconstruction](https://www.cs.ucr.edu/~shinar/papers/2022_div_free.pdf#page=8) the derivative of the normal quadratic B-spline is the difference of two shifted linear hats. It adds the same $3/4,1/4$ blend in the normal direction. All components now use the **same** eight-cell interpolation of the discrete divergences. A nonzero pressure residual still survives. The [polynomial test](diagnostic_tests.blood) exploits a field with zero discrete divergence and nonzero off-centre trilinear divergence.

These RMS values have units of inverse seconds. They compare derivatives on identical projected grids. Using a different field for advection would also change velocity values, interpolation across the moving free surface and time integration error. A divergence-free spatial field alone does not make a finite midpoint step preserve volume exactly.

### What a small divergence leaves open

There are two further checks for any proposed advection method. These examples are calculations for simple fields. We have not changed the advection in the study.

**Flux through a grid face.** [Ritoban Roy-Chowdhury, Tamar Shinar and Craig Schroeder (2024), *Higher order divergence-free and curl-free interpolation on MAC grids*](https://doi.org/10.1016/j.jcp.2024.112831) impose flux consistency as a separate condition. Integrating the reconstructed normal velocity over a face should recover the stored value times the area.

On a unit grid the probe above uses a quadratic B-spline in the normal direction, giving weights $(1,6,1)/8$ at the face. Each tangential hat integrated over the face width has weights $(1,6,1)/8$ too. The face average therefore smooths the stored values along **all three axes**. Take an interior velocity with $u_x=y^2$ sampled at integer $y$ and $u_y=u_z=0$. Both discrete and reconstructed divergences vanish. At the face centred on $y=0$, the stored normal velocity is zero. The reconstruction there varies as $|y|$ across the face. Its integral is $1/4$. A future test should measure flux error even on a full wet stencil.

**Time integration.** For rigid rotation at angular speed $\Omega$, write $q=\Omega\Delta t$ and let $R$ rotate a vector by a quarter turn in the plane. Explicit midpoint applied to the exact field gives $x'=[(1-q^2/2)I+qR]x$. The determinant is $(1-q^2/2)^2+q^2=1+q^4/4$. The area increases slightly even though the velocity has zero divergence everywhere. This motivates varying the step size separately from grid spacing.

### An exact target for the rotating tank

The [rotating tank](../../docs/ACCURACY.md#rotating-tank) supplies a check before coupling interpolation to advection. The following is our calculation for the inviscid, rescaled [Taylor–Green field, §4.2](https://link.springer.com/article/10.1007/s42967-024-00367-0). Let $h=1/n$, $q=\pi h$ and $b=2\sin(q/2)/h$. Sample the exact velocity at the **face centres**. For a cell centre $(y,z)$, write

$$
v=\sin(\pi y)\cos(\pi z),\qquad w=-\cos(\pi y)\sin(\pi z).
$$

The two discrete derivatives are $D_y=b\cos(\pi y)\cos(\pi z)$ and $D_z=-D_y$. Their sum vanishes. For signs $s_y,s_z$ in $\{-1,1\}$, move to the probe offset $(s_y h/4,s_z h/4)$. In the trilinear field the $y$ derivative takes one quarter of its value from the neighbouring $z$ row. The $z$ derivative does the reverse. Expanding the cosines gives

$$
\nabla\cdot u_{\mathrm{linear}}
=\frac{D_y(y,z+s_z h)+D_z(y+s_y h,z)}{4}
=\frac{b\sin q}{4}(s_y v+s_z w).
$$

At $n=32$ the RMS over the signs at that centre is $0.07695157\sqrt{v^2+w^2}$ in the tank's units. This is first order in $h$ at a fixed nonzero speed. The compatible spline gives zero divergence in exact arithmetic. Yet its reconstructed face average multiplies either stored component by $[(3+\cos q)/4]^2$, or about 0.997594 here. Each varying axis contributes one factor from the weights above. The exact analytic velocity averaged over the same face gives a different multiplier, $\sin(q/2)/(q/2)$, about 0.999598. A test of flux consistency must say whether the input is a point value or a face average. These predictions cover complete interior stencils before transfer or any time step.

## What can be reproduced

- The [design](PLAN.md) separates the 40 archived comparisons from the scan and the controls. It records observations made before this experiment. [The release measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) contain the original controls under `bench/motion`.
- [Velocity transport](TRANSPORT.md) and the [pressure intervention](HEIGHT.md) were added separately. The former reuses the main cases. The latter uses new seeds. Both are exploratory. Their interpretation must include negative results.
- The [column-depth estimate](COLUMN.md) followed the first one-mode results. It has a separate set of new seeds, reuses the regular controls, and repeats the [square tank](../../docs/ACCURACY.md#square-tank) and [balance](../../demos/waves/balance.blood) tests. [Control checks](analysis/controls.blood) keep missing periods visible. A [static probe](static.blood) followed the still-water result and uses 128 more placements.
- [Paired offsets](PAIRS.md) reuse the original static seeds and repeat the still-water controls and a subset of the channel waves with a change at seeding only. The [comparison tables](DETAILS.md) give the wave results by transfer, timestep and pressure variant.
- [Raw-to-table checks](analysis/read.blood) verify all 40 periods and compare the release fields. [The table reader](analysis/results.blood) checks each endpoint budget again. [Instructions and data](README.md) cover replication and independent reanalysis.
