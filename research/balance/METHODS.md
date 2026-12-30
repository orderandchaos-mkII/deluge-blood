# Methods and sources

[Results](../../docs/BALANCE.md) · [Design](PLAN.md) · [Run record](RECORD.md) · [Instructions](README.md)

The first experiment changes only marker positions at initialisation. The second compares two versions of the pressure solver on matched inputs. We separate the physical equations, the numerical choices drawn from the literature and the specific rules tested here. No paper cited here reports these Deluge measurements.

## Pressure and velocity

Take $h$ as the cell width, $g$ as the positive magnitude of downward acceleration and $r_i$ as relative density. Write $P_i=\Delta t\,p_i/(\rho_{\rm ref}h)$ for the scaled pressure returned by the solver. Its units are velocity. In a uniform liquid at rest the exact head at depth $z$ below the surface is $P_i/(r_i g\Delta t)=z/h$. No sideways velocity is expected.

For a Dirichlet condition $J_i$ a fraction $\theta$ of a cell from the centre, linear extrapolation gives a face impulse of magnitude $(P_i-J_i)/(r_i\theta)$ with its sign set by the face orientation. The [SIGGRAPH 2006 Fluid Simulation notes, §4.5, p. 39](https://www.cs.ubc.ca/~rbridson/fluidsimulation/2006/fluids_notes.pdf#page=51) derive the ghost value for zero boundary pressure and discuss a small positive minimum distance. Our extension to a jump follows by subtracting the boundary value. Their example of $10^{-6}$ motivates a finite lower bound. It supplies no criterion for when this is appropriate for a noisy particle field.

[Ng, Chen, Min and Gibou, *Guidelines for Poisson Solvers on Irregular Domains with Dirichlet Boundary Conditions Using the Ghost Fluid Method*](https://doi.org/10.1007/s10915-009-9299-8) examine solution errors, gradients and conditioning separately. This is why the [stepped surface test](driver/shelf.blood) uses velocities after projection as another measurement. The geometry, local guard and relative pressure transformation below are choices for Deluge.

### The short distance rule

[Assembly](../../fluid/capillary.blood) must first identify exactly one [resolved surface normal](../../fluid/height.blood). In particular the sample inside must be wet, backed by another wet sample or a wall, and the decrease across the normal must support a crossing. A sheet with one wet layer or two plausible normals uses the existing local estimates. Store raw trilinear deposits as $c$. Let $d$ be the outward signed stride and $T$ the open immediate neighbours in the other two directions.

For an unfiltered normal height below 0.001 cell, compute

$$
e_i=\max\left(
 |c_{i-d}-1|,\ |c_i-1/2|,\ c_{i+d},\
 \max_{j\in T}\{|c_j-c_i|,\ |c_{j-d}-1|,\ c_{j+d}\}
\right).
$$

Ignore the last term if $T$ is empty. If either normal sample above or below an open neighbour is solid, keep the ordinary floor. Otherwise use $\theta_{\min}=\min(10^{-3},\max(10^{-6},e_i))$. The filtered height is bounded below by this value and above by one. The existing height filter and its taper are unchanged. Clear the pressure guess at a row whose lower bound decreases. An old guess multiplied by a large new diagonal can dominate the initial residual used in the relative stopping test.

When two adjacent columns share a height link, use the existing transverse crossing. When the link is missing on the air side, the opposite neighbour is wet and the **final** height $\theta$ is below 0.001, set

$$
d_a=\max(0,\tfrac12-c_j),\qquad \theta_t=\theta/(\theta+d_a).
$$

For that fallback, $c_i\ge1/2$ implies $d_a\le |c_j-c_i|\le\theta$. The transverse conductance therefore cannot exceed twice its regular value in exact arithmetic. This bound applies to the missing-link estimate. It need not hold for linked columns, the original fallbacks or all faces of a moving surface. Two open sides and blocked faces retain their previous treatment. The rule uses the measured local profile, with no alignment to gravity or prescribed waterline.

### Pressure relative to a jump

A liquid-liquid edge has conductance $k_{ij}=2/(r_i+r_j)$. Denote the sum of the air conductances on a row by $W_i$. The pressure equation is

$$
\sum_{j\sim i} k_{ij}(P_i-P_j) + W_i P_i = b_i + W_i J_i .
$$

Set $s_i=J_i$ on shortened rows with a nonzero jump and zero elsewhere. Substitute $P_i=q_i+s_i$. The left-hand matrix on $q$ is unchanged. The new right-hand side is

$$
b_i+W_i(J_i-s_i) + \sum_{j\sim i} k_{ij}(s_j-s_i).
$$

We skip the large self-cancelling air term at source. Each shifted row contributes $-k_{ij}s_i$ to itself and $+k_{ij}s_i$ to its liquid neighbour, including when both rows are shifted. The same operation works with variable density. Before [updating velocities](../../fluid/solver.blood), save $q_i$ for **every air face** of a shifted row and restore the scaled pressure on that row. Liquid-liquid pressure differences, body forces and public access use $P$. Storing $P$ and recomputing $P-J$ would lose differences below the local spacing of single-precision numbers.

We test this mechanism by [disabling only the shift](variants/absolute.diff). At a stepped surface the capillary pressure can legitimately accelerate the liquid. For each wet cell sum the signed projected MAC velocities and compute the RMS of these sums across cells, accumulating in double precision. The sum has units of m/s. There is no imposed compression. Compare it with the final RMS from the pressure recurrence. A large ratio with both values tiny has little practical significance, so the study reports both the ratio and absolute values.

A different question is whether curvature and pressure balance in a stationary drop. [François et al. (2006)](https://doi.org/10.1016/j.jcp.2005.08.004) study that balance in a volume-tracking method. [Popinet (2009), §4](https://doi.org/10.1016/j.jcp.2009.04.042) explains the roles of compatible gradient operators and constant curvature, and also tests a translating drop. Here the stepped surface is free to move. Its net cell flux tests incompressibility. Even zero flux would allow a circulating current. The [separate drop tests](../../docs/ACCURACY.md#drops-and-cavities) measure motion and pressure against the Laplace law. The short-cut transformation alone gives no guarantee of drop equilibrium.

### Uniform boundary pressure

We added a control after the study to detect motion even if the net flux is small. On a horizontal pool, adding the same pressure $J$ at every free face should add $J$ to the entire pressure field and leave every velocity zero. This follows directly from the row equation above. It separates cancellation in the pressure update from curvature estimation, one of the issues in the equilibrium tests discussed by Popinet.

[The script](offsets.sh) replaces the estimated dimensionless jump by one in temporary copies, just before normal scaling. Choosing the kinematic tension parameter $\sigma=\lambda g h^2$ then gives $J=\lambda g\Delta t$. This is a manufactured boundary condition. A flat interface would have zero curvature. One arm disables only the change of variable on shortened rows. Both arms use the current distance rule. The library exposes no new boundary option.

The [Blood driver](offsets/measure.blood) advances still APIC water for one step of $\sqrt{h/g}/32$ at $g=9.81$ m/s². Cross two cell sizes (1/2048 and 0.01/16 m), three depths (4½, 8½ and 12½ cells), MIC and multigrid at $r=1$ plus the weighted solve at uniform $r=2$, zero and deliberately incorrect initial pressures, and $\lambda$ in $\{0,0.25,1,4,16\}$. Compare $(P_i-J)/(r g\Delta t)$ with the exact head in cells. Record the maximum absolute speed component on **any** adjacent face, maximum marker speed, and measured and reported RMS. All four velocity diagnostics are divided by $g\Delta t$.

## Mirrored placement

[Steffen et al. (2008), *Examination and Analysis of Implementation Choices within the Material Point Method*](https://www.sci.utah.edu/~msteffen/pubs/steffen_2008_cmes.pdf) analyse particle quadrature errors in a different material model. [Hammersley and Mauldon (1956)](https://doi.org/10.1017/S0305004100031467) give the statistical background for pairing samples. Neither establishes that a reflected cloud will improve a moving free surface. This experiment constructs an exact initial quadrature for a particular deposited field.

Let $B(t)=\max(0,1-|t|)$ be the unit hat. A grid vertex lies midway between adjacent pressure samples. A pair at $\pm r$, with $0\le r\le 1/2$ relative to that vertex, satisfies

$$
B(1/2-r)+B(1/2+r)=1.
$$

In three dimensions the product of these sums is one at each incident sample. With $q=2$ or 4 strata per axis we draw a vector of three distances for each vertex and radial stratum, then reflect the vector into the incident cells. A full interior sample receives contributions from eight vertices and $(q/2)^3$ radial strata, each with weight $1/q^3$. A blocked axis folds the hat back into the boundary sample. This argument assumes a rectangular pool and the library's trilinear scatter.

At the top we leave the vertical positions of unpaired halves and any fractional layer at their stratum midpoints. The stratum width and marker weight are clipped to the filled fraction. The midpoint rule integrates the piecewise linear hat exactly on each such interval because strata do not cross the knot at half a cell. Reflections still balance the transverse directions. The `fixed` control freezes the same vertical coordinates with otherwise independent offsets. The `ordinary` control uses independent jitter everywhere, scaled to the available stratum. The [placement tests](driver/place.blood) check public seeding for full layers. The different randomisation rules reuse seed labels but draw different numbers of values.

The [independent integral](inspect.blood) at centre $z$ is $F(D-z)$ in cell units for fill depth $D$, with

$$
F(t)=\begin{cases}
0 & t\le -1,\\
(1+t)^2/2 & -1<t<0,\\
1-(1-t)^2/2 & 0\le t<1,\\
1 & t\ge 1 .
\end{cases}
$$

The first interior basis absorbs the floor contribution. We compare against the actual deposited values at all 1,024 physical samples. In each of 64 columns we also compare the highest wet pressure against hydrostatic head. If the measured support puts this sample above the plane or more than one cell below it, we count it and keep the signed head comparison. With equal column weights the squared RMS equals squared mean bias plus spatial variance. We verify that identity for every row.

On a level plane a distance $t\in[0,1]$ above the last centre the ideal inner and outer deposits are $1-(1-t)^2/2$ and $t^2/2$. They determine $t$ from their sum. A partially filled cell can therefore look underfilled to a correction that expects one full cell. The [rejected volume variant](variants/volume.diff) uses departures from this relation to limit a correction. [Kugelstadt et al., *Implicit Density Projection for Volume Conserving Liquids*](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf) address local density error with a different projection. Deluge's bounded marker displacement does not implement that projection.

## Turning a wave

The square-tank displacement basis is $\cos(m_x\pi(x+L/2)/L)\cos(m_y\pi y/L)$. The [trial](driver/turn.blood) maps $(x,y)$ to $(y-L/2,L/2-x)$ and $(u,v)$ to $(v,-u)$. With the even index 2 on the reversed axis the (2,1) mode becomes (1,2) with unchanged sign. We verify this velocity identity separately, retain particle indices and compare positions in cell units and velocities as fractions of the initial analytic maximum. The tank depth is $L/4$, $L/2$ or $3L/4$. The amplitude is $0.005L$. One pair holds sampling fixed as the mode changes. The other rotates the entire physical initial condition.

[Ding, Shinar and Schroeder, §3](https://www.cs.ucr.edu/~shinar/papers/2019-mac-apic.pdf#page=9) analyse transfers in Fourier space. Our finite tank includes pressure, advection, boundaries and the moving marker distribution. Their transfer results cannot be read as a prediction for the complete update.

## Two simultaneous modes

### Physical reference

[Wilkening and Yu, §2.1](https://math.berkeley.edu/~wilken/papers/water2.pdf#page=4) give the nonlinear surface equations for irrotational water waves. For a finite depth $D$ we enforce even reflection at the channel ends, no normal velocity at the bottom and atmospheric pressure at the surface. The [reference solver](../../demos/waves/reference.blood) uses a cosine version of the finite-depth harmonic expansion in [Wilkening and Vasan, equations 2.5 and 2.6](https://math.berkeley.edu/~wilken/papers/afm_dno.pdf#page=6). The authors discuss conditioning. No accuracy at breaking, near overturning or for arbitrary expansions follows from our refinement tests.

Use $D=L/2$ and $k_m=m\pi/L$. The linear frequencies satisfy $\omega_m^2=g k_m\tanh(k_mD)$. Each mode starts with **zero** elevation. Its signed nominal displacement $A_m$ sets the strength and direction of the initial velocity potential

$$
\phi_m(y,z,0)=\frac{g A_m}{\omega_m}\cos(k_m y)\frac{\cosh(k_m z)}{\cosh(k_mD)},
$$

with $z$ measured from the floor. The [particle driver](driver/mixed.blood) adds the gradients in double precision and rounds once to assign marker velocities. The [reference driver](driver/nonlinear.blood) adds the corresponding surface traces. The two calculations thereafter evolve independently. Deluge receives no wavelength or pressure target.

In units of $L$ and $1/\omega_1$, set $G=g/(L\omega_1^2)$. At each Runge-Kutta stage solve for the potential coefficients using the trace $\psi$ on the actual surface. With $(u,w)$ the surface velocity and $\eta$ the elevation, the equations are

$$
\eta_t=w-u\eta_y,\qquad
\psi_t=-G\eta-\tfrac12(u^2+w^2)+w\eta_t .
$$

The reference checks mean elevation and $E=\tfrac12\langle G\eta^2+\psi\eta_t\rangle$. At zero elevation, the initial energy is $G\sum_m(A_m/L)^2/4$. Reference values use arithmetic means over midpoint collocation nodes. The maximum observed energy deviation at the sampled endpoints is $4.11\times10^{-10}$ relative. The [analysis](analysis/waves.blood) checks all four refinements for each pair and sign. It compares each with 32 nodes and 1,536 steps per fundamental. At matched sample rates, differences remained below $4.34\times10^{-10}$ in amplitude and $5.38\times10^{-9}$ cycle in phase. These differences estimate sensitivity to refinement. They are not rigorous error bounds.

### Measuring each component

For mode $m$, divide the horizontal mass moment by the signed scale $A_m$. With equal marker masses the dimensionless signal is $2D\sum_p\cos(k_m y_p)/(N A_m)$ minus its initial value. This estimates the depth integral of the cosine for a uniform liquid. The reference uses the corresponding surface Fourier coefficient, $2\langle\eta\cos(k_m y)\rangle/A_m$, with consistent units. The two observations agree in the continuum for a single-valued surface and uniform density. Particle clustering, vertical structure that varies across the width and the finite marker count can all affect the particle reading.

In component cycles $s=\omega_m t/(2\pi)$, [project](driver/probe.blood) the piecewise-linear signal $f$ over the last complete component period ending at $s_e=j\omega_m/\omega_1$ for $j=1,\dots,8$. Clip the first segment at $s_e-1$ and integrate each segment analytically. With $a=2\int f\sin(2\pi s)\,ds$ and $b=2\int f\cos(2\pi s)\,ds$, report $\sqrt{a^2+b^2}$ and $\operatorname{atan2}(b,a)/(2\pi)$. Positive phase indicates a lead. Use absolute amplitude differences and the shorter circular phase distance. Compute RMS signal differences cumulatively at shared timestamps with trapezoidal endpoint weights.

We downsample the finest reference to the particle cadence **before** projecting. Projecting each at its native cadence instead increased the maximum difference among reference amplitudes to $1.37\times10^{-5}$ because piecewise-linear interpolation has its own response. The tests cover signed phases, constant offsets, nonintegral windows, one-mode agreement with the previous implementation, initial surface rates and the small-amplitude limit.

A distorted signal can have the right first harmonic. A phase can also become unstable as the amplitude tends to zero. Retain both components, their time-domain discrepancies and the full set of eight endpoints. No nonlinear decomposition into independent travelling modes is assumed. The sign variants for modes 2 and 3 are related by spatial reflection and do not provide independent evidence.

## Timing design

[Williams (1949)](https://doi.org/10.1071/CH9490149) describes designs that balance the effect of the preceding treatment. We used the same ordering principle to reduce sensitivity to command order. Each [block](timing.sh) has eight commands, four for each solver. Begin with IDs 0, 1, 7, 2, 6, 3, 5, 4 and add the round number (0 through 7) modulo eight. The seven successive differences modulo eight are all distinct. Over eight rounds every command occupies every position once, and every ordered pair of distinct commands occurs once as consecutive commands **within** a round. A [Blood test](timing.blood) checks both properties.

Each sample starts a new process. We require the output of every repeated command to match its first output and use the paired ratio of user CPU seconds in the same round, current divided by baseline, minus one. The [reader](timing.blood) also reports the elapsed-time ratios and rejects an incorrect sequence. Each complete timing series used two blocks of 64 invocations. We kept all rounds. This fixed design cannot compensate for unrelated load, thermal changes over longer periods or effects across round boundaries. The timings are descriptive measurements on one machine.

We added a separate counter measurement after seeing large timing swings. It uses the same binaries and a shorter version of the schedule. Follow the first ordering with the fifth to interchange solvers at each position. Collect retired instructions, elapsed cycles and peak memory footprint in bytes with Darwin's `/usr/bin/time -lp`. We required identical command outputs to the timing experiment for all 16 solver and command combinations. The counters cover the whole process, including startup, diagnostics and output. Equal instruction counts need not give equal running times. The two passes are a check on the amount of work and cannot establish a speed advantage.
