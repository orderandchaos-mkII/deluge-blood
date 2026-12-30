# What improves a whirlpool, and where does it fail?

[How it works and sources](METHODS.md) · [Reproduce the study](REPRODUCE.md) · [Run record](RECORD.md) · [All comparisons](results/) · [Study inputs](PLAN.md)

**Keep the current water preset.** The experimental solver gave better velocities in every reserved rotating tank. It also made the height of some small waves less accurate. This study used a separate build of Deluge v1.2.3. Version 1.3.0 offers the full-box method through `EnclosedFlow`. The free-surface solver keeps its previous time step.

We changed when particles move, used the previous step to update their velocities, and kept pressure active in the interior when moving particles left gaps. The last part has a strong assumption. A closed box classified as full stays full. We tested the method separately in partially filled tanks.

![Median errors in two rotating tanks, with a separate comparison of long-term marker and dye motion](results/accuracy.svg)

The three plots use different scales. Lower is better. The first two show relative velocity error. The last shows distance from the expected particle position as a fraction of the long side of the tank. The dashed line uses cubic interpolation for separate passive points. Each curve shows the median at each time, so successive points can come from different runs.

## What can change in v1.2.3 today?

In a full rotating box, try the [stratified sampler](../../fluid/error.blood) before buying more resolution. Then compare two step sizes on the same grid. For a level pool driven by small waves, also test a regular lattice. The two scenes responded in opposite directions to the same amount of jitter.

These are [secondary comparisons](SETTINGS.md) on runs of the **released solver**. The four rotating flows share the same box. One wave setup means one force, width and depth. Each layout comparison uses the median over the jittered seeds for that setup. The other comparisons keep the seed fixed.

| Change | Error measured | Before | After | Lower in |
| --- | --- | ---: | ---: | ---: |
| Lattice to jitter, filled box | Particle velocity | 7.79% | 3.75% | 12 of 12 |
| Lattice to jitter, waves | Height | 1.27% | 4.37% | 0 of 12 |
| Halve the step, 24 cells, lattice | Particle velocity | 7.79% | 5.26% | 4 of 4 |
| Halve the step, 24 cells, jitter | Particle velocity | 5.93% | 3.57% | 16 of 16 |
| Refine from 24 to 40 cells, lattice | Particle velocity | 7.79% | 15.64% | 0 of 4 |
| Refine from 24 to 40 cells, jitter | Particle velocity | 5.93% | 3.53% | 16 of 16 |

The table reports medians. Starting at a step of h/4 with unit peak speed, halving the step doubles the number of particle updates. Refining from 24 to 40 cells at h/4 uses 7.72 times as many updates because it also shortens each step. These are work counts. The [complete table](results/settings.tsv) includes grid errors and the trial. At 24 cells, the trial improved in just 5 of 20 particle velocity comparisons when the step was halved. A setting that helped the release can hurt a different integrator.

### Does this hold at another resolution?

We [repeated the comparison](steps/PLAN.md) with the unmodified library, the lattice and three new jittered layouts including seed 42 from the water preset. The test uses the same jitter strength as the preset. Forces and pressure tolerances are set for the test. The single-roll lattice baseline at each width repeats a known result. The other runs extend the comparison.

| Released solver, four flows | Relative marker updates | Particle error, lattice | Particle error, jitter | Face error, jitter |
| --- | ---: | ---: | ---: | ---: |
| 32 cells, h/4 | 1× | 10.79% | 4.42% | 3.97% |
| 32 cells, h/8 | 2× | 10.37% | 2.53% | 2.23% |
| 32 cells, h/16 | 4× | 8.47% | 1.65% | 1.44% |
| 48 cells, h/4 | 5.06× | 22.19% | 2.93% | 2.65% |

Each halving on the 32-cell grid improved particle and face velocities in all 12 jittered comparisons. Moving from 32 cells at h/8 to 48 at h/4 improved both errors in only three, all with two rolls. The lattice had separate failures. The first halving increased both errors for the one-roll flow and its reversal, even as their sampled energy came closer to the target. See [all 64 runs](results/steps-rotation.csv) and [paired results](results/steps-rotation.tsv).

**Choose the setting for the quantity you care about.** With jitter, the first halving reduced particle velocity error by 42.9% within a typical pair, but drift across streamlines fell by only 0.6%. Increasing the grid from 32 to 48 at h/4 reduced this drift by 32.9%. The drift measure tells us whether markers cross from one orbit to another. It misses markers that fall behind on the right orbit.

In a [follow-up comparison](REPRODUCE.md#extra-resolutions-and-timing) of 32 cells at h/16 against 48 cells at h/4, the smaller grid had lower relative particle and grid velocity error in all 12 jittered pairs. It had lower maximum particle error in 10. The larger grid had lower streamline drift in all 12. This reuses the same observations.

Here h is the length of one cell in model units. The maximum initial speed is one. These particular time steps cannot be copied into a scene with different scales or forces. Always check the solver's step bound.

### How much time did the improvement cost?

We timed the unmodified release for **one inviscid roll with seed 42** on an M2 Max. The [timing table](results/steps-cost.tsv) pairs each setting's own errors with the median and range of four serial executions. The times include seeding and diagnostics, with no rendering.

| Setting | Elapsed seconds | Range | Particle velocity error | Streamline drift |
| --- | ---: | ---: | ---: | ---: |
| 32 cells, h/4 | 3.12 | 3.11–3.37 | 4.42% | 0.004124 |
| 32 cells, h/8 | 6.08 | 6.07–6.13 | 2.52% | 0.004103 |
| 32 cells, h/16 | 11.70 | 11.60–11.72 | 1.64% | 0.004096 |
| 48 cells, h/4 | 16.49 | 16.37–16.59 | 2.93% | 0.002784 |

In this case, the 32-cell half step used about 37% of the time of the 48-cell run and gave a more accurate velocity. The 48-cell run gave the smallest drift. Drift is the dimensionless RMS change in a [streamline label](METHODS.md#a-rotating-flow-with-a-known-answer). For actual distances travelled in error, see the [long path test](#where-do-particles-end-up).

### Does halving the step also help waves?

We doubled the number of steps in [48 standing-wave comparisons](results/steps-water.csv) with the release. The launch, force, measurement times and particles matched in each pair. Smaller steps reduced peak speed from rest in all 48 cases and reduced full-field velocity discrepancy in 46. Only **20 of 48** had lower height error against linear theory. The largest instantaneous height error across the cases increased in each force group.

| Median RMS height discrepancy, percent of intended amplitude | Original step | Half step | Lower in |
| --- | ---: | ---: | ---: |
| Gravity | 3.04% | 2.82% | 10 of 16 |
| Surface tension | 3.08% | 3.16% | 6 of 16 |
| Both | 1.84% | 2.29% | 4 of 16 |

One pair was especially close. We rescored the saved waves with a [nonlinear free-surface calculation](nonlinear/README.md). At 24 cells with both forces, seed 42 and depth 12 cells, the smaller step went from slightly worse to slightly better. The lead was under 0.00024 percentage points either way. That makes **21 of 48** improvements against this second target. The same combined-force median still worsened, from 1.84% to 2.28%.

In each of 12 setups the lattice gave a lower height discrepancy than the median of the three jittered layouts, at both step sizes. The [wave groups](results/steps-water.tsv) include a separate view of seed 42. No force group met all the [criteria](results/steps-decisions.tsv). We would test a regular lattice for these small, level waves and a stratified layout for the full vortex. Neither comparison tells us what to use for a violent splash.

## What changed at the same resolution?

We used [226 development runs](DEVELOPMENT.md) to choose one method. We recorded the [decision and thresholds](CONFIRMATION.md) before running 60 additional cases. Each case had four versions, including two partial changes. The driver follows the same number of particles for the same number of steps in each pair. It never resets their velocities to the reference. All simulation, reference and analysis code is Blood.

| Final relative velocity error, median | Cases | v1.2.3 | Trial | Cases with lower error |
| --- | ---: | ---: | ---: | ---: |
| Regular lattice, at particles | 12 | 7.79% | **1.24%** | 12 |
| Regular lattice, on grid faces | 12 | 8.00% | **1.15%** | 12 |
| Stratified jitter, at particles | 48 | 3.75% | **1.04%** | 48 |
| Stratified jitter, on grid faces | 48 | 3.32% | **0.82%** | 48 |

These are medians of errors at model time 2. The median reduction **within pairs** was 78.77% for particle velocities on the lattice and 69.06% with jitter. A ratio of medians answers a different question. The [scores](results/summary.tsv) include both approaches and the [individual pairs](results/pairs.csv) include all three alternatives.

The analytic flows vary along two axes inside a three-dimensional box. We tested a steady roll, the reversed roll, a pair of stretched rolls and a viscous roll. The two-roll flow was hardest. Median particle error fell from 9.81% to 2.83% on the lattice and from 5.25% to 2.47% with jitter. The reversal, step refinements and different layouts are related. Sixty comparisons do not amount to sixty independent physical experiments.

### Which change helped?

| Median final particle error | Released solver | Only coverage and missing velocities | Only time integration | Both |
| --- | ---: | ---: | ---: | ---: |
| Regular | 7.79% | 3.78% | 4.22% | 1.24% |
| Jittered | 3.75% | 3.75% | 1.04% | 1.04% |

Time integration alone lost two regular comparisons. On jittered layouts it accounted for nearly all the velocity gain. The original grid sometimes misidentified internal gaps as air on the lattice. The trial also interpolates missing interior face velocities. A pressure label alone cannot supply their values.

The release gathers velocity before moving the particle. Giving it the smaller error from the old and new positions lowered its baseline medians to 7.53% and 3.55%. The trial, scored only at the new position, still improved every pair. We also measured the projected field at fixed faces, including those without nearby markers. See the [sampling controls](results/sampling.tsv).

### What did not improve?

* The largest error of any one particle and the absolute error in the sampled kinetic energy ratio fell in all 60 pairs. A different trajectory measure, drift across streamlines, increased in one case. At 24 cells, seed 8209, a regular step size of h/4 and one roll, it rose from 0.005510 to 0.005517.
* In the jittered group, transverse velocity RMS rose twice and divergence RMS rose twice. The maximum pressure residual increased in 35 of 48 comparisons. The largest residual in that group rose from 3.98 × 10⁻⁸ to 5.67 × 10⁻⁸ in velocity units. The two [predefined placement checks](results/decisions.tsv) passed. Neither requires every secondary diagnostic to improve.
* Energy retention alone can hide a bad trajectory or velocity. One discarded method retained 99.9995% of the initial sampled kinetic energy with **7.78% velocity error**. The earlier 84.57% figure in the [rotating-tank report](../../docs/ACCURACY.md#rotating-tank) was the median retained marker kinetic energy across 18 runs. It is a different test group. Neither figure measures total energy in the system.

## How does kinetic energy relate to Navier–Stokes?

Navier–Stokes gives us a velocity field. Kinetic energy depends on the **squared speed** of that field. In a closed, full box of constant density with no external driving, viscosity dissipates kinetic energy. For the smooth roll and free-slip walls used here, the analytic inviscid flow conserves it. See [Ryzhik, §3.4](https://math.stanford.edu/~ryzhik/notes-256B-24.pdf#page=28) for the energy balance and [our particular solution](METHODS.md) for the boundary conditions.

We compare the mean of half the squared speed of the equal-mass marker centres to its starting value. This samples kinetic energy per unit mass. Reversing a marker at constant speed leaves that number unchanged and gives a 200% relative velocity error for that marker. A velocity field can retain the right amount of energy and still carry particles in the wrong direction.

The [energy comparison](results/energy.tsv) uses the same single roll with and without viscosity. The two remaining flow families use other initial velocities and are excluded here. Each row shows medians over 15 cases at time 2. Both settings start with the same nominal speed. Viscosity changes the target.

| Flow | Exact energy left | v1.2.3 | Trial | Marker velocity error, v1.2.3 → trial | Grid velocity error, v1.2.3 → trial |
| --- | ---: | ---: | ---: | ---: | ---: |
| Euler · no viscosity | 100.00% | 93.58% | 98.53% | 3.57% → 0.85% | 3.18% → 0.57% |
| Navier–Stokes · viscosity 1/256 | 73.46% | 70.53% | 74.35% | 2.63% → 1.29% | 2.29% → 1.39% |

The target energy ratio for this viscous roll is $\exp(-\pi^2 t/64)$. At time 2, the trial overshot that target in the median. The trial had smaller absolute energy error in all 15 pairs. [The analysis](analysis/energy.blood) retains all four observation times. The **Energy** section of the [offline guide](guide/index.html.in) lets you change the viscosity and time and reverse one example velocity. This is a further breakdown of existing observations. The time samples and layouts share inputs.

## Does the improvement survive motion in three dimensions?

We tested [a Taylor–Green vortex in a cube](cube/PLAN.md). It starts with zero vertical speed. Pressure generates vertical motion. A separate double-precision Fourier calculation predicts the field without using Deluge. We gave the release the better of two successive projections against each reference snapshot. This matters because the methods report the projected grid at different stages of the particle move.

| Cells per side | All velocity, v1.2.3 | All velocity, trial | Vertical, v1.2.3 | Vertical, trial |
| ---: | ---: | ---: | ---: | ---: |
| 16 | 2.086% | 1.729% | 5.972% | 5.851% |
| 24 | 1.011% | 0.719% | 2.683% | 2.457% |
| 32 | 0.628% | 0.392% | 1.565% | 1.349% |
| 48 | 0.337% | 0.169% | 0.757% | 0.582% |

Numbers are medians over three layouts at time 0.25. The [two snapshots of each of 12 runs per method](results/cube-pairs.csv) gave 24 comparisons. All 24 had lower total and vertical relative error and lower maximum absolute face error. The [median paired reductions](results/cube-summary.tsv) were 28.3%, 8.4% and 31.4% respectively. The release's later projection did better every time. These short, smooth, inviscid runs do not establish accuracy through vortex breakdown or turbulence.

We then [allowed the release any linear blend between the two snapshots](cube/BLEND.md). We used the reference answer itself to pick the best fraction for each field and time. In [all 48 optimizations](results/blend-pairs.csv), the best fraction was 1, the later snapshot. This leaves the [two relative error comparisons](results/blend-summary.tsv) unchanged. This control only covers that one interval and linear interpolation.

## Where do particles end up?

We tracked [1,009 persistent markers per run](paths/PLAN.md) against an independent integration of the exact one-roll field. Near the centre one orbit takes about two model time units. Particles near a wall take longer. The entries below are medians across nine layouts and resolutions, expressed as RMS distance in percent of tank width.

| What moves | Time 2 | Time 8 |
| --- | ---: | ---: |
| Released markers | 7.78% | 56.37% |
| Trial markers | 1.76% | 13.28% |
| Trial with position correction removed | 0.63% | 4.89% |
| Separate passive points, linear | 0.59% | 3.28% |
| Separate passive points, cubic | 0.41% | 3.31% |

At time 8 the trial's median particle velocity error was only 0.73%. One tracked marker missed its destination by 87.72% of tank width on the 48-cell lattice. A velocity measured at the particle's current position cannot tell us whether it belongs there.

[Turning off position correction](paths/CONTROL.md) improved tracking and worsened velocity error in all nine runs at time 8. Instead, we tried [separate passive points](paths/dye/PLAN.md) for a material detail such as dye. They sample the evolving numerical field without affecting the solver. Every saved solver quantity remained identical. Both interpolants improved RMS and worst tracking errors in all nine long runs relative to the trial's own markers. Cubic beat linear on RMS in seven cases. Linear had the slightly better group median and a smaller stencil. These trackers assume a flooded slip box. They do not yet handle a breaking surface.

The [full paths](results/paths.csv) and [summaries](results/paths-summary.tsv) include the same interpolants on an exact sampled velocity grid. Even with those ideal samples, linear interpolation alone with the tracer time integrator gave 0.944% median RMS position error by time 8. Cubic gave 0.028%. Errors on the simulated field are larger.

## Why leave the water preset alone?

We ran [36 matched standing-wave cases](waves/PLAN.md) with air above the water. Each method had two opposite launches and a separate start from rest in each case. The reference is small-amplitude inviscid wave theory. The physical wave can have nonlinear corrections. This tests one period and a small range of depths, grids and layouts.

| RMS height discrepancy in percent of intended amplitude | v1.2.3 median | Trial median | Lower error |
| --- | ---: | ---: | ---: |
| Gravity | 3.40% | 3.28% | 8 of 12 |
| Surface tension | 3.53% | 3.43% | 5 of 12 |
| Both | **2.23%** | 2.52% | 6 of 12 |

![Signed changes in all 36 wave height errors, grouped by force and particle placement](results/waves.svg)

With gravity alone the trial did worse on all four lattices and better on all eight jittered layouts. With surface tension, switching the placement could reverse the result even at the same resolution and depth. The two seeds are too few to estimate how often a random placement would help.

The full particle velocity field at nominal times and peak speed from rest improved in all 36 cases. Median peak speed from rest fell from 1.35 to 1.28 mm/s. Height error improved in only 19 cases. The worst instantaneous height error rose in 20. The combined-force median failed our [predeclared test](results/wave-decisions.tsv). See the [individual cases](results/wave-pairs.csv) and [force, placement and depth groups](results/wave-summary.tsv).

The [nonlinear calculation](nonlinear/README.md) changed none of these 36 height or velocity-moment rankings. Against that target the median height error for waves with both forces rose from 2.22% to 2.52%. The extra terms in the wave equation do not explain away the loss.

We then separated the height that reverses with launch direction from motion shared by both signs. Across all 36 pairs, the reversing height response improved in 14. With both forces it improved in only two. Recomputing the position correction on the [full physical time interval](waves/CLOCK.md) reduced the combined median to 2.35%. That [control](results/clock-summary.tsv) failed to recover the original accuracy.

The [velocity timing check](waves/SAMPLING.md) changed how we read the velocity result. For the reversing velocity signal over the middle 56 observations, the trial beat the nominal release in 28 of 36 cases. Interpolating the release signal half a solver step later reduced that count to **8 of 36**. Its median error went from 2.00% to 1.66%. The trial at its own timestamp had 1.72% median error. This diagnostic uses the modal signal only. It cannot retime the full particle field. No observation shift changes the height comparison.

## Cost and scope

A fixed-step history of three velocities and nine affine coefficients adds **48 bytes per marker**, plus a previous occupancy mask and scratch space for unsupported faces. At 4,194,304 particles the history alone takes 192 MiB. The [paired timings](results/runtime.tsv) on an Apple M2 Max with 32 GiB RAM include the same measurement work. All 16 paired elapsed times were lower for the trial, with median savings of 2.3% to 9.7% by layout and resolution. This was a serial CPU test of a research build on one machine.

The [refinement series](results/refinement.csv) compares one steady roll at h/4 with a regular lattice and one jittered seed, 93871. The two largest grids were run after selection with the unmodified release as baseline. Each value is the final relative particle velocity error for one run.

| Cells along long side | Markers | Lattice, release | Lattice, trial | Jitter, release | Jitter, trial |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 16 | 8,192 | 8.759% | 2.275% | 9.106% | 2.168% |
| 32 | 65,536 | 11.127% | 0.505% | 4.421% | 0.448% |
| 48 | 221,184 | 22.354% | 0.288% | 2.933% | 0.186% |
| 64 | 524,288 | 22.231% | 0.251% | 2.196% | 0.102% |
| 80 | 1,024,000 | 25.639% | 0.243% | 1.755% | 0.065% |
| 96 | 1,769,472 | 28.002% | 0.260% | 1.462% | 0.046% |

The trial kept improving on this jittered sequence. Its regular-layout error rose slightly from 80 to 96, and sampled kinetic energy at 96 ended 0.257% above its initial value. The original solver missed up to 12,222 of 221,184 pressure cells on that lattice. The trial maintained coverage by construction. [Peak process memory](results/observations/rss.tsv), including instrumentation, was about 170–171 MiB for the release and 252 MiB for the trial at 96.

These results apply to fixed-step APIC with stable marker indices and stationary walls. The history needs explicit rules for restarts, variable steps, injection, deletion and reseeding. The interface rule still needs tests of opening air gaps and thin sheets. No general order of convergence, real-world validation or superiority to a published solver follows from these comparisons.

For closed tanks, the next implementation candidate is an explicit opt-in that carries history through checkpoints and handles invalidation. For a free surface, first align the observation times and retain signed height and velocity checks. For material details in closed flows, keep separate passive points available for comparison with solver markers.
