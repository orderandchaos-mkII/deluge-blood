# What changes at the waterline?

[Main study](../README.md) · [Original plan](PLAN.md) · [Follow-up on tolerances](THRESHOLDS.md) · [Code](probe.blood) · [Following the wave](CROSSING.md) · [Results](results/) · [Reproduction](../REPRODUCE.md#public-api-addendum)

**Marker position mattered much more when the waterline passed through a pressure centre.** When the surface was on a cell boundary, all 128 comparisons on eight fresh seeds stayed within one percentage point of the regular lattice. Half a cell higher, 101 of 128 exceeded that difference. Tightening the pressure solve accounted for a large part of one discrepancy. Even the tighter solve left several substantial errors.

**That first response is a poor guide to the later motion in some cases.** At the extreme 8.97% initial response below, the [displacement error over the first quarter period](CROSSING.md) was just 0.0492% RMS. At a different wavelength, substantial error remained through the end of the same fraction of a period.

This is a separate public-API test of [Deluge v1.2.3](https://github.com/orderandchaos-mkII/deluge-blood/tree/a8f4591673dee9df46d514628acce81c1624a735). The [client](main.blood) uses the public `Solver.step`, `pressure_cells()` and `velocity`. It adds no solver source, applies no patches and reads no private pressure jumps.

## First response on the same grid plane

We moved the same set of markers in opposite directions to form a small cosine-shaped wave, starting with zero velocity. We also ran the unperturbed sample. We measured the downward component of the first grid velocity that follows the wave shape. Subtracting the opposite launch and dividing by two removes any part common to both signs. Dividing by the velocity predicted by inviscid linear theory gives a **gain**. A gain of 1 means the projected response has the ideal magnitude and direction for that step.

Four regular, full-layer capillary controls overlapped the [original measurements](../impulse/README.md). The largest absolute difference in gain was below $2\times10^{-15}$ on the test machine. The preselected tolerance was $10^{-5}$. In the 32-cell, fifth-mode test at $A/h=1/32$, the face gain was **44.47%** on the regular lattice and the median over the eight new seeds was **44.45%**. The 46.22% in the main study is the **pressure jump**. Projection accounts for the difference between the two quantities.

The [pooled table](results/pooled.tsv) compares each of the eight stratified samples with a matched regular lattice. A gap of five points means the two measured gains differ by 0.05. Even perfect agreement between layouts can leave both far from unity.

| Waterline | Mode | Pairs | Gap over 1 point | Gap over 5 points | Pressure cell set changed between signs |
| --- | ---: | ---: | ---: | ---: | ---: |
| Cell boundary | 1 | 64 | 0 | 0 | 0 |
| Cell boundary | 5 | 64 | 0 | 0 | 0 |
| Half a cell higher | 1 | 64 | 64 | 58 | 64 |
| Half a cell higher | 5 | 64 | 37 | 0 | 64 |

Each row covers two resolutions, two amplitudes, two liquids and eight seeds. We kept the preset seed 42 separate. The [32 group summaries](results/groups.tsv) give the range, median, median absolute gap, counts, lattice and seed 42. Signs at partial fill changed which pressure centres were active above the measurement plane even though every marker stayed within its starting cell before the step. This coincidence does not isolate a cause. Depth, the number of markers and the position of the free surface relative to the grid all change together. The nominal depth and the plane height both enter the reference solution.

## One very weak wave

The largest gaps prompted a [second experiment](THRESHOLDS.md). Take the 48-cell tank, 24½ cells of water, first mode, displacement $h/32$ and a timestep near 28.12 µs. The ideal velocity on the plane is just **0.870 µm/s**. The following entries are percentages of that reference. Only the solver tolerances change along a row.

| Placement | Preset tolerances | Tighter relative | Tighter absolute | Both tighter |
| --- | ---: | ---: | ---: | ---: |
| Regular lattice | 8.97% | 8.97% | 100.06% | 99.83% |
| Water seed 42 | 92.83% | 92.83% | 118.05% | 110.17% |
| Seed 29312923 | 100.97% | 100.97% | 124.87% | 116.15% |

The lattice result is extreme. For seed 42 the default absolute error was 7.17 points. With both tolerances tighter it grew to 10.17 points. The reference assumes a smooth displaced surface. A discrete sample and a finite step can give a different response even with a highly accurate linear solve.

The [multigrid pressure solver](../../../fluid/pressure.blood) compares its RMS residual to $\max(\epsilon_{\rm abs},\epsilon_{\rm rel}r_0)$, where $r_0$ is the initial RMS residual. The defaults are $10^{-6}$ m/s and 0.001 respectively. In every water run the absolute default was larger than the relative default times $r_0$. Lowering only the relative tolerance therefore left the stopping threshold unchanged. The residual and the measured face velocity have the same units. A small residual places no direct bound of the same size on the error of this wave.

We repeated all 160 water triplets, including the lattice and seed 42, with the relative tolerance at $10^{-7}$, the absolute at $10^{-11}$ m/s or both changes together. We held the iteration limit at 60. [Viscosity](../../../fluid/viscosity.blood) used the explicit component update in every water run, so the changed tolerances affected only the pressure solve. No water run needed more than 19 pressure iterations.

| Tighter tolerance | Closer to ideal | Equal error | Farther | Gain moved over 1 point | Gain moved over 5 points |
| --- | ---: | ---: | ---: | ---: | ---: |
| Relative | 0 | 160 | 0 | 0 | 0 |
| Absolute | 127 | 0 | 33 | 57 | 50 |
| Both | 133 | 0 | 27 | 60 | 51 |

Here the error is $|G-1|$ and the movement is $|G_{\rm trial}-G_{\rm preset}|$. The [paired comparison](results/sensitivity.tsv) separates the modes, waterlines and layouts. Of the 51 cases with a movement above five points when tightening both, 44 became closer and seven became farther from unity. On the 32 half-layer, first-mode comparisons with new seeds and water, the median absolute difference from the matched lattice fell from **45.52 to 6.35 points**. Nineteen pairs still differed by over five points. At the aligned waterline, the fifth-mode median absolute error from unity on the same seed set changed only from **41.17 to 41.10 points**. Greater precision cannot recover all of the missing short-wave response.

A user studying very weak motion can repeat a case with tighter **absolute and relative** tolerances and compare the relevant projected velocity, displacement or period. Check the iteration count and residual too. This follows the general practice of tracking the quantity of interest alongside solver convergence in [NASA's iterative convergence guide](https://www.grc.nasa.gov/www/wind/valid/tutorial/iterconv.html). The [PETSc discussion of residual tolerances](https://petsc.org/release/manualpages/KSP/KSPSetTolerances/) explains the distinction between a residual and solution error. Deluge uses its own solver. Neither source supplies thresholds for these tests.

## Method

The tank length is $L=10$ mm and the width is $L/4$. The longitudinal grid size is $n=32$ or 48, the spacing $h=L/n$, the depth $D=nh/2$ or $(n+1)h/2$, and the measurement height $z_f=nh/2$. Use $k=j\pi/L$ with $j=1$ or 5. In the tension-only control use zero gravity, zero viscosity and the tight settings from the [pressure study](../impulse/PLAN.md). For water use `Options.water()` with its original seeding at 42. For the other layouts replace only seeding. Seed 0 identifies the regular control. The other eight seeds use the preset jitter of 0.72. For all trials $\sigma=\gamma/\rho=0.0000728$ m³/s² and $\Delta t=0.2$ times the public step bound at zero speed and CFL 0.75.

At each sign $b=1,-1,0$, with $A/h=1/32$ or $1/16$, apply the first-order potential displacement

$$
(y',z')=(y,z)+\frac{b A}{\sinh(kD)}\left(-\sin(ky)\cosh(kz),\ \cos(ky)\sinh(kz)\right).
$$

Linear potential flow gives vertical motion proportional to $\sinh(kz)$ and squared frequency $(gk+\sigma k^3)\tanh(kD)$. See [Bush, *Water Waves*, equations 19.2 to 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf). Differentiating the standing-wave displacement twice at a crest, scaling by the height factor and taking the first term in time gives the downward amplitude

$$
V=\Delta t\,A(gk+\sigma k^3)\frac{\sinh(k z_f)}{\cosh(kD)}.
$$

For each sign, project the vertical face velocity $w$ onto $\cos(ky)$ at the $N=n^2/4$ faces of that horizontal plane. With $y$ sampled at the longitudinal cell centres, set $P_b=-2\sum w_b\cos(ky)/(NV)$, $G=(P_{+}-P_{-})/2$ and $E=(P_{+}+P_{-})/2$. The sign-symmetric response $E$ can differ from $P_0$, particularly if the signs activate different pressure centres. All pressure cells immediately below the plane were present. The client checks the identities of the cells above it with a mask.

### Data and limits

* [Planned observations](results/cases.tsv.gz) contain 320 triplets. [Tolerance controls](results/controls.tsv.gz) add 480. The [planned groups](results/groups.tsv) and [precision controls](results/settings.tsv) describe sensitivity to placement. Each row in the raw tables reports one positive, negative and zero launch. Their SHA-256 hashes cover the decompressed files.
* `plus`, `minus`, `zero`, `odd` and `even` give $P_+$, $P_-$, $P_0$, $G$ and $E$. `reference` and `peak` use m/s. `peak`, `max_iterations` and `residual` take separate maxima over all three launches. The three `upper_` counts describe pressure rows above the plane. `changed` counts the symmetric difference of the positive and negative sets. `difference` is the signed gain minus the corresponding lattice gain. `over_01` and `over_05` use strict absolute thresholds.
* The same sample appears in many settings. Counts describe this matrix. They cannot estimate the probability of a failure. The two amplitudes, one plane and one step do not test long-term stability, accuracy in a particular rendered scene or agreement with laboratory measurements. The findings leave the preset unchanged.
