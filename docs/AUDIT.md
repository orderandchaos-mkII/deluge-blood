# Deluge and Optics 1.1 review

This report describes [v1.1.0](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.1.0). The [free-surface follow-up](FREE_SURFACE.md) compares that release with the updated solver.

This review starts from [v1.0.1](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.0.1). It compares the implementation with its references, records failures found during the review and gives reproducible limits on the resulting claims. All numerical methods, including the benchmark reductions, are written in Blood.

[Column experiment](#collapsing-column-experiment) · [Pool and waves](#level-pool-and-standing-waves) · [Free drops](#free-drops) · [Motion and materials](#motion-and-materials) · [Reconstruction and optics](#reconstruction-and-optics) · [Performance](#performance-measurements) · [Software and hardware](#software-and-hardware-checks)

The [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Measurements.zip) includes the time histories, station comparisons, seed trials, standing waves, drop experiments, elevator timing records and performance logs. Use [one command](../demos/README.md#reproduce-the-measurements) to repeat the numerical measurements on a fresh checkout. The [elevator](../demos/README.md#elevator) has its own logging and render pipeline.

## Findings

- **Use stratified markers for the collapsing column.** In the [48 inviscid runs](#inviscid-control-settings), this choice had the largest mean effect on late height in each group. Its effect on arrival times varied. The water preset uses stratified placement.
- **Check the interface as well as the average.** The [spherical drops](#pressure-and-motion) regained the correct pressure sign in all 24 trials. One [cylindrical cavity](#signed-pressure-in-cylinders-and-cavities) had a mean pressure error below 0.04% and a local error of 18.1%.
- **Refine time and space separately.** A [gravity wave](#local-wave-speeds) had a period error of only −0.14% while its fastest marker reached 3.13 times the reference speed. Reducing the maximum step by a factor of four brought the peak down to 1.45.
- **Supply motion vectors where they are reliable.** On the [moving image](#temporal-reconstruction), adding temporal history to the spatial filter reduced linear colour error by 25.6% and frame-to-frame error by 56.3%, both measured as mean squares. The test uses known pixel motion.

## What changed

| What the check exposed | Correction | Reproduction |
| --- | --- | --- |
| A converged pressure residual could coexist with an error of about 0.0028 m/s in the sum of face velocities. A flat surface developed a current at rest. | Apply the same conductance and capillary jump when assembling the equations and correcting the staggered velocities. Reflect the filtered occupancy at solid walls. | [Pressure tests](../fluid/pressure_tests.blood) independently difference the projected faces. The flat test requires speed below 10⁻⁷ m/s. |
| With gravity and the ghost surface enabled, a level pool developed currents even at a very small algebraic residual. | Use marker volume for subcell distances in each direction, retain pressure unknowns for thin sheets and continue the pressure impulse one face into air. | [Level pool and standing waves](#level-pool-and-standing-waves) |
| In a thin-film check during development, integrating a two-cell layer like a deep pool put each face 0.375 cells from the sample. The exact distance was 0.5. | Integrate each side from the shared face. For an isolated single layer divide the estimated thickness equally. | [Thickness, translation and reflected hemisphere tests](../fluid/curvature_tests.blood) |
| The pressure at the centre of a spherical drop had the wrong sign in 24 out of 24 trials with 1.0.1. | Estimate curvature from the filtered marker volume, project normal differences onto the tangent plane and transfer the pressure jump to the estimated surface. | [Free drops](#free-drops) measure the jump, spurious currents and quadrupole period. |
| The variable-density solve reported zero sealed compartments for two closed tanks. | Derive connectivity and null modes from the weighted pressure graph, including open outlets. Remove incompatible mean flux in each closed component and report it. | [Disconnected, open and isolated cells](../fluid/pressure_tests.blood), [six outlet orientations](../fluid/boundary_tests.blood) |
| An inset at each outer wall moved resting markers and could trap a slow marker just inside an outlet. | Leave legal positions alone. Keep the small visual clearance for the elevator scene in the [demo](../demos/elevator/main.blood). | [Wall and outlet tests](../fluid/boundary_tests.blood) |
| A drain removed fluid that was still inside the domain. | Treat the inner guard as zero-pressure air on open faces. Keep prescribed fluxes and remove a marker only after it crosses. | [Boundary tests](../fluid/boundary_tests.blood) |
| The time-step bound rounded a requested 1/512 cell up to 0.01. An observed step could accept invalid live options. | Honour smaller positive bounds. Validate options, clock progress and scaled coefficients before checked updates. | [Scheduling, telemetry and rejection tests](../fluid/domain_tests.blood) demonstrate four substeps at 1/512 cell in both execution paths. |
| Midpoint advection left out residual velocity at the first stage. Its upper guard stopped before the outlet. | Carry the same subgrid drift in both stages. Sample either inner guard up to half a cell beyond the domain. | [A shear with known drift and a circular orbit](../fluid/physics_tests.blood), [mirrored outlet paths](../fluid/boundary_tests.blood) |
| An X-first collision test could miss a solid or hit an unvisited voxel on a diagonal. | Visit crossed planes in travel order. At a tie, check faces, reachable edges and then the corner. | [Corner checks](../fluid/boundary_tests.blood) use an independent subset calculation for 128 solid masks × 8 directions × 27 timing schedules. |
| Twelve one-twelfth steps emitted zero markers where the integrated flux required four. Unchecked source sizes could overflow. | Accumulate fractional flow in double precision. Validate grid strides, reservations, boundary indices, speed and elapsed time before a checked update. | [Fractional flow and failed updates](../fluid/boundary_tests.blood), [grid validation](../fluid/domain_tests.blood) |
| Changing the number of markers changed the represented fluid volume. Multi-phase insertion could misalign tags. | Split and merge relative volumes within a phase. Carry the associated velocity, position, colour and affine state. Use volume for reconstruction and density times volume for momentum. | [Repeated reseeding and restart](../fluid/reseed_tests.blood), [weighted transfer](../fluid/concurrency_tests.blood) |
| Shuffling a large input changed the parallel deposit relative to a serial pass over that same input. | Give workers disjoint output layers and preserve input order for every contribution, including across slab boundaries. | [Parallel comparisons](../fluid/concurrency_tests.blood) |
| Hydrostatic force on a submerged voxel sphere was about 27% too high. | Extrapolate pressure from the liquid cell centre to the contact face when a same-density sample exists. Integrate rotation using world angular momentum. | [Body tests](../fluid/body_tests.blood) require buoyancy within 0.1% of the displaced **voxel** volume at 650 and 1,000 kg/m³. |
| Duplicate surface vertices, face-diagonal ambiguity and concave OBJ faces could leave holes or change occupancy. | Cache shared intersections, use oriented triangles and half-open crossing rules, and triangulate simple concave faces. | [Mesh tests](../fluid/mesh_tests.blood) |
| A camera-plane spray sweep could exceed the 32-bit tile index. A changed isovalue could leave the old surface index in use. | Compute the footprint in 64 bits and combine tiles before allocating references. Validate volume metadata and provide a checked rebuild for edited scalar fields. | [Spray stress tests](../render/geometry_tests.blood) exercise 18,000 beads spanning 4.5 billion tile references and compare nearest hits on a separate odd frame. [Field tests](../render/volume_tests.blood) check serial and parallel rebuilds. |
| Odd-width packets, strict ray limits, shared edges and glass exits could disagree with scalar traces. | Use the same visibility and tie rules, intersect both sides of closed dielectrics and process the final partial packet. | [Geometry](../render/geometry_tests.blood), [volume](../render/volume_tests.blood), [integrated optics](../render/v10_tests.blood) |
| Rough refraction or a strongly smoothed normal could send a ray into the wrong medium. | Sample visible GGX normals and check reflection and transmission against the geometric normal. | [Interface tests](../render/interface_tests.blood) cover 400,000 liquid exits, trilinear gradients and both sides of a mesh. |
| Caustic energy ignored some blockers and receiver properties. The two liquids could render with one colour. | Trace finite light paths through scene blockers, use diffuse irradiance divided by π, and integrate spatial absorption along each liquid segment. | [Caustics](../render/caustics_tests.blood), [sampled lights](../render/floor_light_tests.blood), [pigment](../render/pigment_tests.blood) |
| A pale patch appeared inside the left surge 5.83 seconds into the shot. A fill light crossed the liquid 42 cm in front of the doors. | Remove the intersecting light in both lobbies. Retain the overhead sources and the original simulation. | [Lobby tests](../demos/elevator/lobby_tests.blood) compare the first surface reached by camera and secondary rays along 104 paths in each set. |
| Preview edges showed repeating diagonal noise. A seed of 2,147,483,646 could leave the first pixel with no jitter at all. | Start camera and photon streams from a nonlinear permutation of the index and seed. Keep the sample coordinate strictly below one. | [Sampling tests](../render/sampling_tests.blood) track adjacent offsets along both axes and exercise the limits of the generator. |
| Adaptive exposures used the wrong variance for a pixel mean. The previous filter had no temporal history. | Record the actual sample count, estimate the variance of the mean and add opt-in motion reprojection with rejection and clamping. | [Noise, edges and disocclusion](../render/denoise_tests.blood) |
| Interpolation lost small coordinates at an exact endpoint. Spray never sampled the last partial stride. | Return the recorded endpoint exactly, check invalid drop and coating data and include the final partial group in the sampling lattice. | [Frame endpoints, spray and atlas checks](../fluid/interpolate_tests.blood), [short particle lists and fast panel crossings](../fluid/wet_tests.blood) |
| Corrupt state could partially replace a live solver. The optional SDK could silently truncate the returned marker array. | Validate field sizes, indices, values and checksum before committing state. Report the output capacity required by the stateful ABI. | [Restart validation](../fluid/checkpoint_tests.blood), [frozen v1.0.1 samples](../fluid/legacy_tests.blood), [ABI tests](../extras/cabi/cabi_tests.blood) |
| In the terminal, Space could activate Play and a rapid material change followed by export saved the old frame. | Give the studio shortcuts priority and extract the mesh from the field used for the current image. | [Viewer controls, batched inputs and export state](../demos/viewer/viewer_tests.blood) |
| The browser export stopped at shader creation. Some GPU blocks were misclassified or raced. | Embed the captured field, dispatch the shader and display the texture. Classify all eight corners and reduce flags atomically. | [GPU tests](../extras/gpu/gpu_tests.blood), [preview exporter](../demos/preview/main.blood) |

## Collapsing-column experiment

[Martin and Moyce, 1952, Tables 2 and 6](https://doi.org/10.1098/rsta.1952.0006) give the front and height histories. The [FieldCraft reduction](https://tangency-labs.github.io/fieldcraft/oracle.html) compares two travel intervals, height at τ = 2 and the **fall** between τ = 1 and 2. An earlier comparison only reported the two heights separately. Retaining both heights makes the source of a discrepancy easier to see.

The column is 57.15 mm long and twice as high. The 3D domain spans eight slip cells, so its physical width changes with resolution. With `a` denoting the base length, τ is time divided by √(a/g) and T = √2 τ. The front statistic is the most advanced marker plus a quarter cell, divided by a. Linear interpolation locates the first crossing at each station. Both intervals start at Z = 1.44. Height H is the average upper envelope in the first layer along the back wall, with the same quarter-cell correction, divided by 2a. The CSV also records a bulk-front statistic and mass depth. The primary measures stay fixed throughout the comparison.

The **water** runs use [`Options.water()`](../fluid/error.blood) unchanged for APIC. The FLIP runs override just the transfer with 98% FLIP and 2% PIC. The **inviscid** control retains the 1.0 benchmark’s regular seeding, Euler transport, contact restitution, tighter MIC solve, zero viscosity and zero surface tension. Several parameters change together, so the comparison cannot isolate a single cause. All runs use the same station code.

| Model | Transfer | Cells per a | ΔT to 3.00 | ΔT to 4.11 | H(1) | H(2) | H(1) − H(2) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Experiment | | | 1.320 | 2.140 | 0.806 | 0.500 | 0.306 |
| Water | APIC | 12 | 1.370048 | 2.177089 | 0.804119 | 0.497484 | 0.306635 |
| Water | APIC | 24 | 1.471395 | 2.287740 | 0.801422 | 0.496109 | 0.305313 |
| Water | APIC | 48 | 1.440118 | 2.203538 | 0.801779 | 0.496761 | 0.305019 |
| Water | FLIP | 12 | 1.366467 | 2.190629 | 0.804153 | 0.497701 | 0.306452 |
| Water | FLIP | 24 | 1.437422 | 2.263579 | 0.801509 | 0.496288 | 0.305221 |
| Water | FLIP | 48 | 1.451210 | 2.232831 | 0.801876 | 0.496904 | 0.304972 |
| Inviscid | APIC | 12 | 1.297718 | 2.058614 | 0.800481 | 0.488078 | 0.312403 |
| Inviscid | APIC | 24 | 1.377391 | 2.138137 | 0.800114 | 0.473164 | 0.326950 |
| Inviscid | APIC | 48 | 1.385163 | 2.137123 | 0.801044 | 0.467023 | 0.334021 |
| Inviscid | FLIP | 12 | 1.276374 | 2.031545 | 0.800694 | 0.485029 | 0.315665 |
| Inviscid | FLIP | 24 | 1.346578 | 2.112539 | 0.800085 | 0.473370 | 0.326715 |
| Inviscid | FLIP | 48 | 1.391468 | 2.144732 | 0.800922 | 0.467232 | 0.333690 |

The [printed means in Table 2](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf#page=7) for the 2¼-inch base give T = 1.19, 2.51 and 3.33. Subtraction cancels the common timing offset. [Table 6](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf#page=10) gives H = 0.50 at τ = 2. Interpolation between the printed rounded means around τ = 1 gives about 0.807. The checks use FieldCraft’s 0.806 and 0.306 for consistency with that comparison. The authors used the heater current as the time origin and observed motion by τ = 0.16. Computed values are rounded after reduction. Extra digits aid reproduction.

- **Water** meets the comparison bands of 16% and 14% for the two travel intervals and 5% for H(2) and the fall. The largest time errors are +11.47% on the shorter interval and +6.90% on the longer one, both with APIC at 24 cells per base length. The largest absolute discrepancies in H(2) and the fall are 0.78% and 0.34% respectively. The runner also checks H(1) within 5%.
- **Inviscid** misses the 5% height and fall bands at both 24 and 48 cells. At 48 cells APIC gives H(2) 6.60% low and a fall 9.16% high. Its longer travel interval is within 0.14%. The original four quantities have a separate 8% regression ceiling in the control. A passing control check permits these known discrepancies.
- **Interpretation** depends on the front detector, the time origin and the changing physical span. The shorter interval error increases with refinement for water with FLIP. APIC has its largest water error at 24 cells for both intervals. The bands specify acceptance for this case. They provide no estimate of experimental uncertainty. Constant marker count alone says nothing about local compression.

The [Blood verifier](../demos/dam_break/verify.blood) compares clock, tick, positions, velocities, pressure and solve diagnostics at **121 samples per case** and compares the complete final checkpoint. It also checks nominal volume, energy, pressure convergence at sample times and both forward and backward expressions for station interpolation. Serial and pooled results agreed in these runs on Apple M2 Max with Blood 0.0.22 at `--opt 3`.

```sh
mkdir -p .work
tools/blood build dam.main --opt 3 -o .work/measure
.work/measure verify full
```

### Station-by-station comparison

The [extended comparison](../demos/dam_break/compare.blood) uses every reported mean for the 2¼-inch base inside the channel and sampling window. We stop at τ = 2.70, before wall contact in these runs. Table 2 supplies 16 front positions up to Z = 5.00. Subtract the time at Z = 1.44 from each series. That station has zero difference by construction. We separate the **two earlier** stations from the **thirteen later** stations. For Table 6, interpolate the simulated height at the **twelve** published nonzero times through τ = 2.70. No fitted time shift or smoothing is applied. These diagnostic readings overlap the benchmark and carry no separate pass threshold.

[![Signed timing and column-height differences at 48 cells per base length. Both transfer methods show a large early timing difference, and the inviscid model consistently underestimates height.](column.svg)](column.svg)

At 48 cells per base length the **inviscid control gives smaller mean absolute timing errors** after Z = 1.44. The **water preset gives smaller height errors**. The table reports dimensionless absolute differences from the printed means. Height errors are fractions of the initial column height.

| Model | Transfer | Mean before 1.44 | Mean after 1.44 | Maximum after 1.44 | Mean height error | Maximum height error |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Water | APIC | 0.1369 | 0.0955 | 0.1455 | 0.0108 | 0.0210 |
| Water | FLIP | 0.1367 | 0.1048 | 0.1663 | 0.0107 | 0.0208 |
| Inviscid | APIC | 0.1821 | 0.0625 | 0.1406 | 0.0246 | 0.0437 |
| Inviscid | FLIP | 0.1888 | 0.0655 | 0.1315 | 0.0249 | 0.0434 |

For water with APIC the simulated interval from 1.11 to 1.44 is 0.522 against 0.780 measured. By Z = 3.89 the front is late by 0.135 relative to the 1.44 station. By Z = 5.00 it is early by 0.039. Agreement at a single station can mask errors of opposite sign. The 1.11 and 5.00 means each come from only three reported trials. The experiment also had a diaphragm and a different downstream channel.

```sh
.work/measure compare 48 .work/column.svg > .work/stations.csv 2> .work/errors.csv
```

### Inviscid control settings

To investigate the height error, the [inviscid comparison](../demos/dam_break/factors.blood) varies three choices independently. In each group of eight, keep the same transfer, grid, eight-cell span, slip walls, restitution, MIC preconditioner, stopping tolerances, zero viscosity and zero surface tension. Try every combination of the following.

- Use a regular lattice or stratified placement with seed 42 and jitter 0.72.
- Advect by Euler or midpoint.
- Set air pressure at the adjacent cell centre or use the directional ghost surface.

All runs use the same displacement limit and sample times. The actual substep counts can differ. To isolate the simplest change, the first two numerical columns compare the original control with the same run changing only placement. Each of the next three columns is a mean paired difference in H(2). For example, the placement effect is the average of stratified minus regular height for the four combinations of advection and boundary treatment. These are fractions of the original height.

| Transfer | Cells | Original H(2) | Placement only | Stratified − regular | Midpoint − Euler | Ghost − centre |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| APIC | 12 | 0.4881 | 0.4998 | +0.01659 | +0.00257 | -0.00871 |
| FLIP | 12 | 0.4850 | 0.4972 | +0.01594 | +0.00144 | -0.00637 |
| APIC | 24 | 0.4732 | 0.4969 | +0.02093 | +0.00112 | -0.00033 |
| FLIP | 24 | 0.4734 | 0.4953 | +0.02284 | +0.00086 | -0.00221 |
| APIC | 48 | 0.4670 | 0.4956 | +0.02503 | +0.00091 | +0.00219 |
| FLIP | 48 | 0.4672 | 0.4951 | +0.02584 | +0.00110 | +0.00113 |

**Placement had the largest mean effect on H(2) in each group.** Changing only the starting positions raised H(2) in all 24 pairs, by 0.0118 to 0.0295. Both transfers then missed H(2) by less than 1% at 48 cells with the original advection and pressure treatment. For APIC the longer travel interval moved from 2.1371 to 2.1317 against 2.140 observed. Switching to midpoint increased that interval in every pair, by 0.0015 to 0.1041.

The [energy diagnostic](../demos/dam_break/main.blood) adds gravitational potential and marker translational kinetic energy, then divides by the reference energy $m g a$ for total mass $m$. At τ = 2 the stratified case had higher energy in all 24 pairs. At 48 cells with APIC, changing only placement raised this ratio from 0.914 to 0.988. This is consistent with reduced numerical dissipation, though the diagnostic omits energy carried in the affine gradients. A single jitter pattern cannot establish a general ranking. The [separate seed study](#sensitivity-to-marker-placement) examines variability in the water preset.

```sh
.work/measure factors 48 > .work/factors.csv
```

### Square reservoir

The [apparatus description](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf#page=3) gives a square reservoir and a slightly wider receiving channel. The [second study](../demos/dam_break/span.blood) fixes the span at 57.15 mm along the whole channel. It keeps the slip walls, instantaneous release and sampling times. It omits the diaphragm and small channel expansion. We use the pooled water runs with the same seed and check the same comparison bands.

Alongside the leading marker, the median front uses the mean of the sixth and seventh ordered tips from twelve equal strips across the span, with the same quarter-cell adjustment. Each detector uses its own first crossing at 1.44. The last two columns measure how far marker counts stray from the expected count in each of sixteen cubes of side a/4, arranged 4 × 2 × 2 across the bottom rear of the column. Each cube initially contains 216, 1,728 or 13,824 markers. At each of 81 instants through τ = 2, compute the RMS and the maximum absolute relative deviation over the cubes. Report the largest value of each over time.

| Transfer | Cells | Tip ΔT₃ | Tip ΔT₄.₁₁ | H(1) | H(2) | Fall | Median ΔT₃ | Median ΔT₄.₁₁ | Peak RMS | Peak single cube |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| APIC | 12 | 1.364534 | 2.157442 | 0.802939 | 0.496385 | 0.306553 | 1.385601 | 2.168751 | 5.18% | 9.26% |
| FLIP | 12 | 1.364230 | 2.174445 | 0.802942 | 0.496578 | 0.306364 | 1.357791 | 2.167942 | 5.31% | 9.26% |
| APIC | 24 | 1.473433 | 2.290220 | 0.801908 | 0.496851 | 0.305057 | 1.457889 | 2.274448 | 1.74% | 3.30% |
| FLIP | 24 | 1.453478 | 2.280042 | 0.801934 | 0.496970 | 0.304964 | 1.436991 | 2.263294 | 1.74% | 3.30% |
| APIC | 48 | 1.437156 | 2.204827 | 0.801990 | 0.496928 | 0.305062 | 1.433004 | 2.198272 | 0.77% | 1.40% |
| FLIP | 48 | 1.441242 | 2.218613 | 0.802045 | 0.496978 | 0.305068 | 1.444454 | 2.226249 | 0.76% | 1.37% |

All six primary comparisons passed. The largest change from switching detectors was 0.0211 in T, for APIC at 12 cells on the shorter interval. At 48 cells, both intervals differed by less than 0.008 for both transfers. Refinement reduced the local count deviations for both transfers. This statistic includes discrete sampling noise and any partial submersion. It covers only the monitored cubes. The longer travel interval still has its largest error at 24 cells. Changing the width also changes which sequence of jitter samples falls in each cell.

```sh
.work/measure span > .work/square.csv
```

### Sensitivity to marker placement

The [seed study](../demos/dam_break/span.blood) repeats each square water run with eight predetermined seeds $42 + 104729j$ for $j = 0, \ldots, 7$. Pair APIC and FLIP by seed within each resolution. The first member reproduces the corresponding preset run above. The table gives the mean ± sample standard deviation across the eight placements. The last column counts individual runs meeting all five bands for the leading tip, two heights and fall. Every trial contributes to the statistics.

| Transfer | Cells | Tip ΔT₃ | Tip ΔT₄.₁₁ | H(2) | Median ΔT₄.₁₁ | Within bands |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| APIC | 12 | 1.3838 ± 0.0142 | 2.1854 ± 0.0203 | 0.4968 ± 0.0010 | 2.1763 ± 0.0074 | 8/8 |
| FLIP | 12 | 1.3758 ± 0.0120 | 2.1880 ± 0.0089 | 0.4970 ± 0.0010 | 2.1698 ± 0.0051 | 8/8 |
| APIC | 24 | 1.4698 ± 0.0076 | 2.2850 ± 0.0114 | 0.4965 ± 0.0002 | 2.2678 ± 0.0045 | 8/8 |
| FLIP | 24 | 1.4453 ± 0.0129 | 2.2659 ± 0.0118 | 0.4967 ± 0.0002 | 2.2553 ± 0.0100 | 8/8 |
| APIC | 48 | 1.4429 ± 0.0069 | 2.2076 ± 0.0055 | 0.4969 ± 0.0001 | 2.2047 ± 0.0037 | 8/8 |
| FLIP | 48 | 1.4492 ± 0.0041 | 2.2268 ± 0.0046 | 0.4970 ± 0.0001 | 2.2284 ± 0.0031 | 8/8 |

All 48 runs met the comparison bands. On every grid, the median detector gave a smaller sample spread for travel to 4.11 than the leading marker for both transfers. The difference between transfers changed sign with resolution. At 24 cells the longer interval for APIC exceeded that for FLIP by 0.0191 on average. At 48 cells APIC arrived sooner for all eight matched seeds, by 0.0135 to 0.0290 in T. The mean difference was 0.0192.

At 48 cells, the means for that interval were 0.0676 and 0.0868 above the measured value of 2.140, much larger than the spread due to the seed. The repeated placements quantify one source of numerical variability. They cannot account for wall conditions, release timing or uncertainty in the experiment.

```sh
.work/measure ensemble 48 > .work/trials.csv 2> .work/stats.csv
```

## Level pool and standing waves

### Hydrostatic balance

Half fill a 1 m cube with a regular lattice, apply gravity at 9.81 m/s² and advance 32 steps of 5 ms with APIC, midpoint advection and multigrid. The exact free surface lies at the upper face of the last liquid cell. The pressure one half cell below it should be $\rho g h/2$. We compare that head at the middle, a wall and a corner. When `ghost_surface` is off, both versions apply atmospheric pressure at the centre of the adjacent air cell, giving twice the physical top-layer head here.

With `ghost_surface` on, the old estimate used the sum of staggered face masses. At a wall those samples have different support. With 16 cells per side the first-step pressure ratios in 1.0.1 were **1.654, 1.496 and 1.340**. Version 1.1.0 gives **1.000, 1.000 and 1.000**. The table gives the fastest marker in m/s after 32 steps. The [same tank program](../demos/waves/pool.blood) ran against each version.

| Cells per side | 1.0.1, ghost on | 1.1.0, ghost on | Ghost off, both versions |
| ---: | ---: | ---: | ---: |
| 8 | 0.01466 | 3.74 × 10⁻⁸ | 4.12 × 10⁻⁸ |
| 16 | 0.01361 | 9.32 × 10⁻⁸ | 1.21 × 10⁻⁷ |
| 32 | 0.01256 | 2.54 × 10⁻⁷ | 2.67 × 10⁻⁷ |

The [boundary calculation](../fluid/capillary.blood) scatters relative marker volume to cell centres and folds weights at solid walls. An exposed, less than half full cell may still contain markers while its centre lies outside the pressure domain. We remove the pressure unknown only if a liquid centre is reachable in the adjoining 3 × 3 × 3 block by a shortest path through occupied cells that share faces. This preserves isolated sheets and sealed compartments. The [path test](../fluid/curvature_tests.blood) enumerates all 256 occupancies of a two-cell cube.

For a well-resolved crossing, integrate a three-cell column along the face normal. A transverse $[1,2,1]/4$ average in each remaining direction reduces sensitivity to the exact marker positions. Reject neighbour columns that do not cross the interface in the same layer. For shallow gradients, interpolate the half-volume crossing. For a layer one or two pressure nodes thick use the available thickness. The [ghost-fluid pressure rule](https://www.cs.ubc.ca/~rbridson/fluidsimulation/fluids_notes.pdf#page=51) uses the distance to adjust each open face. Markers outside the pressure domain can still sample the next air face, so the normal pressure impulse extends to that face where supported.

The [projection tests](../fluid/pressure_tests.blood) change the gravity axis and sign, include a two-sided gap and check free fall. A layered pool with densities of 1,200 and 450 kg/m³ recovers the pressure profile to 0.025 Pa in either phase registration order. These equilibrium results rely on a regular lattice and grid-aligned walls. A [separate check](../fluid/curvature_tests.blood) with the stratified water preset tracks 64 steps over $\sqrt{1\,\mathrm m/g}$ on a 16³ grid. It limits the fastest marker to $0.09\sqrt{gh}$ and the RMS speed to $0.02\sqrt{gh}$. Sampling noise is measurable in this case.

### Standing waves

A level tank does not test wave motion. The [wave experiment](../demos/waves/main.blood) follows the fundamental mode of a 1 cm channel of length $L$ and depth $D=L/2$, four cells wide with slip walls. We use APIC, midpoint advection, a ghost surface and no explicit viscosity. Start at zero surface elevation with velocity potential proportional to $\cos(ky)\cosh(kz)$ where $k=\pi/L$. At $z=D$ the vertical velocity is $A\omega\cos(ky)$. The [finite-depth dispersion relation](https://ocw.mit.edu/courses/8-03sc-physics-iii-vibrations-and-waves-fall-2016/ef731c1b91d77a6db003f6c27e300d25_MIT8_03SCF16_Textbook.pdf#page=304) gives the small-amplitude period.

$$
\omega^2 = (gk+\sigma k^3)\tanh(kD), \qquad P=2\pi/\omega
$$

For gravity alone ($g=9.81$ m/s²), surface tension alone ($\sigma=\gamma/\rho=0.0000728$ m³/s²) and both together, $P$ is **118.18, 138.09 and 89.79 ms** respectively. At each step we average $\cos(ky)$ over the markers, subtract the initial sampling offset and multiply by $2D/A$. This gives a normalized elevation independent of the surface renderer. The analytic trace is $\sin(\omega t)$. The step is at most $P/192$ and half the solver bound at a CFL fraction of 0.75.

We interpolate the first three zero crossings after the start and measure the interval between the two downward crossings. The table gives the **signed period error** as a percentage of $P$. A positive value means the wave travels too slowly. The last column gives the largest first-period RMS elevation error across all six runs at that resolution, in units of $A$. The CSV also gives the three successive peak magnitudes, crossing times in periods and the maximum sampled marker speed divided by $A\omega$.

| Cells along L | Gravity, A/L = 0.5% | Capillary, 0.5% | Both, 0.5% | Gravity, 2% | Capillary, 2% | Both, 2% | Worst RMS |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 8 | +7.25% | +26.15% | +14.12% | +7.25% | +28.64% | +14.19% | 0.4957 |
| 12 | +3.86% | +8.92% | +5.91% | +4.04% | +9.24% | +6.14% | 0.2160 |
| 16 | +2.52% | +5.50% | +3.75% | +2.51% | +5.44% | +3.70% | 0.1382 |
| 24 | +1.44% | +2.90% | +2.05% | +1.30% | +2.29% | +1.51% | 0.0763 |
| 32 | +1.01% | +1.93% | +1.39% | +0.64% | +2.05% | +1.13% | 0.0541 |
| 48 | +0.64% | +1.11% | +0.84% | +0.17% | +1.10% | +0.70% | 0.0302 |
| 64 | +0.28% | +0.58% | +0.41% | -0.14% | +0.42% | +0.49% | 0.0187 |

At eight cells the capillary wave with A/L = 2% takes 28.6% too long. All six period errors fall below 0.6% at 64 cells. The worst normalized RMS elevation error falls from 0.496 to 0.019. These numbers describe one Fourier mode. For the 2% gravity wave at 64 cells the fastest marker reaches 3.13 Aω even though the period error is only −0.14%. Individual surface velocities need separate checks.

The channel is four cells wide at every resolution. Its physical width decreases as we refine the grid. The runs cover a little more than one measured cycle, so they do not establish long-term damping or nonlinear wave accuracy.

### Local wave speeds

The [speed diagnostic](../demos/waves/velocity.blood) repeats the gravity wave with A/L = 2% on grids of 32, 48 and 64 cells. Only the maximum time step changes within a grid. The solver can still take a smaller step. Peak speed uses units of Aω and peak time uses periods. The last columns give the largest simultaneous count above 2Aω and the greatest depth below the still level reached by any marker while over that threshold, in cells. The threshold helps locate outliers. It is a diagnostic choice.

For the 65,536 markers at 64 cells, the period error remains small even when the peak velocity is large.

| Cells | Maximum step | Period error | Elevation RMS | Peak speed | Peak time | Count above 2 | Depth |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 64 | P/96 | +0.152% | 0.00505 | 3.661 | 1.409 | 102 | 1.55 |
| 64 | P/192 | -0.142% | 0.00368 | 3.127 | 1.464 | 78 | 1.06 |
| 64 | P/384 | -0.002% | 0.00307 | 2.102 | 1.432 | 16 | 0.92 |
| 64 | P/768 | +0.008% | 0.00346 | 1.448 | 1.388 | 0 | 0.00 |

At P/192, as many as 78 markers crossed the threshold at once. All exceedances were within 1.06 cells of the still level or above it. The maximum occurred after the first period, outside the elevation RMS window. At P/768 there were no exceedances on any of the three grids. Reducing the step from P/96 to P/768 lowered the peak from 2.26 to 1.30 at 32 cells and from 3.70 to 1.32 at 48 cells. It did not consistently reduce the elevation error. For shots that depend on spray or fast surface motion, check peak speeds under time-step refinement alongside the bulk motion.

[Reproduce the tank and wave experiments](../demos/README.md#standing-waves).

## Free drops

For a spherical drop in vacuum, Young–Laplace gives a pressure jump $2\gamma/R$. We test [the capillary model](../fluid/capillary.blood) with radius $R = 0.25$ m, kinematic coefficient $\sigma = \gamma/\rho = 0.002$ m³/s², zero gravity and zero explicit viscosity. The experiment isolates surface tension. It uses APIC, midpoint advection, multigrid and a ghost surface. The nominal marker volume is $h^3/8$. At each radius the [drop program](../demos/drops/main.blood) combines regular or stratified sampling (seed 42, jitter 0.72) with a centred or offset sphere. The offset is $(0.37,0.22,-0.17)h$.

### Estimating curvature

Two sixth-order binomial passes per axis smooth the deposited volume. The outward normal follows its negative gradient. Fourth-order centred differences approximate the gradient and normal derivative away from walls. Projecting that derivative onto the tangent plane reduces false curvature where thin sheets bring opposite normals close together. The indicator and vector both reflect at a solid for neutral contact. A [hemisphere against a wall](../fluid/curvature_tests.blood) reproduces the face weights and filtered pressure jump of the corresponding half of a free sphere.

With $n$ the unit normal and $A$ its derivative in cell units, the tangent trace is $k=\operatorname{tr}(A)-n^T A n$ and the determinant is $K=n^T\operatorname{cof}(A)n$. The principal curvatures are the roots of $x^2-kx+K=0$. A blurred planar profile estimates the outward distance from the sample to the interface. For smoothed volume $c$ the estimate is $d=(c-1/2)\sqrt{2\pi V}+Vk/2$, with nominal variance $V=3+1/6$ from the filters and linear hat. Bound $|d|$ by half a cell diagonal and each [offset curvature](https://web.mit.edu/hyperbook/Patrikalakis-Maekawa-Cho/node224.html) by twice its original magnitude. The resulting sum is

$$
\kappa h = \frac{k_1}{\max(0.5,1+d k_1)} + \frac{k_2}{\max(0.5,1+d k_2)}.
$$

A smoothstep fades the estimate when opposing gradients cancel. It reaches full strength at half the nominal planar slope. The same final pressure jump enters the linear system and the staggered velocity update. This is an approximate marker method. [Popinet’s balanced-force work](https://www.sciencedirect.com/science/article/abs/pii/S002199910900240X) uses volume fractions and height functions to address equilibrium.

The [surface filter](../fluid/curvature.blood) averages along the interface. Samples must share a short liquid path. A 27-point binomial stencil weights neighbours by $\max(0,n_i\cdot n_j)^{64}$ and reflects the normal across shared walls. Call its row-normalized average $S$. The symmetric weights make the eigenvalues real. The self weight is at least 1/8, so $X=(8S-I)/7$ maps the spectrum into $[-1,1]$. We use a Chebyshev approximation of a low-pass step at angle $2\pi/17$, with 48 terms, [Jackson damping, equation 71](https://arxiv.org/pdf/cond-mat/0504627#page=9) and unit response on constants. The recurrence uses differences so a constant jump stays constant even in single precision.

The angular weights, filter order and cutoff are engineering choices. The [tests](../fluid/curvature_tests.blood) compare the recurrence with a direct cosine sum at 129 frequencies. On a flat surface, a wave aligned to a grid axis with a wavelength of 24 cells retains over 99.5% of its curvature signal through this filter. At eight cells it retains less than 0.5%. These gains describe one filter stage. They do not predict the period of the complete simulation.

### Pressure and motion

**Pressure jump.** The first step is 0.2 times the smaller of the displacement bound and $\sqrt{h^3/(2\pi\sigma)}$. The solver stores pressure in velocity units, so divide by $2\sigma\Delta t/(Rh)$ to get the ratio to the theoretical value. We check the centre cell, the arithmetic mean over the cells in the pressure solve and the worst individual pressure cell. The CSV reports the counts of both marker-containing and pressure-active cells. Each active index must refer to a distinct cell containing a marker before advection. The exact fluid is at rest. We express the spurious marker speed as a fraction of $\sqrt{\sigma/R}$.

**Sustained rest.** Starting again from a sphere, run through one nominal period with the step factor raised to 0.5. Record the maximum over time of the absolute centre error, the RMS marker speed and the fastest marker. The time average in the CSV clips the final step to the requested interval. The maxima include the entire last step.

**Oscillation.** Stretch a centred regular drop by 1.08 along the vertical and shrink the other axes by $1/\sqrt{1.08}$. For this run alone, track the vertical second moment about the centroid minus the mean of the horizontal moments, divided by their sum over all three axes. Find the first and third zero crossings by linear interpolation. Their separation estimates the period. The [small-amplitude prediction for mode two](https://link.springer.com/article/10.1007/s00348-024-03926-6) is $P=2\pi\sqrt{R^3/(8\sigma)}$ or about 6.209 s. Finite deformation and marker sampling also affect this comparison.

All percentage columns give the worst result over the four placements. The last column gives the measured period divided by $P$ for the separate stretched case. Only the single-step check runs at four cells per radius.

| Cells per R | First centre error | First mean error | Worst cell | First peak speed | Rest centre error | Rest RMS speed | Rest peak speed | Period ratio |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 0.648% | 0.643% | 2.572% | 0.226% | — | — | — | — |
| 6 | 0.188% | 0.157% | 2.274% | 0.089% | 0.330% | 1.718% | 4.642% | 1.3656 |
| 8 | 0.112% | 0.117% | 2.191% | 0.058% | 0.306% | 1.183% | 3.713% | 1.2084 |
| 12 | 0.096% | 0.090% | 2.712% | 0.050% | 0.298% | 1.071% | 3.968% | 1.0892 |
| 16 | 0.057% | 0.061% | 4.317% | 0.061% | 0.209% | 0.770% | 4.389% | 1.0688 |
| 24 | 0.069% | 0.077% | 5.085% | 0.061% | 0.286% | 0.716% | 5.297% | 1.0469 |

With the [original drop driver](https://github.com/orderandchaos-mkII/deluge-blood/tree/907dca88e08ba9d070d1ff2f6c5f86398f268d1f/demos/drops) and explicit capillary time limit, **1.0.1 gave negative centre pressure in all 24 trials**. At 12 cells per radius the largest speed in each rest run was between 9.21 and 11.34 times the reference speed. In 1.1.0 the largest over those four runs is 0.0397 times the reference speed.

Refinement reduced the period error from 36.6% to 4.7%. The centre and mean pressures are much more accurate than some individual cells near the surface. Between eight and 24 cells per radius, the worst sustained RMS speed fell from 1.18% to 0.72% of the reference speed. The peak increased from 3.71% to 5.30% and the worst first-step local pressure error increased from 2.19% to 5.09%. The fixed smoothing radius in grid cells does not eliminate curvature noise. A small linear residual alone cannot establish a motionless drop. The quick gate runs all 24 spherical jumps. At eight cells per radius it also checks 16 signed pressure cases, an offset stratified rest case and a regular oscillation.

### Signed pressure in cylinders and cavities

[Young–Laplace pressure](https://web.mit.edu/2.21/www/Lec-notes/Surfacetension/Lecture3.pdf#page=1) depends on both principal curvatures. Replacing a sphere with a cylinder removes one contribution. Filling the exterior instead of the interior reverses the sign. The expected liquid pressures relative to the empty region are therefore $\pm2\gamma/R$ for spheres and $\pm\gamma/R$ for cylinders. The cylindrical cases span four cells between neutral walls. There is no gas solver or compressible bubble model.

For each shape we tested radii of 6, 8, 12, 16 and 24 cells. Placements 0 and 1 use a regular lattice, 2 and 3 use stratified sampling. Odd placements translate the centre. Each column reports the maximum over 20 first steps. The RMS column averages squared relative pressure errors over all active cells before taking the square root.

| Geometry | Error in mean pressure | RMS error | Worst cell | Peak speed | Radius and placement of worst cell |
| --- | ---: | ---: | ---: | ---: | ---: |
| Liquid sphere | 0.157% | 0.766% | 5.085% | 0.089% | 24, 2 |
| Spherical cavity | 0.500% | 0.510% | 5.314% | 0.086% | 24, 0 |
| Liquid cylinder | 1.095% | 2.629% | 15.184% | 0.113% | 24, 1 |
| Cylindrical cavity | 1.538% | 2.159% | 18.087% | 0.129% | 24, 1 |

None of the 80 trials left a pressure node without a liquid neighbour. The largest local error occurred in an offset cylindrical cavity, with 11,268 active cells. Its mean pressure was within 0.04% of the predicted value, yet one cell missed by 18.1%. A mean pressure alone can hide substantial interface errors. The 20 filled-sphere runs duplicate the corresponding rows of the jump experiment as a consistency check.

[Run the drop experiments](../demos/README.md#free-drops) to inspect all placements, pressure residuals, crossing times and peak amplitudes.

## Where the research applies

### Motion and materials

- [Jiang et al. on APIC](https://math.ucdavis.edu/~jteran/papers/JSSTS15.pdf) motivate transporting an affine velocity field. Deluge uses trilinear staggered samples. [Linear-field tests](../fluid/affine_tests.blood) cover all three rows. Boundary contact, regularization and merging limit what can be inferred about global angular momentum.
- [Yao and Zhao](https://arxiv.org/abs/2603.03860) describe a compressible method. Deluge adapts the support switch on the affine term and conservative splitting to incompressible markers. The multiplier is min(1, local count / 4). Splits sample the parent’s affine velocity at opposite offsets. Merges within a phase average the gradients by relative volume. The [tests](../fluid/reseed_tests.blood) check a shared linear field and conservation of volume, first moment, linear momentum and pigment to floating-point tolerance. They can dissipate kinetic energy. There is no compressible internal-energy equation. `trim_interior` deliberately removes represented volume.
- The [Bridson pressure notes](https://www.cs.ubc.ca/~rbridson/fluidsimulation/) and [Batty and Bridson’s viscous formulation](https://www.cs.ubc.ca/~rbridson/docs/batty-sca08-viscosity.pdf) underpin projection and the coupled strain model. Deluge approximates wall and free-surface geometry on voxels. It uses volume-weighted cell properties, density ratios clamped to 0.05–20 and one shared velocity field. A phase’s `miscible` flag controls dye exchange. It supplies no phase-field equation, internal interfacial tension or distinct internal optical boundary.
- [Fedkiw, Stam and Jensen](https://graphics.stanford.edu/~henrik/papers/smoke/smoke.pdf) motivate the optional curl-confinement force. [Vortex Particle Flow Maps](https://arxiv.org/abs/2505.21946), [ST-FLIP](https://www.vci.rwth-aachen.de/publication/05101/) and [adaptive phase-field FLIP](https://animation.rwth-aachen.de/media/papers/94/2025-Siggraph-Adaptive_Phase_Field_FLIP.pdf) are comparisons. Deluge advances spatial transfers at displacement-limited substeps and stores neither particle flow maps nor a second simulated gas.
- [Rigid-body dynamics](https://www.cs.cmu.edu/~baraff/pbm/rigid1.pdf) inform the quaternion and angular-momentum update. The fluid coupling is partitioned with an added-mass stabilizer. The [variational formulation](https://uwspace.uwaterloo.ca/items/f5cb877f-1b56-4ff5-81d9-f7473a5e7f1a) is a reference for a more tightly coupled solve. Current bodies require external handling of body-to-body contact.
- [Ihmsen et al.](https://cg.informatik.uni-freiburg.de/publications/2012_CGI_sprayFoamBubbles.pdf) motivate spray, foam and bubble classes. Deluge estimates support and relative motion on its grid and integrates drag, gravity and buoyancy. Spray, foam and wall film are secondary visual models with no feedback to the bulk. [Wretborn, Stomakhin and Batty](https://alexey.stomakhin.com/research/unifluids.html) address the wider two-way coupling problem.

### Advection and solid contact

In the [prescribed rotation](../fluid/physics_tests.blood), the staggered velocities reproduce a linear field with angular speed 2 rad/s. A marker starts 0.125 m from the centre. Its exact position after half a second lies one radian around the circle. With 4, 8, 16 and 32 steps, each halving of the time step gives a position error ratio between 0.48 and 0.52 for Euler and between 0.24 and 0.26 for midpoint. At 32 steps the errors are below 2 mm and 0.021 mm respectively. This isolates marker motion in a steady field. It gives no order guarantee for the complete free-surface solve.

The [contact code](../fluid/grid.blood) uses the plane order from [Amanatides and Woo](https://www.eecs.yorku.ca/~amana/research/grid.pdf). Since a marker travels at most 0.97 cells per axis during advection, each plane family contributes at most one crossing. When an axis is blocked, the remaining motion can slide along the face. At simultaneous crossings, every minimal solid subset blocks its corresponding axes. The test covers 27,648 configurations. Contact uses a straight segment against the voxel mask at the current step. A moving surface must be placed again at each substep.

### Viscous decay

The [shear-mode test](../fluid/viscosity_tests.blood) isolates tangential diffusion on a column of staggered faces in a unit-height channel. For a stationary wall the initial speed is $\sin(\pi z)$, and for free slip it is $\cos(\pi z)$. Both modes decay by $\exp(-\pi^2\nu t)$, as in the [fixed-value](https://web.math.ucsb.edu/~grigoryan/124A/lecs/lec17.pdf#page=3) and [zero-gradient](https://web.math.ucsb.edu/~grigoryan/124A/lecs/lec18.pdf#page=3) heat equations. At $\nu t=1/32$ the exact amplitude is approximately 0.7346029443.

We test 8, 16, 32 and 64 cells. The ratio $a=\nu\Delta t/h^2$ stays at 0.125 for forward Euler with slip and 0.5 for backward Euler under each wall law. At every sample the solution agrees within 0.000003 with the corresponding discrete eigenmode. The $L^2$ error against the continuous solution, normalized by the initial norm, falls below 28% of its previous value on each refinement. At 64 cells the error bounds are 0.000014 for forward Euler and 0.000185 for backward Euler. These checks cover the component diffusion operator with simultaneous time and space refinement. [Separate tests](../fluid/strain_tests.blood) exercise the coupled strain solver.

For generalized Newtonian liquids, compare the [Bird–Carreau, power and Herschel–Bulkley models](https://doc.cfd.direct/openfoam/user-guide-v13/transport-rheology) with [Deluge’s laws](../fluid/solver.blood). We use the square inside the Carreau factor. The Bingham case uses a unit power-law exponent, an offset of 0.001 s⁻¹ in the denominator and an upper viscosity limit. It approximates a yield stress. The coefficients are [kinematic](../API.md#viscosity-and-shear). The local shear rate is $\sqrt{2D:D}$ for the symmetric velocity gradient $D$. A rigid rotation gives zero.

The previous validator accepted a Carreau law with $\nu_0=0.01$, $\nu_\infty=0.04$ m²/s, a one-second time scale and an index of two. At 2 s⁻¹ this gives $0.04 - 0.03\sqrt{5}$, a negative viscosity. The checked paths now reject such combinations before advancing the clock. We also reproduced a nonfinite power-law result with zero consistency, an index of 100 and a rate of 4 s⁻¹. Evaluating constant limits before taking powers removes this failure.

The [strain tests](../fluid/strain_tests.blood) check shear and rotation in a free cube, the viscosity at known rates and the coefficients assembled for the implicit step. With a localized velocity perturbation and $\nu\Delta t/h^2=0.5$, the constant-viscosity limits of all three laws reproduce the Newtonian strain result to within 0.000001 m/s at every staggered face. These tests cover constitutive response and assembly. They do not establish an exact yield surface or calibrate the [showreel liquids](../demos/README.md#showreel) to laboratory samples.

### Reconstruction and optics

[Yu and Turk](https://faculty.cc.gatech.edu/~turk/my_papers/particle_surfaces_tog.pdf) motivate the anisotropic particle kernels. [Bhattacharya et al.](https://cal.cs.umbc.edu/Papers/Bhattacharya-2011-ALM/Bhattacharya-2011-ALM.pdf) motivate bounding smoothing displacements. Deluge uses a curvature-flow update on sampled density, bounds the density change, then searches for an offset that restores the original marching-tetrahedra volume. The [fairing tests](../fluid/fairing_tests.blood) compare the volume calculation to an independent sum over oriented mesh triangles. This global correction cannot guarantee local volume, topology, trilinear ray-surface volume or the physical volume of a marker cloud. Smoothing defaults to zero. The [learned reconstruction of Zhao et al.](https://doi.org/10.1111/cgf.15181) offers another approach to coherence.

In a 50 cm square layer, with 2 cm cells and seed 709, ten smoothing passes reduced height variation over the central 30 cm. The table reports standard deviation and enclosed mesh volume. The thinnest sheet lost about 9.6% of its mesh volume in an uncorrected trial.

| Layer thickness | Initial ripple | Smoothed ripple | Initial mesh volume | Corrected mesh volume |
| ---: | ---: | ---: | ---: | ---: |
| 20 cm | 1.249 mm | 0.490 mm | 49.41010 L | 49.41010 L |
| 4 cm | 1.256 mm | 0.497 mm | 9.59547 L | 9.59547 L |
| 2 cm | 1.239 mm | 0.549 mm | 4.70063 L | 4.70063 L |

- [Woop, Benthin and Wald](https://jcgt.org/published/0002/01/05/) inform the ray-aligned triangle test. [Marmitt et al.](https://www.sci.utah.edu/~wald/Publications/2004/iso/IsoIsec_VMV2004.pdf) discuss roots inside a trilinear cell. Deluge splits the cubic at its extrema and uses a regular multilevel skipping index. Degenerate geometry, finite precision and coincident surfaces still require care.
- The liquid path uses [Fresnel and Snell transport](https://pbr-book.org/4ed/Reflection_Models/Specular_Reflection_and_Transmission) and [Beer attenuation](https://pbr-book.org/4ed/Volume_Scattering/Transmittance). Marker transmission colours become optical coefficients on a quadratic B-spline grid. Along each cell chord, trilinear extinction is cubic, so [two-point Gauss quadrature](https://dlmf.nist.gov/3.5#v) integrates that interpolant exactly up to floating-point rounding. Single scattering uses an effective segment coefficient. Reflection and further visibility paths have finite budgets.
- The [rough interface](../render/light.blood) uses [Dupuy and Benyoub’s spherical cap construction](https://arxiv.org/abs/2306.05044). Sampling visible normals addresses the distribution of microfacets seen from the incident direction. In nine configurations, a 128 × 128 stratified grid placed 2,048 reflected directions in each of eight equal-area cap bands after stretching. A separate test caught 172 wrong-side directions in 400,000 rough exit trials during development. All tested paths now stay in the expected media. After three unsuccessful trials the tracer falls back to a smooth or geometric normal. Rejection, fallback and finite reflection depth introduce bias. This is an approximation to a [rough dielectric BSDF](https://pbr-book.org/4ed/Reflection_Models/Dielectric_BSDF).
- The [finite-area light estimator](../render/floor_light.blood) samples a horizontal receiver map using [area-light geometry](https://pbr-book.org/4ed/Light_Sources/Area_Lights) and [disk samples](https://pbr-book.org/4ed/Sampling_Algorithms/Sampling_Multidimensional_Functions). It uses straight shadow chords and a [Lambertian response](https://pbr-book.org/4ed/Reflection_Models/Diffuse_Reflection). A separate directional photon map resolves refractive foci. [Projected specular manifolds](https://doi.org/10.1145/3842514) are related work. The CPU integrator has no differentiable manifold sampler or general multiple scattering.
- [PBRT’s independent sampler](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Independent_Sampler) and [Jarzynski and Olano](https://jcgt.org/published/0009/03/02/) motivate decorrelating adjacent pixels. We mix a 64-bit index and seed using the [SplitMix64 permutation](https://doi.org/10.1145/2660193.2660195), then use a nonzero Park–Miller stream. With seed 237, 8,191 of 8,192 consecutive horizontal jitter differences modulo one occupied a single bin out of 32 before the change. The largest bin now contains 292 pairs. At offsets 320 and 1,920 the largest bins hold 293 and 296 pairs. This checks one spatial artifact. It gives no bound on estimator error.
- [Schied et al.](https://research.nvidia.com/labs/rtr/publication/schied2017spatiotemporal/) inform the spatial wavelet filter and optional temporal history. On the [42 × 34 rough-liquid test](../render/denoise_tests.blood), four rays per pixel with seed 726 and two spatial passes gave **0.543 times the linear RGB mean squared error** of the raw four-ray result, measured against 128 rays with seed 17777. The guard requires a ratio below 0.8. This measures one scene and one finite reference. A moving scene needs caller-supplied reprojection vectors. The showreel uses spatial filtering.
- The colour transforms are practical display approximations, including the [Narkowicz ACES fit](https://knarkowicz.wordpress.com/2016/01/06/aces-filmic-tone-mapping-curve/) and a [minimal AgX implementation](https://iolite-engine.com/blog_posts/minimal_agx_implementation). Use linear PFM for further grading. The image tests cover [PFM byte order and scale](https://netpbm.sourceforge.net/doc/pfm.html), Radiance scanline orientation and the supported [PNG](https://www.w3.org/TR/png-3/) subset.

### Lighting the elevator

![Matching crops of the left elevator door. The first image shows a pale patch across two folds of the red liquid. In the corrected image, the folds are dark red with small reflections.](elevator-lighting.jpg)

The two crops show **frame 141**, 5.83 seconds into the shot or 9.83 seconds into the titled film. The original lighting is on the left. The release lighting is on the right. Both use the same simulated positions, camera and sample seed. The pale patch was present before filtering and compression.

The [original fill light](https://github.com/orderandchaos-mkII/deluge-blood/blob/d5250a35927dd1cef0093df36dc7be33f0923b56/demos/elevator/cinematography.blood#L58-L59) was an elliptical card crossing the inlet. The camera looked through it, but a ray refracted by the wave could hit it. Switching off that card alone cleared the patch. For each of the 176 stored states we counted markers within 3.2 mm of its plane whose projections lay inside the disk. In 155 states at least one marker met both conditions. None did for the three remaining cards. A marker that passes near a light can still be too isolated to appear in the surface.

To check the actual timing of the film, we interpolated the markers at **all 576 exposures**. For each of the three remaining lights, we looked for markers close enough to affect the surface there. Of 170 candidate positions in 90 exposures, none had enough [neighbour support](../fluid/surface.blood) to contribute. As a control, 12,338 candidate positions near the original fill light passed the same test at frame 141 alone. The [measurements archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Measurements.zip) includes the Blood program, search bounds and per-exposure results. This check covers the bulk liquid at the shot’s sample times. It excludes airborne spray.

The [regression test](../demos/elevator/lobby_tests.blood) casts rays back towards the doors from 60 cm into the lobby, comparing camera and secondary visibility across both the procedural set and a synthetic plate. Each pair must hit the same object at the same distance. For this setup, keep reflection cards out of the stream even when they are hidden in the primary view.

### Temporal reconstruction

The [moving-image experiment](../demos/showcase/quality.blood) follows a rough water sphere under a studio sky for eight exposures at 42 × 34. Moving the principal point shifts its image one pixel to the right each frame. A matte flag six pixels wide moves two more pixels relative to the sphere. For the static world, the vector to the previous pixel is $(-1,0)$. The flag itself invalidates history. At newly uncovered pixels, the depth test must reject the flag without a manual mask. The temporal result before spatial filtering equalled the new samples at all 476 such pixels.

The reference uses 128 rays per pixel and each input uses four. Seeds are independent of the reference and change every frame. The first column of results averages squared error across the three linear RGB channels, every pixel and all eight frames. For the second, subtract the reference at each frame, difference those errors along the known motion and average their squares over 1,122 continuously visible pixels for each of seven transitions. This measures unwanted temporal variation while accounting for changes in the reference.

| Reconstruction | RGB mean squared error | Mean squared change in error |
| --- | ---: | ---: |
| Raw | 0.003891 | 0.009771 |
| Two spatial passes | 0.002280 | 0.002796 |
| Temporal history | 0.002074 | 0.002333 |
| History and two spatial passes | 0.001697 | 0.001223 |

Adding history to the spatial filter reduced the first error by 25.6% and the second by 56.3%. The reference still contains sampling noise. This experiment isolates visibility and exact pixel motion. Deforming, reflected and refracted objects can have several motions at one pixel. The [temporal tests](../render/denoise_tests.blood) also cover fractional offsets, invalid guides, cuts and resizing. [Run the experiment](../demos/README.md#denoising-check) to inspect the per-frame results.

## Performance measurements

### What changes with the preset

Each [materials study](../demos/materials/main.blood) starts with 167,280 markers and runs for 146 ms of simulated time. The three fluids take different numbers of steps. Changing the rendering preset leaves the solve alone. It changes the sample spacing in the density field, the number of rays, the light transport settings and the filter. In this demo Standard and Final also use ten smoothing passes and sample the floor lighting.

| 640 × 400 image | Solver steps | Preview voxels | Standard voxels | Final voxels |
| --- | ---: | ---: | ---: | ---: |
| Water | 126 | 520,905 | 3,793,473 | 12,398,265 |
| Amber | 88 | 284,889 | 1,866,465 | 6,427,313 |
| Oil | 60 | 175,857 | 1,198,425 | 3,887,609 |

The voxel count is the length of the density array. Other arrays, including the ray index, require additional memory. For water alone, storing one 32-bit density per voxel takes 1.99 MiB in Preview and 47.30 MiB in Final. The [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Measurements.zip) separates solver time from view construction and tracing. The tracing timer includes the floor lighting and spatial filter when enabled. It stops before tone mapping, PNG compression and file output.

### Comparing releases under load

We used the same [solver](../fluid/bench_tests.blood) and [renderer](../render/bench_tests.blood) benchmarks in 1.0.1 and 1.1.0 with Blood 0.0.22 on a 12-core Apple M2 Max with 32 GiB of memory. We ran `tools/blood bench --samples 9` three times per version, alternating which version ran first in each pair. Each cell gives the median of the three run medians in milliseconds, followed by their range.

| Operation | 1.0.1, ms | 1.1.0, ms |
| --- | ---: | ---: |
| APIC step | 3.770 (3.766–5.438) | 3.877 (3.859–3.921) |
| 98% FLIP step | 4.421 (3.634–4.632) | 4.363 (3.855–4.830) |
| Step with strain viscosity | 3.563 (2.071–3.837) | 1.271 (1.241–2.473) |
| Surface reconstruction | 8.528 (6.645–10.108) | 6.750 (6.452–10.188) |
| Volume index with field copy | 0.196 (0.189–0.261) | 0.202 (0.194–0.318) |
| Serial exposure, 96 × 60, two rays per pixel | 5.200 (4.911–21.072) | 6.859 (6.855–9.133) |
| RGB PNG, 320 × 200 | 0.082 (0.080–0.089) | 0.080 (0.078–0.088) |

Other workloads were using the CPU throughout the comparison. All seven ranges overlap. In particular, serial exposure varied more than fourfold across the three runs of 1.0.1. These measurements cannot establish a speedup or a regression. For a local comparison, repeat the paired runs on an idle machine with the same compiler and power settings. The raw logs include the 95th percentile and peak process memory.

## Software and hardware checks

We compiled all five [1.0.1 demo clients](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.0.1/demos) unchanged against the 1.1 libraries on macOS arm64. The 1.0.1 host exports linked and both [original README examples](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.0.1/README.md#use-the-solver-independently) ran, including the 640 × 400 render. The 1.1 workspace passed **301 tests** in each of three native configurations with the verdict cache disabled. We ran the optimized guarded build, AddressSanitizer and UndefinedBehaviorSanitizer separately. The pinned test dependencies produced lint advisories. Repository code produced none. Linux arm64 also passed all 301 guarded tests and all 269 tests from the unpacked two-library ZIP. The generated Linux header matched the output of the 1.0.1 bindings byte for byte.

- The [workspace tests](../render/workspace_tests.blood) put a budget of zero heap allocations and zero buffer copies around a warmed serial surface refresh, exposure, denoising, development and PNG encode for each preset. Separate tests cover secondary indices and textures. Changing capacity, running a custom shader that allocates, rebuilding optional maps or using pooled scheduling can allocate. The limits concern Blood-managed buffers.
- [Archived files](../fluid/legacy_tests.blood) were generated with the actual 1.0.1 writer. The test decodes DLG1/2 and WET1/2 and reserializes CKP1/2 byte for byte. The weighted CKP3 extension needs 1.1 or later. Frame coordinates are quantized. Checkpoints require matching external configuration and boundary state.
- On Apple M2 Max, native Metal and WebGPU dispatches matched on the tested classifier cases (1, 5 and 52 active blocks) and four RGBA probes. Two fixed-point WGSL splats occupied 15 nodes, with total Q16.16 mass 131072 and vertical momentum −65536. A browser test also checked orbit and reset. The [shader sources](../extras/gpu/shaders.blood) implement a preview, classification and a transfer example. The browser orbits a captured field. The simulator in Blood’s GPU package checks dispatch mechanics and cannot substitute for executing the [WGSL](https://www.w3.org/TR/WGSL/) or Metal shader on hardware.
- The [release gate](../tools/verify-release.sh) checks the lockfile, lint exit status, guarded native suite, numerical cases, moving-image comparison, preview export, unpacked ZIP, README examples and optional Python wrapper. [CI](https://github.com/orderandchaos-mkII/deluge-blood/actions/workflows/ci.yml) runs it on Linux x86-64 and arm64. Both main-branch jobs include all twelve thin-slice cases and the coarsest square reservoir. Set `FULL_SPAN=1` to run all six square cases locally. The x86-64 job also instantiates the Wasm module and calls all six Blood exports, including an undersized buffer, checkpoint continuation, mesh and image output.
- The standalone [Wasm file](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/deluge.wasm) checks with SIMD enabled and has no unresolved imports. In Node, the small tank example returned 150 markers, a 7,476-byte binary PLY and a 16 × 12 RGB image, matching the native binding counts. The test checks lengths, signatures and colour variation. It does not require cross-platform identity of every pixel.
- Numerical agreement tests compare deterministic paths within the same build. They do not promise binary-identical images or trajectories across compiler versions, architectures or different input orderings.

From a full checkout with Blood 0.0.22 and Clang installed, run the following checks in sequence. The full dam-break pass includes the 48-cell cases.

```sh
FULL_DAM=1 FULL_SPAN=1 tools/verify-release.sh
BLOOD_NO_VERDICT_CACHE=1 tools/blood test --engine native --asan
BLOOD_NO_VERDICT_CACHE=1 tools/blood test --engine native --ubsan
tools/blood bench --samples 9
```
