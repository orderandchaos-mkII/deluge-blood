# Deluge

Deluge is a 3D fluid simulation and rendering library written in [Blood](https://blood-lang.org/). The [solver](fluid/) runs independently of the [renderer](render/). Both use native Blood code for all numerical and optical calculations.

[Use the library](#use-the-solver-independently) · [Run the demo](#reproduce-the-experiments) · [Validation](#3-validation-against-a-collapsing-column) · [Elevator case study](#4-case-study-in-cinematography)

## Abstract

We examine how particle transfer, free-surface reconstruction and light transport affect the appearance of a breaking liquid sheet. The first experiment compares a collapsing water column with laboratory measurements. The second uses the same solver to model a flood in an elevator lobby, where liquid strikes recessed walls, displaces a chair and reaches a camera close to the floor.

At 24 cells across the initial column, a 98% FLIP blend predicted two measured front-travel intervals within 2%. The normalized column height at the later observation was 0.474 against 0.500. Refinement improved the longer travel interval while increasing the height discrepancy. In the cinematic case, 579 substeps produced 1,330,291 markers. An area threshold on the camera shield fixes the first coherent lens strike at 21 seconds in a 24-second cut. The pivot constraint on the chair, the shape of the crest and the height discrepancy in the validation case limit the conclusions.

![Nine frames from the elevator demo. Liquid escapes from the left lift, splashes up both walls, turns the right chair and covers the lens.](docs/contact-sheet.jpg)

*Figure 1. The elevator demo at 24 frames per second. Read left to right, then top to bottom. Each label gives the elapsed time and zero-based frame number. The last row brackets [lens contact at 21.00 s](#44-time-mapping-and-lens-contact).*

## Reproduce the experiments

Use [Blood 0.0.22](https://github.com/anomalyco/blood) and Clang. The launcher selects the installed compiler. On Apple Silicon with Apple Clang 16 it substitutes the Darwin stack probe in a temporary LLVM module to resolve the `_inline-asm` link error. It leaves the installed toolchain intact.

```sh
tools/blood check
tools/blood lint
tools/blood test --engine native
tools/blood run dam.main --release -- 24 120 0.98
demos/elevator/render.sh
```

Run these commands from the repository root. The [elevator driver](demos/elevator/render.sh) builds the demo, simulates the release, deposits spray, calibrates lens contact and traces the frames. It writes a verified **24-second, 24 fps** movie to `output/Deluge.mp4`. Allow about 3 GiB of temporary storage. The shell coordinates the stages. FFmpeg with libx264 filters, encodes and decodes the final movie for verification. Set `FFMPEG` to the executable path if needed.

The demo runs with geometric scenery and silent output on a clean checkout. Figure 1 uses a local background image projected onto that geometry. To use your own image, put it at `reference/01.png`. For sound, pass a local WAV from the demo directory as the only argument, for example `demos/elevator/render.sh demos/elevator/score.wav`. The source image, sound recording, movie and simulation caches stay local.

Each run prints its directory under `.work/`. It retains measurements, the camera timeline and stage timings. Set `KEEP_CACHE=1` to keep particle states, coating maps and PNGs. Run [`demos/elevator/contact.sh`](demos/elevator/contact.sh) after a render to produce `output/Deluge-contact.jpg` using FFmpeg's drawtext filter. Set `FONT` to a monospace font file if necessary.

## 1. Library boundary

| Package | Responsibility |
| --- | --- |
| [deluge](fluid/) | Grid and particles, pressure, transfers, moving solids, diffusion, surface reconstruction, spray, wall film and cache interpolation |
| [optics](render/) | Field traversal, dielectric interfaces, rigid instances, droplet intersections, lighting, camera integration and PNG I/O |
| [dam](demos/dam_break/) | Release geometry, measurements and CSV output |
| [elevator](demos/elevator/) | Inlet profiles, solids, plate calibration, wetting receivers, lighting and timing |

### Use the solver independently

Copy `fluid/` into a Blood workspace next to a client directory named `tank/`. All names below refer to this separate workspace. Put `Workspace { members: ["fluid", "tank"] }` in its `workspace.blood`. The two files below constitute a headless client.

**`tank/package.blood`**

```blood
Package {
    name: "tank"
    entry: "tank.main"
    deps: [Dep { name: "deluge" }]
}
```

**`tank/main.blood`**

```blood
namespace tank

pub fn main() {
    let grid = deluge.Grid.new(0.20, 0.60, 0.30, 0.01)
    let water = deluge.Solver.new(grid, grid.capacity(0.004), deluge.Options { transfer: .Apic })
    let column = deluge.bounds(0.0, 0.05, 0.10, 0.20, 0.10, 0.20)
    water.fill(column, 0.0, 0.0, 0.0)
    let initial = water.volume()
    for _ in 0..16u64 {
        let dt = std.num.min(0.002f32, water.step_bound(water.speed(), 0.75))
        water.step(dt)
    }
    assert initial > 0.0 && water.volume() == initial && water.wet > 0
}
```

Run `blood run tank.main --release` with the configured compiler. The grid uses metres, positive z up, x centred on zero and y starting at the back wall. A box takes its centre followed by its three full extents. `capacity` reserves marker storage and allows growth. Keep the particle order stable when associating APIC gradients or tracking contacts. Use `grid.obstacle(mut water.solid, box)` before filling. The time-step estimate should include the largest planned inlet speed.

The serial call mutates only the solver. For pooled execution, call `water.step_parallel(dt)` inside `provide { std.tasks.PoolTasks } { ... }`. The tagged `Transfer` alternatives are `.Pic`, `.Flip { fraction: 0.98 }` and `.Apic`. An application with another particle source can supply interleaved xyz coordinates in metres to [`deluge.reconstruct`](fluid/field.blood). Its typed errors distinguish invalid input from excess grid size. [The elevator view](demos/elevator/cinematography.blood) shows how to pass a field into the independent renderer.

## 2. Numerical methods

### 2.1 Momentum transfer and projection

Each initially full cell contains eight equal-volume markers. Positions and velocities are single precision. The clock and dot-product accumulation use double precision. The [staggered grid](fluid/grid.blood) stores normal velocities on faces, with pressure and occupancy at cell centres. For each component, trilinear weights transfer particle momentum to grid faces. Empty faces next to liquid receive extrapolated values where possible. Solid faces carry prescribed normal speeds and tangential ghost samples impose free slip.

Let $I_p$ interpolate the grid at marker $p$, $u^0$ denote the grid velocity before forcing, and $u^+$ the projected field. With FLIP fraction $b$ the velocity update is

$$
v_p^+ = (1-b) I_p u^+ + b \left[v_p^0 + I_p(u^+ - u^0)\right].
$$

A small PIC component damps particle noise. The driver can reduce the effective blend near the floor. The solver limits component travel to 0.97 cells per step and advects with the interpolated grid velocity plus an optional fraction of the subgrid residual. The [affine transfer](fluid/affine.blood) instead carries three velocity gradients per marker, evaluating the local affine field at each face and differentiating the interpolant on return. Its basis follows [Jiang et al., 2015](https://www.math.ucdavis.edu/~jteran/papers/JSSTS15.pdf) and [Jiang, Schroeder and Teran, 2017](https://arxiv.org/abs/1603.06188). A reproduced linear field is a narrower test than global angular-momentum conservation with boundaries.

The [pressure solve](fluid/pressure.blood) uses the scaled unknown $q=\Delta t\,p/(\rho h)$. Each row has the number of open faces on the diagonal and $-1$ for each liquid neighbour. Air takes zero pressure. Prescribed wall flux enters the right-hand side. The base case cancels the unscaled sum of outgoing face velocities. The cinematic case adds a bounded expansion term where marker density exceeds 1.045 times nominal. This correction affects local divergence.

Following [Bridson’s fluid simulation notes and PCG reference](https://www.cs.ubc.ca/~rbridson/fluidsimulation/), a warm-started conjugate-gradient iteration uses modified incomplete Cholesky with modification factor 0.97. It stops at the greater of absolute RMS tolerance and relative tolerance times initial RMS, on breakdown, or at the iteration limit. The reported final RMS measures the recursively updated linear residual. A fully enclosed liquid component may require a pressure gauge. The demos use an open free surface.

The [optional diffusion operator](fluid/viscosity.blood) is an explicit face-centred Laplacian. The step bound combines a velocity and gravity displacement limit with $\nu\Delta t/h^2 \le 0.162$. Here $\nu$ is kinematic viscosity in m²/s. The demo uses zero explicit viscosity. Grid transfer, contact drag, finite resolution and surface filtering all affect apparent thickness. For highly viscous liquids, see the implicit variational approach of [Batty and Bridson, 2008](https://www.cs.ubc.ca/~rbridson/docs/batty-sca08-viscosity.pdf).

### 2.2 Reconstructing and tracing liquid

The [field builder](fluid/surface.blood) sorts positions into spatial bins while preserving source IDs. Weighted neighbourhood covariance estimates the orientation of thin sheets. Regularization limits degeneracy and determinant normalization preserves individual kernel volume. The method adapts [Yu and Turk’s anisotropic reconstruction](https://faculty.cc.gatech.edu/~turk/my_papers/particle_surfaces_tog.pdf). The sampled density is a sum of compact kernels proportional to $\max(0,1-r^2)^3$. The level is relative to the expected density of eight markers per cell. Kernel normalization alone cannot conserve the volume enclosed by a thresholded surface.

The [volume index](render/volume.blood) skips empty regions at 16, 4 and 1 cell scales. Restriction of a trilinear field to a ray is cubic. Splitting the interval at stationary points exposes two crossings even when the endpoints have the same sign. The renderer searches in increasing distance for the first crossing. Relevant precedents include [Marmitt et al., 2004](https://www.sci.utah.edu/~wald/Publications/2004/iso/IsoIsec_VMV2004.pdf) on voxel roots and [Wald et al., 2005](https://www.sci.utah.edu/~wald/Publications/2005/IsoSurfaceRT/download/wald_TVCG05.pdf) on traversal. Our index uses regular blocks.

The [optics kernel](render/light.blood) samples a GGX micro-normal, evaluates unpolarized Fresnel reflection and Snell refraction, and follows the transmitted path through successive surfaces. Total internal reflection redirects the ray. For a homogeneous path of length $d$, each channel transmits $T_c(d)=\exp(-\sigma_c d)$. See [PBRT on specular interfaces](https://www.pbr-book.org/4ed/Reflection_Models/Specular_Reflection_and_Transmission) and [transmittance](https://www.pbr-book.org/4ed/Volume_Scattering/Transmittance). An estimate of incident light along two directions modulates a single in-scattering term, influenced by [Lokovic and Veach’s deep shadow maps](https://lightfield.stanford.edu/papers/deepshadows/). Reflection samples the scene with a short occlusion query. These approximations omit full multiple scattering and recursive caustics.

### 2.3 Spray, spreading and retained pigment

[Spray](fluid/spray.blood) samples the fast interface, advances secondary droplets under drag and gravity and resolves the first crossing of a finite receiver. A camera-space tile index bounds candidate droplets for [moving sphere intersections](render/droplets.blood). Entering and exiting a spherical bead gives an analytic optical chord. The bulk field is sampled once per frame. Shutter sampling applies to the moving beads.

[Wall contacts](fluid/walls.blood) also track primary marker arrivals. Each footprint expands over four samples with an oblique stretch and satellite spots. A subcycled finite-volume pass drains mobile liquid down the panel, while a persistent mask records the retained stain. The representation draws on [surface droplet flow](https://faculty.cc.gatech.edu/~turk/my_papers/shallow_water_drops.pdf) and [structured surface wetting](https://ep.liu.se/en/conference-article.aspx?Article_No=3&issue=7&series=ecp). Spray and pigment are one-way visual models. Their mass is not subtracted from the bulk.

## 3. Validation against a collapsing column

We repeat the rectangular plane-symmetric case of [Martin and Moyce, 1952, Part IV, Tables 2 and 6](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf). The station choices and reference reduction follow [FieldCraft’s independent benchmark protocol](https://github.com/tangency-labs/fieldcraft/tree/develop/tests/oracle/dam-break-martin-moyce). Deluge uses its own three-dimensional solver. The column has base $a=57.15$ mm, initial height $2a$, gravity 9.81 m/s², a dry bed and an eight-cell span with slip walls. Span changes with resolution. This study approximates a planar release.

Define $Z=y_{tip}/a$, $H=z_{top}/(2a)$, $\tau=t\sqrt{g/a}$ and $T=\sqrt{2}\,\tau$. Release-time ambiguity motivates measuring travel between stations. Interpolate the first crossing of each station linearly in the sampled $(Z,T)$ trajectory. Subtract $T(1.44)$ from $T(3.00)$ and $T(4.11)$. The reference for $H(1)$ is interpolated from the experimental height series.

| Transfer | Cells per $a$ | Markers | ΔT to 3.00 | ΔT to 4.11 | H(1) | H(2) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Experiment | | | **1.320** | **2.140** | **0.806** | **0.500** |
| FLIP 0.98 | 12 | 18,432 | 1.274 | 2.026 | 0.801 | 0.483 |
| FLIP 0.98 | 24 | 73,728 | 1.346 | 2.110 | 0.800 | 0.474 |
| FLIP 0.98 | 48 | 294,912 | 1.391 | 2.144 | 0.801 | 0.467 |
| APIC | 12 | 18,432 | 1.296 | 2.054 | 0.800 | 0.488 |
| APIC | 24 | 73,728 | 1.378 | 2.139 | 0.800 | 0.472 |
| APIC | 48 | 294,912 | 1.385 | 2.136 | 0.801 | 0.467 |

At 24 cells, FLIP arrival errors were +1.95% and −1.40%. APIC was closer on the longer interval, with −0.03% error, while its shorter interval was 4.40% late. Neither transfer converged monotonically across all four measurements. The front statistic uses the leading marker plus a quarter-cell offset, making it sensitive to a single detached particle. The column measurement averages per-strip maxima in the first cell next to the back wall. The CSV includes alternative bulk-front and mass-depth estimates. Constant particle count fixes nominal volume by construction and cannot diagnose local compression.

```sh
mkdir -p .work/dam
tools/blood build dam.main --opt 3 -o .work/dam/measure
for transfer in 0.98 apic
do
    for n in 12 24 48
    do
        .work/dam/measure "$n" 120 "$transfer" > ".work/dam/$transfer-$n.csv"
    done
done
```

These commands regenerate all six measurement series in `.work/dam/`. The [measurement code](demos/dam_break/main.blood) samples every 0.025 units of $\tau$. Use columns `Z_tip` and `T` for crossings, and `H` at `tau=1` and `tau=2`. The [analytic optics tests](render/light_tests.blood) cover Beer attenuation, a slab illuminated from two directions, Fresnel limits, moving droplets and localized wall tint. [Intersection tests](render/volume_tests.blood) compare sphere chords against geometry and exercise roots hidden between same-sign endpoints.

## 4. Case study in cinematography

### 4.1 Set and boundary conditions

The demonstration adapts the elevator sequence in Stanley Kubrick’s *The Shining* (1980). A clean frame and eleven supplied views established the fixed composition, the order of the splashes, the recessed walls and the displaced chair. Only the clean view supplies pixels to the renderer. The camera projects it onto the set geometry. Secondary rays can sample a different point on that geometry. Every liquid surface, airborne droplet, wall deposit and moving chair is computed in Blood.

The [July 1980 post-production script, pages 14–15](https://www.archiviokubrick.it/opere/film/shining/script/shining-ppscript.html) specifies the left lift, the corridors on both sides and a final surge into the lens. [Leon Vitali’s account](https://www.yahoo.com/entertainment/stanley-kubrick-made-lifts-bleed-shining-091221488.html) describes the leak before the doors opened and the use of four camera positions. [The Elstree Project](https://theelstreeproject.org/the-shining-at-elstree/) locates the shot at the studio water tank. Effects technician George Gibbs recalled preparing 5,000 gallons. That is a preparation quantity. The amount released in a single take, tank dimensions and exact camera settings remain uncertain.

The [set model](demos/elevator/set.blood) widens behind the two visible wall returns. For the first 1.16 m the half-width is 2.86 m. It contracts to 1.795 m and then opens in three steps. The fluid can enter the hidden pockets, turn the corners and strike the radiators. A low leading sheet crosses the floor as the left door opens. The two side releases follow their own velocity histories. All three feed **one pressure solve**. The [inlet profiles](demos/elevator/inlets.blood) prescribe flux directly. This replaces an unobserved tank and plumbing system.

| Quantity | Take used in Figure 1 |
| --- | --- |
| Camera | Fixed 6.55 m from the doors, 0.588 m high, protective screen 0.24 m ahead of the pupil |
| Left door | 0.532 m opening over 0.293 simulation seconds, right door closed |
| Bulk solve | 38 mm cells, 0.995 FLIP fraction, 0.92 displacement target, 0.245 residual advection, 0.078 floor drag |
| Acceleration | 23.6 m/s² effective gravity for the shot, 9.81 m/s² in the dam test and on the wet walls |
| Surface | 2.14 samples per cell, kernel radius 1.17 cells, level 0.419, floor-connected depth filtering |
| Liquid | Index 1.346, RGB extinction (22.7, 93, 117) m⁻¹, roughness 0.165, nine-interface limit |
| Camera sampling | 960 × 540, six primary samples per pixel, 24 frames/s, 576 frames |
| Cached simulation | 176 states at 192 Hz, 579 substeps, 1,330,291 markers and 9.124 m³ nominal injected volume at the last cached state |
| Surface events | 198,064 primary contacts, 4,576 spray impacts, 17,851 airborne drops remaining at cache end, 315 wall texels/m |

The [solver driver](demos/elevator/main.blood) writes per-state substep counts, peak speeds, pressure residuals, angular velocity and impulse to `measurements.csv`. The [wall pass](demos/elevator/deposition.blood) records primary and airborne contacts and their distribution over the walls in `deposition.csv`. Volume is the marker count multiplied by $(h/2)^3$. The volume in the table includes cache states beyond the cut.

The higher acceleration is an artistic fit. In trials at 9.81 m/s², the side jets rose above the transom and remained in the frame too long. At 27 m/s², the left crest collapsed early. Inlet timing and momentum also changed across trials, so the comparison cannot isolate gravity’s contribution. The simulation explores the framing and timing of a practical effect. It cannot estimate the hydraulic parameters used on set.

With these [optical settings](demos/elevator/cinematography.blood), path-only RGB transmission at 1 cm is (0.797, 0.395, 0.310). At 10 cm it is approximately (0.103, 0.000091, 0.0000083). Thin edges therefore reveal the doors while the deeper core appears dark. The numbers describe a coloured effects liquid and have no biomedical interpretation.

### 4.2 Displaced furniture

The right chair is a compound moving obstacle on a vertical pivot. Before projection, each exposed horizontal face receives the normal component of $\omega\,\hat z\times(x-x_0)$. After projection, summing the moment of the face impulses gives

$$
\Delta L_z = \rho h^3 \sum_f q_f \ell_f,
\qquad
\ell_f = \big[(x_f-x_0)\times n_f\big]_z ,
$$

where $n_f$ points from liquid to solid. The [pivot integrator](fluid/body.blood) applies dry friction, implicit angular damping and travel stops. The next step rasterizes the new pose and ejects markers swept by the boundary. The solver and [textured chair](demos/elevator/upholstery.blood) share the recorded angle. The chair turns about 34.4° by the lens cue. To reuse this coupling, create one `deluge.Pivot` with a positive moment of inertia and add resting boxes to `pieces`. Call `pivot.place(mut water)` before filling and before each solver step, then `pivot.advance(water, dt)` after projection. The convenience API owns the solver’s moving-face list and supports one pivot. The approximate visual mesh includes rounded cushions and a raked back, while collision uses boxes.

This partitioned method exchanges one pressure impulse per substep. [Batty, Bertails and Bridson, 2007](https://uwspace.uwaterloo.ca/items/f5cb877f-1b56-4ff5-81d9-f7473a5e7f1a) give a variational treatment that solves the coupled system. The pivot here restricts motion to yaw. It cannot predict unconstrained translation, flotation or overturning. [Tests](fluid/body_tests.blood) check signed torque, opposing tractions, prescribed face speed, static cell preservation and friction.

### 4.3 Spreading on the return walls

The close-up shows a continuous wash on the inside face of a recess and finer drip trails on the wall behind it. The [receiver layout](demos/elevator/deposition.blood) gives each face a separate local coordinate. Bulk contact supplies the normal and tangential velocities. Grazing contact leaves a swept track. At the inner edge, a sampled fraction of the impacts launches adherent rivulets and another fraction ejects drops towards the back wall. Gravity, drag and finite-panel intersection determine which drops arrive. Retained pigment remains after the mobile film has drained. The proportions and drag are fitted, and the model omits absorption into the substrate.

### 4.4 Time mapping and lens contact

The [calibration pass](demos/elevator/time.blood) traces a 96 × 54 grid of pinhole rays through the reconstructed liquid close to the camera. We define first visible impact as at least 1.2% of these rays crossing a bulk surface within 88 mm of the shield on its scene side. This excludes the earlier, low strike on the base and ignores isolated spray. Eleven bisections of the bracketing sample interval locate the crossing. This event definition makes the timing repeatable. It is a chosen visual threshold.

Let $n$ be a zero-based output frame and $c$ the measured contact sample. The first 36 frames hold the dry view. Subsequent frames use $s(n)=1+(n-36)(c-1)/468$. Here $c=134.14209$, equivalent to 0.69866 simulation seconds. The camera reaches that state at frame 504, **21.00 s** into the cut. Playback slows physical motion by approximately 28.1×. The final visible state is sample 154.341. Extra cache states provide headroom for calibration. The last three seconds continue through the advancing liquid.

[Temporal sampling](fluid/interpolate.blood) interpolates stable marker identities in 3D **before** surface construction. New markers enter through the inlet in append order. A sorted merge matches airborne drops and ramps the projected area of births and deaths. Wall density is interpolated in surface coordinates. The tracer samples the aperture at each exposure. The calibration pass writes the state and chair angle of all 576 exposures to `timeline.csv` and the near-camera coverage during the approach and impact to `guard.csv`.

The main visible discrepancies are the narrow side jets and the shape of the central crest. The simulated wash can also rise farther up the return than in the close-up. The reference images constrain appearance but do not provide a measured velocity field or ground-truth pressure.

### 4.5 Inspect or resume the take

```sh
mkdir -p .work
tools/blood build elevator.main --opt 3 -o .work/elevator
.work/elevator simulate .work/shot 38 176
.work/elevator coat .work/shot 176 315
.work/elevator cue .work/shot 176 2.14
.work/elevator look .work/shot 90.5 .work/crest.png 960 6 2.14
.work/elevator walls .work/shot 132 .work/walls.png 960 6 2.14
.work/elevator sequence .work/shot .work/impact 502 518 960 6 2.14
```

The last three arguments specify width, primary samples per pixel and field samples per solver cell. Use the same field resolution for calibration and exposure. The `walls` view hides the liquid and spray so that deposits can be inspected. The `sequence` interval is zero-based and excludes its upper endpoint. PNG filenames count from one, so frame 504 is `0505.png`. The [position cache](fluid/frames.blood) quantizes each axis independently to 16 bits. The [wetting cache](fluid/wet_cache.blood) stores a compressed, checksummed wall map and live drops. A separate pose file records the chair angle.

## 5. Performance and relation to recent work

Blood’s tagged transfer modes keep incompatible parameters out of the same value. The parallel step borrows disjoint particle batches after projection. A separate barrier finishes affine gradients before the positions move. Reconstruction assigns disjoint output slabs and preserves accumulation order. Four-lane SIMD classifies voxel corners. A warmed serial APIC step has an allocation and copy budget of zero in the [regression test](fluid/concurrency_tests.blood).

For the 24-second cut in Figure 1, the bulk solve took 34.4 s and wall deposition took 10.5 s. With those states cached, the build and contact calibration took 2 s, tracing the 540 exposures on 12 Apple Silicon workers took 671 s, and encoding and decode verification took 9 s. These stage measurements sum to **12 min 7 s**. The dry opening reuses the first exposure for 36 additional frames.

### 5.1 Parallel execution

Two trials measured the effect of parallel work on the same Apple Silicon machine with 12 workers and Blood 0.0.22 at `--opt 3`. The [earlier revision](https://github.com/orderandchaos-mkII/deluge-blood/tree/ff5414e) provides the rendering baseline. The [parallel implementation](https://github.com/orderandchaos-mkII/deluge-blood/tree/04454bc) partitions particle updates into batches of up to 4,096 and field construction into slabs.

| Workload | Baseline median | Revised median | Trials |
| --- | ---: | ---: | ---: |
| 24-cell dam break through sample 64, serial vs pooled gathering | 1,101 ms | 884 ms | 7 |
| Frame 86, field load and construction | 2,300 ms | 382 ms | 5 |
| Frame 86, volume indexing | 423 ms | 28 ms | 5 |
| Frame 86, complete exposure | 4,123 ms | 1,799 ms | 5 |

Pooled gathering reduced elapsed time by 19.7% for 73,728 markers over 104 substeps. All numerical CSV columns agreed. The pressure iteration and initial scatter remain serial. The rendering trial used a separate 26 mm simulation with 1,477,000 markers, a 409 × 521 × 353 field and four primary samples per pixel at 960 × 540. Each pair produced byte-identical PNGs. Both scheduling and SIMD changed in the indexing test, so it does not isolate the contribution of either one.

### 5.2 Related work

| Research | Relevance and remaining distinction |
| --- | --- |
| [Wētā, Loki, 2022](https://www.wetafx.co.nz/assets/Uploads/PDFs/2022-Loki-A-Unified-Multiphysics-Simulation-Framework-for-Production.pdf) | Production reference for separating physical scales and rendering data. This implementation uses a uniform grid and a one-way spray pass. |
| [Ando and Tsuruno, 2011](https://ryichando.graphics/sheetflip/index.html) | Thin-sheet retention motivates anisotropic kernels. Deluge has no particle reseeding or topology repair. |
| [Zhao, Shinar and Schroeder, 2024](https://doi.org/10.1111/cgf.15181) | Their learned signed-distance reconstruction tackles surface noise and temporal coherence. The current renderer traces a density level directly and requires no training data. |
| [Adaptive Phase-Field-FLIP, 2025](https://animation.rwth-aachen.de/media/papers/94/2025-Siggraph-Adaptive_Phase_Field_FLIP.pdf) | An alternative for large two-phase domains. Air in this version enters as a pressure boundary. |
| [Braun et al., ST-FLIP, 2026](https://www.vci.rwth-aachen.de/publication/05101/) | Spatiotemporal transfer can reduce the number of pressure solves. Deluge uses displacement-limited substeps and spatial transfers. |
| [Wretborn, Stomakhin and Batty, 2026](https://alexey.stomakhin.com/research/unifluids.html) | A unified treatment of bulk and dispersed phases supplies a comparison for the separate spray model and its missing feedback. |
| [Li et al., projected specular manifolds, 2026](https://doi.org/10.1145/3842514) | Differentiable specular transport could support inverse fitting of optical parameters. The present tracer evaluates forward paths only. |

The current evidence supports repeatable forward simulation, tested geometric and optical kernels, and a measured comparison against a physical release. Ranking solvers would require common scenes, hardware, accuracy targets and a controlled comparison of rendering cost.
