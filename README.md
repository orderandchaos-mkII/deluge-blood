# Deluge

[![CI](https://github.com/orderandchaos-mkII/deluge-blood/actions/workflows/ci.yml/badge.svg)](https://github.com/orderandchaos-mkII/deluge-blood/actions/workflows/ci.yml)
[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](LICENSE)

Deluge is a native 3D fluid simulation and raytracing library for [Blood](https://blood-lang.org/), built with zero external dependencies across two core packages: **`deluge`** (`fluid/`, PIC/FLIP/APIC free-surface fluid physics) and **`optics`** (`render/`, our own dielectric raytracer, caustic photon mapper, volumetric whitewater shader, AOV/SVGF denoiser, and HDR/PNG pipeline).

### v1.0.0 Showreel

[![Deluge + Optics v1.0.0 Showreel — click to download/watch Deluge-v1.0-Showreel.mp4 (960x540 @ 24fps, 30.5s)](docs/v1-showreel-contact.jpg)](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.0.1/Deluge-v1.0-Showreel.mp4)

**[Download / Watch `Deluge-v1.0-Showreel.mp4` (30.5 s, 960×540 @ 24 fps, H.264 BT.709)](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.0.1/Deluge-v1.0-Showreel.mp4)** — every frame simulated by `deluge` and raytraced + SVGF-denoised + `AgX`/`ACES`-tonemapped natively by `optics`.

| Clear water | Amber liquid | Thick black oil |
| :---: | :---: | :---: |
| [![Clear liquid rising into a thin crown](docs/water.png)](docs/water.png) | [![An amber sheet spreading across the grid](docs/amber.png)](docs/amber.png) | [![A glossy, viscous black mound](docs/oil.png)](docs/oil.png) |
| 0.000001 m²/s | 0.007 m²/s | 0.087 m²/s |

Each image shows the same initial drop and pool after **146 ms**. Kinematic viscosity controls the motion. Absorption, scattering, refraction and roughness control the appearance. These are illustrative settings.

[Getting started](#getting-started) · [API Guide](API.md) · [Path to v1.0](ROADMAP.md) · [Changelog](CHANGELOG.md) · [Solver](#use-the-solver-independently) · [Rendering](#render-a-particle-cloud) · [Quality settings](#control-cost-and-appearance) · [Numerical methods](#2-numerical-methods) · [Validation](#3-validation-against-a-collapsing-column) · [Performance](#4-performance-and-related-work) · [License](#license)

<details>
<summary>v1.0.0 clips contact sheet: refractive caustics & glass tank, 6-DOF SDF whitewater, multi-phase TriMesh monolith, and live AOV/SVGF breakdown</summary>

![Twelve rendered frames showing refractive floor caustics in a dielectric glass aquarium, a plunging 6-DOF SDF sphere with unified whitewater, two-phase flow around a faceted TriMesh monolith, and an open-outflow waterfall with World Normal, Linear Depth, and SVGF AgX wipes.](docs/v1-clips-contact.jpg)

</details>

<details>
<summary>Earlier showcase contact sheet: 6-DOF rigid splash, non-Newtonian rheology, surface tension and HDR SkyMap / AgX tonemapping</summary>

![Twelve rendered frames showing 6-DOF rigid-body splash coupling, Carreau vs Bingham rheology, surface-tension crown breakup, and HDR sunset SkyMap tonemap wipes.](docs/showcase-contact.jpg)

</details>

<details>
<summary>Contact sheet of a free-surface flow with spray and wall deposits</summary>

![Nine rendered frames showing a liquid sheet breaking into droplets, spreading over a floor and splashing against walls.](docs/contact-sheet.jpg)

</details>

## Getting started

Add `deluge` (and optionally `optics`) directly from GitHub with `blood pkg add`, download the standalone library archive from [Releases](https://github.com/orderandchaos-mkII/deluge-blood/releases), or clone the repository. Use [Blood 0.0.22](https://github.com/anomalyco/blood) and Clang. See [API.md](API.md) for the recommended v1-track API and [ROADMAP.md](ROADMAP.md) for the path to `v1.0.0`.

```sh
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.0.1 --name deluge --path=fluid --caps=Scheduler
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.0.1 --name optics --path=render --caps=Scheduler
blood pkg lock
```

Or declare them directly in `package.blood`:

```blood
deps: [
    Dep { name: "deluge", source: .Git { url: "https://github.com/orderandchaos-mkII/deluge-blood.git", tag: "v1.0.1", path: "fluid" }, caps: [.Scheduler] }
    Dep { name: "optics", source: .Git { url: "https://github.com/orderandchaos-mkII/deluge-blood.git", tag: "v1.0.1", path: "render" }, caps: [.Scheduler] }
]
```

Run the workspace verification gate from the repository root:

```sh
tools/blood check
tools/blood lint
tools/blood test --engine native
tools/verify-release.sh
```

The [launcher](tools/blood) selects the installed compiler. On Apple Silicon with Apple Clang 16 it substitutes the Darwin stack probe in a temporary LLVM module to resolve the `_inline-asm` link error. It leaves the installed toolchain intact.

The [standalone demos and run instructions](demos/README.md) come with the full repository. The library archive contains the two packages, their tests, the workspace manifest and the compiler launcher.

## 1. Library packages

| Package | Provides | Dependencies |
| --- | --- | --- |
| [`deluge`](fluid/) | Native `Particle.SoA` PIC/FLIP/APIC + support-adaptive APIC, parallel Z-slab deposition & Red-Black Multigrid/MIC(0) projection, multi-phase buoyancy/viscosity/color transport, narrow-band adaptive reseeding, Newtonian & non-Newtonian strain viscosity, surface tension, vorticity confinement, open outflows, unified `Whitewater` (spray/foam/bubbles), 1-DOF `Pivot` & 6-DOF analytic/CSG/mesh `ShapeSdf` `RigidBody` coupling, OBJ/PLY I/O, `DLG2`/`WET2`/`CKP2` zstd codecs and typed field-level errors/effects | Blood standard library (`verify` test-only) |
| [`optics`](render/) | Exact hierarchical integer DDA volume traversal, 4-ray SIMD `Ray4` packet BVH/Volume tracing, AABB & `TriMesh` BVH, dielectric liquid & glass transport, light-traced refractive caustics, native volumetric whitewater foam shading, `.pfm`/`.hdr` equirectangular `SkyMap`, AOV buffers (beauty/albedo/normal/depth/variance), SVGF variance-guided A-Trous denoiser, `RenderWorkspace`, `Clamp`/`Reinhard`/`Aces`/`AgX` tonemapping, 8/16-bit PNG & HDR PFM | `deluge` and the Blood standard library (`verify` test-only) |
| [`deluge.cabi`](extras/cabi/) | Frozen v1.0 C11 (`0x0100_0000`, `--emit cdylib --emit-header`) & Wasm32 ABI surface + zero-dep Python `ctypes` wrapper (`deluge.py`) | `deluge`, `optics`, `abi` |
| [`deluge.gpu`](extras/gpu/) | Single-source Metal/WGSL/HLSL GPU layouts (`@derive(abi.*)`), fixed-point `atomic<i32>` WebGPU P2G shader, MSL/WGSL real-time dielectric raymarcher, `gpu.Gpu` compute host, WebGPU HTML5 exporter & native Apple Metal harness | `deluge`, `optics`, `abi`, `gpu` |

Deluge models incompressible free-surface flows on a uniform Cartesian grid with optional ghost free-surface tightening, capillary surface tension (`surface_tension`), RK2 midpoint advection (`Advection.Midpoint`), geometric V-cycle multigrid preconditioning (`Preconditioner.Multigrid`), support-adaptive APIC (`adaptive_apic`), narrow-band particle reseeding (`Solver.reseed`), vorticity confinement (`vorticity`), open outflow faces (`add_outflow`), multi-phase variable-density buoyancy/viscosity transport (`add_phase` / `fill_phase`), unified secondary `Whitewater` (spray/foam/bubbles), and Newtonian or non-Newtonian (`PowerLaw`, `Carreau`, `Bingham`) rheology in the coupled strain solver. Set rheology and viscosity independently of colour or opacity. A liquid with a known dynamic viscosity μ and density ρ has kinematic viscosity ν = μ/ρ.

### Use the solver independently

Copy `fluid/` into a Blood workspace next to a client directory named `tank/`. All names below refer to this separate workspace. Put `Workspace { members: ["fluid", "tank"] }` in its `workspace.blood`. The two files below constitute a headless client.

**`tank/package.blood`**

```blood
Package {
    name: "tank"
    entry: "tank.main"
    deps: [Dep { name: "deluge", caps: [.Scheduler] }]
}
```

**`tank/main.blood`**

```blood
namespace tank

priv fn simulate() -> deluge.Frame {
    let grid = deluge.Grid.new(0.20, 0.60, 0.30, 0.01)
    let options = deluge.Options {
        transfer: .Apic, viscosity: 0.000001,
        seeding: .Stratified { seed: 723, jitter: 0.72 }
    }
    let water = deluge.Solver.new(grid, grid.capacity(0.004), options)
    let column = deluge.bounds(0.0, 0.05, 0.10, 0.20, 0.10, 0.20)
    water.fill(column, 0.0, 0.0, 0.0)
    let initial = water.volume()
    for _ in 0..96u64 {
        let dt = std.num.min(0.002f32, water.step_bound(water.speed(), 0.75))
        water.step(dt)
    }
    assert water.particles.len() == 32000 && water.volume() == initial && water.wet > 0
    water.snapshot()
}

pub fn main() {
    let frame = simulate()
    assert frame.number == 96
}
```

Run `blood run --release tank.main` in the new workspace. If you use the compiler launcher above, copy `tools/` too and run `tools/blood run --release tank.main`. The example releases four litres of water into a tank with 1 cm cells. It checks the count of 32,000 markers and the nominal volume after 96 steps.

[Grid](fluid/domain.blood) dimensions are in metres. The x axis is centred on zero, y starts at the back wall and z increases upwards from the floor. `deluge.bounds` takes a centre followed by three full extents. Set static obstacles with `grid.obstacle(mut water.solid, box)` before filling.

### Configure the solver

| [`deluge.Options`](fluid/solver.blood) | Default | Effect |
| --- | --- | --- |
| `seeding` | `.Lattice` | Regular placement or `.Stratified { seed, jitter }` with a repeatable seed and jitter from 0 to 1 |
| `transfer` | `.Flip { fraction: 0.98 }` | Blend 98% FLIP with 2% PIC. Select `.Pic` or `.Apic` for the other transfer modes. |
| `advection` | `.Euler` | First-order particle advection or `.Midpoint` (RK2) |
| `preconditioner` | `.Mic` | Modified incomplete Cholesky or `.Multigrid` (3D geometric V-cycle) |
| `gravity` | `9.81` | Downward acceleration in m/s² |
| `acceleration` | `[0, 0, 0]` | Additional body acceleration along x, y and z in m/s² |
| `restitution` | `[0, 0, 0]` | Fraction of normal marker speed retained on rebound along each axis |
| `surface_tension` | `0.0` | Kinematic surface tension $\gamma/\rho$ in m³/s² |
| `ghost_surface` | `false` | Ghost-fluid free-surface diagonal tightening from local fill fraction |
| `viscosity` | `0.0` | Uniform kinematic viscosity in m²/s |
| `viscosity_model` | `.Component` | Independent velocity diffusion or `.Strain` for a coupled implicit solve |
| `rheology` | `.Newtonian` | Non-Newtonian constitutive model (`.PowerLaw`, `.Carreau`, `.Bingham`) for `.Strain` |
| `wall_friction` | `0.0` | Tangential stationary-wall penalty from free slip (0) to a fixed wall (1) during diffusion |
| `compression` | `0.0` | Strength of the density correction in the pressure solve |
| `residual_advection` | `0.0` | Fraction of the subgrid velocity residual used for advection |
| `floor_drag` | `0.0` | Additional damping near the floor |
| `max_iterations` | `60` | Iteration cap per linear solve |
| `relative_tolerance` | `0.001` | Residual tolerance relative to the initial RMS |
| `absolute_tolerance` | `0.000001` | Absolute RMS residual tolerance |

Use `step_bound` to limit the next time step. Include the fastest planned inlet velocity when estimating peak speed. Inspect `water.stats.iterations` and `water.stats.final_rms` after each step to monitor pressure convergence.

The serial `step` call mutates only the solver. For parallel execution call `water.step_parallel(dt)` inside `provide { std.tasks.PoolTasks } { ... }`. The solver uses the serial path below 16,384 markers or with a single worker. APIC stores one gradient per particle index. Appending particles is safe. Call `water.reset_affine()` after externally reordering or replacing particles. Switching to PIC or FLIP discards the gradients automatically.

Use `solver.seed` for custom marker regions with spatially varying velocities and `grid.voxelize` for static obstacle predicates. A rectangular [inflow](fluid/boundary.blood) accepts any of the six domain faces. Clear the previous fluxes with `solver.clear_boundary()` before calling each source’s `emit(mut solver, speed, dt)` once per substep. For manual injection, pair `solver.prescribe(face, u, v, inward)` with marker insertion. Prescriptions persist until cleared. Repeated writes to a face cell update its speed in place. Coordinates are zero-based interior cell indices along the two remaining axes in x, y, z order. Positive velocity points inward.

### Render a particle cloud

Copy `render/` alongside `fluid/`. Set the workspace members to `["fluid", "render", "tank"]` and the dependencies in `tank/package.blood` to `[Dep { name: "deluge", caps: [.Scheduler] }, Dep { name: "optics", caps: [.Scheduler] }]`. Keep `simulate` and replace only `main` with the function below. Run the same command to write `tank.png`.

```blood
pub fn main() needs { std.sys.Fs } fails { std.sys.IoError, deluge.SurfaceError } {
    let frame = simulate()
    let settings = optics.RenderSettings.new(.Standard, 640, 400)
    settings.surface.floor = true
    settings.surface.radius = 1.5
    let lens = optics.Lens.look_at(optics.v3(0.54, -0.40, 0.38),
        optics.v3(0.0, 0.18, 0.04), optics.v3(0.0, 0.0, 1.0), 855.0, 320.0, 200.0)
    let projection = optics.Projection { lens, frame_width: 640.0, frame_height: 400.0 }
    let scene = optics.Environment { projection, sky: optics.rgb8(57, 87, 118) }
    let floor = deluge.bounds(0.0, 0.3, -0.01, 8.0, 8.0, 0.02)
    scene.objects.push(optics.block(floor, optics.rgb8(210, 225, 232)))
    scene.cards.push(optics.card(optics.v3(-0.4, 0.6, 0.55), optics.v3(0.5, 0.0, 0.0),
        optics.v3(0.0, 0.2, 0.0), optics.ONE.scale(2.5), 0.2))
    let liquid = optics.Liquid.from_transmission(optics.v3(0.27, 0.68, 0.85), 0.05)
    let view = settings.prepare_serial(frame.xyz, frame.h, liquid, scene, [])?
    let pixels = view.expose_serial(settings.exposure)
    let image = optics.develop(pixels, 640, 400)
    std.sys.Fs.write_atomic("tank.png", image.png())?
}
```

The renderer also accepts a flat array of world positions from any particle source. Each triple holds x, y and z in metres. `frame.h` is the simulation cell width, with eight markers per full cell. For lower-level control, the same pipeline splits into three stages.

1. Pass the `f32` position array, cell width and `deluge.SurfaceOptions {}` to [`deluge.reconstruct`](fluid/field.blood). The result is a scalar field. Invalid coordinates or options return `.InvalidInput`. A field exceeding the size limit returns `.TooLarge`.
2. Move that field into [`optics.Volume.new(field)`](render/volume.blood). Use `volume.intersect(ray, near, far)` to query the first surface crossing. The result includes the ray parameter, surface normal and whether the ray enters the liquid.
3. Combine the volume, a liquid material and an environment in [`optics.View`](render/light.blood). Call [`view.expose(settings)`](render/camera.blood) with a task provider to obtain linear RGB values. Convert them with `optics.develop(linear, width, height)` and call [`image.png()`](render/png.blood) for encoded bytes.

Use `solver.snapshot()` for full-precision positions, or fill a reusable `Vec<f32>` with `solver.positions(mut xyz)`. For parallel reconstruction and tracing, use `settings.prepare(...)` and `view.expose(...)` inside a `std.tasks.PoolTasks` provider. The serial and parallel paths use the same sample sequence. Custom [textures](render/instance.blood) work with `expose_serial_with` or `expose_with`. Parallel shaders must implement `std.Shareable`.

### Control cost and appearance

Start with an editable [render preset](render/settings.blood). All three accept arbitrary output dimensions. A change to rendering quality leaves the simulation untouched.

| Preset | Surface samples per cell edge | Voxel cap | Samples per pixel | Interface limit | Spray and shadow grid |
| --- | ---: | ---: | ---: | ---: | --- |
| `.Preview` | 1 | 32 million | 1 | 4 | Off |
| `.Standard` | 2 | 128 million | 4 | 10 | On |
| `.Final` | 3 | 512 million | 16 | 16 | On |

- For **surface resolution**, set `settings.surface.samples_per_cell` to a value from 1 to 8. Doubling the linear resolution costs roughly eight times as many voxels. Call `deluge.plan_surface(xyz, h, settings.surface)?` before allocation to inspect `voxels()` and `work_bytes()`. Set `surface.memory_limit` in bytes to cap the estimated reconstruction arrays. This excludes input positions, the ray index, lighting, pixels and runtime overhead.
- Control **ray sampling** by setting `settings.exposure.samples` to the maximum per pixel. A positive `noise_limit` allows early termination when every linear RGB channel meets the estimated standard error threshold. Checks run every four samples starting at or above `min_samples` (default 8). Zero disables early termination.
- Bound the **transmitted light path** with `settings.transport.interfaces` and `cutoff`. Set `settings.scatter` to `.None` to skip the lighting grid. The [camera](render/camera.blood) accepts a world-space eye, target and up vector. Focal length and principal point use projection pixels. `scene.far_clip` limits each ray segment in metres.
- For the **optical material**, `optics.Liquid {}` gives a clear dielectric with refractive index 1.333. `Liquid.from_transmission(rgb, depth)` takes linear RGB fractions in [0, 1] measured through a thickness in metres. Zero transmission maps to one part per million. Edit `ior`, `roughness` and `return_color` separately. Reuse a prepared view by changing `view.liquid` and exposing it again.

For repeated rendering, [`pack_frame`](fluid/frames.blood) (`DLG1`) and `pack_frame_zstd` (`DLG2`, zstd + CRC32) record particle positions at 16 bits per axis; `unpack_frame` decodes both transparently. A [separate cache](fluid/wet_cache.blood) (`WET1`/`WET2`) stores wall coverage and airborne droplets. Reuse [`deluge.SurfaceWorkspace`](fluid/field.blood) (`RenderSettings.prepare_into`) and [`optics.PngScratch`](render/png.blood) (`png_encode_into`) for zero-allocation frame pipelines, [`deluge.extract_mesh`](fluid/mesh.blood) for watertight Marching Tetrahedra OBJ export, and [`optics.develop_with`](render/tonemap.blood) / `develop_16` / `encode_pfm` for filmic `Clamp`/`Reinhard`/`Aces`/`AgX` tonemapping, 16-bit PNGs and lossless IEEE-754 HDR output. [Interpolation](fluid/interpolate.blood) operates before surface reconstruction. `sample_frame` interpolates append-only markers with birth positions on any axis-aligned plane or at the first recorded location. `sample_spray` matches drops by increasing ID.

## 2. Numerical methods

### 2.1 Momentum transfer and projection

Each initially full cell contains eight equal-volume markers. Following [Bridson and Müller-Fischer, §6.1](https://www.cs.ubc.ca/~rbridson/fluidsimulation/fluids_notes.pdf#page=61), the optional stratified sampler perturbs one marker per octant before evaluating the seed predicate. At maximum jitter the range spans 98% of the octant width. This breaks up regular rows in thin sheets. A partially filled cell can receive different marker counts for different seeds. Positions and velocities are single precision. The clock and dot-product accumulation use double precision. The [staggered grid](fluid/grid.blood) stores normal velocities on faces, with pressure and occupancy at cell centres. For each component, trilinear weights transfer particle momentum to grid faces. Empty faces next to liquid receive extrapolated values where possible. Solid faces carry prescribed normal speeds and tangential ghost samples impose free slip.

Let $I_p$ interpolate the grid at marker $p$, $u^0$ denote the grid velocity before forcing, and $u^+$ the projected field. With FLIP fraction $b$ the velocity update is

$$
v_p^+ = (1-b) I_p u^+ + b \left[v_p^0 + I_p(u^+ - u^0)\right].
$$

A small PIC component damps particle noise. The `floor_drag` option reduces the effective blend near the floor. The solver limits component travel to 0.97 cells per step and advects with the interpolated grid velocity plus an optional fraction of the subgrid residual. The [affine transfer](fluid/affine.blood) instead carries three velocity gradients per marker, evaluating the local affine field at each face and differentiating the interpolant on return. Its basis follows [Jiang et al., 2015](https://www.math.ucdavis.edu/~jteran/papers/JSSTS15.pdf) and [Jiang, Schroeder and Teran, 2017](https://arxiv.org/abs/1603.06188). A reproduced linear field is a narrower test than global angular-momentum conservation with boundaries.

The [pressure solve](fluid/pressure.blood) uses the scaled unknown $q=\Delta t\,p/(\rho h)$. Each row has the number of open faces on the diagonal and $-1$ for each liquid neighbour. Air takes zero pressure. Prescribed wall flux enters the right-hand side. By default the projection cancels the unscaled sum of outgoing face velocities. Positive `compression` adds a bounded expansion term where the density estimate exceeds 1.045 times its nominal value. This changes the target divergence locally.

Following [Bridson’s fluid simulation notes and PCG reference](https://www.cs.ubc.ca/~rbridson/fluidsimulation/), a warm-started conjugate-gradient iteration uses modified incomplete Cholesky with modification factor 0.97. It stops at the greater of absolute RMS tolerance and relative tolerance times initial RMS, on breakdown, or at the iteration limit. The reported final RMS measures the recursively updated linear residual. The solver identifies [sealed regions](fluid/pressure_tests.blood) from the pressure stencil. For each region, it fixes a reference pressure in the first cell and subtracts the mean right-hand side. This removes the constant null mode and distributes any incompatible flux evenly. A filled, closed tank cannot accept a net inflow without changing volume. Inspect `stats.sealed_regions` and `stats.flux_mismatch` alongside `stats.final_rms`. The mismatch is the largest absolute mean removed across all sealed regions, in m/s. The residual measures convergence of the corrected system.

The [component solver](fluid/viscosity.blood) uses a face-centred Laplacian. With $a=\nu\Delta t/h^2$, it uses forward Euler for $a\le 0.162$ at free slip. Larger steps and wall friction select backward Euler. Both schemes skip unsupported air samples. The displacement bound in `step_bound` controls advection. Refining the step also improves temporal accuracy.

The [coupled strain solver](fluid/strain.blood) follows the energy formulation of [Batty and Bridson, 2008](https://www.cs.ubc.ca/~rbridson/docs/batty-sca08-viscosity.pdf). Normal differences are evaluated at cell centres. Each edge shear combines two perpendicular velocity differences. With face masses $M$, difference operator $B$ and nonnegative stress weights $W$, the solve for the correction is

$$
(M+B^T W B)\Delta u=-B^T W B u.
$$

This implementation estimates volume fractions from deposited marker weights, uses voxel walls and omits unsupported shear stencils. It approximates the free surface condition. The [tests](fluid/strain_tests.blood) distinguish rigid rotation from pure shear and check momentum and energy. `solver.viscous_stats` reports the implicit residuals separately from pressure. Even at zero viscosity, transfer, contact drag and finite resolution affect apparent thickness.

### 2.2 Reconstructing and tracing liquid

The [field builder](fluid/surface.blood) sorts positions into spatial bins while preserving source IDs. Weighted neighbourhood covariance estimates the orientation of thin sheets. Regularization limits degeneracy and determinant normalization preserves individual kernel volume. The method adapts [Yu and Turk’s anisotropic reconstruction](https://faculty.cc.gatech.edu/~turk/my_papers/particle_surfaces_tog.pdf). The sampled density is a sum of compact kernels proportional to $\max(0,1-r^2)^3$. The level is relative to the expected density of eight markers per cell. Kernel normalization alone cannot conserve the volume enclosed by a thresholded surface.

The [volume index](render/volume.blood) skips empty regions at 16, 4 and 1 cell scales. Restriction of a trilinear field to a ray is cubic. Splitting the interval at stationary points exposes two crossings even when the endpoints have the same sign. The renderer searches in increasing distance for the first crossing. Relevant precedents include [Marmitt et al., 2004](https://www.sci.utah.edu/~wald/Publications/2004/iso/IsoIsec_VMV2004.pdf) on voxel roots and [Wald et al., 2005](https://www.sci.utah.edu/~wald/Publications/2005/IsoSurfaceRT/download/wald_TVCG05.pdf) on traversal. Our index uses regular blocks.

The [optics kernel](render/light.blood) samples a GGX micro-normal, evaluates unpolarized Fresnel reflection and Snell refraction, and follows the transmitted path through successive liquid and dielectric glass interfaces. Total internal reflection redirects the ray. For a homogeneous path of length $d$, each channel transmits $T_c(d)=\exp(-\sigma_c d)$. See [PBRT on specular interfaces](https://www.pbr-book.org/4ed/Reflection_Models/Specular_Reflection_and_Transmission) and [transmittance](https://www.pbr-book.org/4ed/Volume_Scattering/Transmittance). An estimate of incident light along two or arbitrary 3D directions modulates a single in-scattering term, influenced by [Lokovic and Veach’s deep shadow maps](https://lightfield.stanford.edu/papers/deepshadows/). Optional directional photon tracing ([`CausticMap.trace_parallel`](render/caustics.blood)) splats refractive floor caustics onto receiver planes, [`trace_foam`](render/foam.blood) composites energy-conserving volumetric whitewater, and [`View.expose_aov_with`](render/aov.blood) plus [`denoise_atrous_svgf`](render/denoise.blood) drive variance-guided wavelet denoising. Reflection samples the scene with a short occlusion query; full recursive path-traced multiple scattering remains out of scope.

### 2.3 Spray, spreading and retained pigment

[Spray](fluid/spray.blood) samples the fast interface, advances secondary droplets under drag and gravity and resolves the first crossing of a finite receiver. A camera-space tile index bounds candidate droplets for [moving sphere intersections](render/droplets.blood). Entering and exiting a spherical bead gives an analytic optical chord. The bulk field is sampled once per frame. Shutter sampling applies to the moving beads.

[Wall contacts](fluid/walls.blood) also track primary marker arrivals. Each footprint expands over four samples with an oblique stretch and satellite spots. A subcycled finite-volume pass drains mobile liquid down the panel, while a persistent mask records the retained stain. The representation draws on [surface droplet flow](https://faculty.cc.gatech.edu/~turk/my_papers/shallow_water_drops.pdf) and [structured surface wetting](https://ep.liu.se/en/conference-article.aspx?Article_No=3&issue=7&series=ecp). Spray and pigment are one-way visual models. Their mass is not subtracted from the bulk.

### 2.4 Moving boundaries

A [`deluge.Pivot`](fluid/body.blood) couples a compound solid to fluid pressure about a fixed vertical axis. Construct it with `deluge.Pivot.new(x, y, inertia)` using a positive moment of inertia. Add boxes at their rest positions to `pieces`. Call `pivot.place(mut water)` before filling and before each solver step, then `pivot.advance(water, dt)` after the step.

Each exposed face receives the normal component of the solid velocity. The pressure solve supplies a signed angular impulse

$$
\Delta L_z = \rho h^3 \sum_f q_f \ell_f,
\qquad
\ell_f = \big[(x_f-x_0)\times n_f\big]_z ,
$$

where $x_0$ is the pivot, $x_f$ is the face centre and $n_f$ points from liquid to solid. The integrator applies dry friction, angular damping and travel limits. The next placement updates the occupied cells and moves trapped markers outside the solid.

For several independent pivots, call `deluge.place_pivots(mut bodies, mut water)` before the pressure solve and advance each body afterward. For full 3D translation and quaternion rotation, [`deluge.RigidBody`](fluid/rigid.blood) couples fluid pressure forces, torques, buoyancy, particle evacuation and wetted added-mass stabilization to `optics.Instance.from_quat`. [Tests](fluid/body_tests.blood) and [physics tests](fluid/physics_tests.blood) cover signed torque, opposing tractions, prescribed face speed, static cells, friction and 6-DOF buoyancy. For a variational treatment of joint fluid and rigid-body dynamics, see [Batty, Bertails and Bridson, 2007](https://uwspace.uwaterloo.ca/items/f5cb877f-1b56-4ff5-81d9-f7473a5e7f1a).

## 3. Validation against a collapsing column

We repeat the rectangular plane-symmetric case of [Martin and Moyce, 1952, Part IV, Tables 2 and 6](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf). The station choices and reference reduction follow [FieldCraft’s independent benchmark protocol](https://github.com/tangency-labs/fieldcraft/tree/develop/tests/oracle/dam-break-martin-moyce). Deluge uses its own three-dimensional solver. The column has base $a=57.15$ mm, initial height $2a$, gravity 9.81 m/s², a dry bed and an eight-cell span with slip walls. Span changes with resolution. This study approximates a planar release.

Define $Z=y_{tip}/a$, $H=z_{top}/(2a)$, $\tau=t\sqrt{g/a}$ and $T=\sqrt{2}\,\tau$. Release-time ambiguity motivates measuring travel between stations. Interpolate the first crossing of each station linearly in the sampled $(Z,T)$ trajectory. Subtract $T(1.44)$ from $T(3.00)$ and $T(4.11)$. The reference for $H(1)$ is interpolated from the experimental height series.

| Transfer | Cells per $a$ | Markers | ΔT to 3.00 | ΔT to 4.11 | H(1) | H(2) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Experiment | | | **1.320** | **2.140** | **0.806** | **0.500** |
| FLIP 0.98 | 12 | 18,432 | 1.274 | 2.026 | 0.801 | 0.483 |
| FLIP 0.98 | 24 | 73,728 | 1.346 | 2.110 | 0.800 | 0.474 |
| FLIP 0.98 | 48 | 294,912 | 1.391 | 2.144 | 0.801 | 0.467 |
| APIC | 12 | 18,432 | 1.295 | 2.054 | 0.800 | 0.488 |
| APIC | 24 | 73,728 | 1.378 | 2.139 | 0.800 | 0.472 |
| APIC | 48 | 294,912 | 1.385 | 2.136 | 0.801 | 0.467 |

At 24 cells, FLIP arrival errors were +1.95% and −1.40%. APIC was closer on the longer interval, with −0.03% error, while its shorter interval was 4.40% late. Neither transfer converged monotonically across all four measurements. The front statistic uses the leading marker plus a quarter-cell offset, making it sensitive to a single detached particle. The column measurement averages per-strip maxima in the first cell next to the back wall. The CSV includes alternative bulk-front and mass-depth estimates. Constant particle count fixes nominal volume by construction and cannot diagnose local compression.

The [reproduction commands](demos/README.md#dam-break) regenerate all six series. The [measurement code](demos/dam_break/main.blood) samples every 0.025 units of $\tau$. The [station calculation](demos/dam_break/summary.blood) uses `Z_tip` and `T` for crossings, and `H` at `tau=1` and `tau=2`. It rounds to three decimals after subtracting the initial crossing time.

The [analytic optics tests](render/light_tests.blood) cover Beer attenuation, a slab illuminated from two directions, Fresnel limits, moving droplets and localized wall tint. [Intersection tests](render/volume_tests.blood) compare sphere chords against geometry and exercise roots hidden between same-sign endpoints.

## 4. Performance and related work

Blood’s tagged transfer modes keep incompatible parameters out of the same value. `Particle` and pressure `Row` use `@derive(std.SoA)`, hot reconstruction and linear-algebra kernels use `std.simd.f32x4` (`u8x16` in PNG Sub filtering), and work-stealing `std.tasks.par_map_dynamic` drives 16×16 tiled camera exposure, parallel irradiance and Z-slab grid projection with cooperative cancellation. The [regression](fluid/concurrency_tests.blood), [workspace](fluid/workspace_tests.blood) and [`verify`](fluid/verify_tests.blood) suites check zero-allocation `@budget` bounds on warmed solver steps, surface workspaces and PNG encoding alongside randomized property, differential and exhaustive state-space model tests (`141` native tests total). On Apple Silicon (`tools/blood bench --samples 7`, `-O3`), the native `Particle.SoA`, SIMD, and trap-elimination passes lowered `deluge.bench_apic` from `4.33 ms` to `2.82 ms` (**−34.8%**) and `deluge.bench_flip` from `3.65 ms` to `2.65 ms` (**−27.3%**) while raising hot-kernel loop-proof coverage from `45.9%` to `67.8%`.

### 4.1 Parallel execution

Two trials measured the effect of parallel work on the same Apple Silicon machine with 12 workers and Blood 0.0.22 at `--opt 3`. The [earlier revision](https://github.com/orderandchaos-mkII/deluge-blood/tree/ff5414e) provides the rendering baseline. The [parallel implementation](https://github.com/orderandchaos-mkII/deluge-blood/tree/04454bc) partitions particle updates into batches of up to 4,096 and field construction into slabs.

| Workload | Baseline median | Revised median | Trials |
| --- | ---: | ---: | ---: |
| 24-cell dam break through sample 64, serial vs pooled gathering | 1,101 ms | 884 ms | 7 |
| Frame 86, field load and construction | 2,300 ms | 382 ms | 5 |
| Frame 86, volume indexing | 423 ms | 28 ms | 5 |
| Frame 86, complete exposure | 4,123 ms | 1,799 ms | 5 |

Pooled gathering reduced elapsed time by 19.7% for 73,728 markers over 104 substeps. All numerical CSV columns agreed. The pressure iteration and initial scatter remain serial. The rendering trial used a separate 26 mm simulation with 1,477,000 markers, a 409 × 521 × 353 field and four primary samples per pixel at 960 × 540. Each pair produced byte-identical PNGs. Both scheduling and SIMD changed in the indexing test, so it does not isolate the contribution of either one.

### 4.2 Rendering cost

We measured the same water surface at 146 ms with 167,280 markers on a 1 cm grid. The output was 640 × 400 pixels in all three cases. Measurements are median wall times over three runs on Apple Silicon with 12 workers and Blood 0.0.22 at `--opt 3`. Construction includes reconstruction, indexing and the optional lighting grid. Tracing includes camera sampling. Both exclude simulation, image encoding and file I/O.

| Preset | Voxels | Construction | Tracing |
| --- | ---: | ---: | ---: |
| Preview | 520,905 | 25 ms | 24 ms |
| Standard | 3,793,473 | 43 ms | 177 ms |
| Final | 12,398,265 | 70 ms | 802 ms |

The [measurement client](demos/README.md#materials) keeps the camera and liquid fixed. More surface samples increase memory use. More rays reduce sampling noise but cannot recover geometry missing from a coarse field. Timings depend on the scene and hardware.

### 4.3 Related work

| Research | Relation to the library |
| --- | --- |
| [Wētā, Loki, 2022](https://www.wetafx.co.nz/assets/Uploads/PDFs/2022-Loki-A-Unified-Multiphysics-Simulation-Framework-for-Production.pdf) | Production reference for separating physical scales and rendering data. This implementation uses a uniform grid and a one-way spray pass. |
| [Ando and Tsuruno, 2011](https://ryichando.graphics/sheetflip/index.html) | Thin-sheet retention motivates Deluge's anisotropic kernels alongside narrow-band adaptive particle reseeding (`Solver.reseed`). |
| [Zhao, Shinar and Schroeder, 2024](https://doi.org/10.1111/cgf.15181) | Their learned signed-distance reconstruction tackles surface noise and temporal coherence. The current renderer traces a density level directly and requires no training data. |
| [Adaptive Phase-Field-FLIP, 2025](https://animation.rwth-aachen.de/media/papers/94/2025-Siggraph-Adaptive_Phase_Field_FLIP.pdf) | An alternative for large two-phase domains. Air in this version enters as a pressure boundary. |
| [Braun et al., ST-FLIP, 2026](https://www.vci.rwth-aachen.de/publication/05101/) | Spatiotemporal transfer can reduce the number of pressure solves. Deluge uses displacement-limited substeps and spatial transfers. |
| [Wretborn, Stomakhin and Batty, 2026](https://alexey.stomakhin.com/research/unifluids.html) | A unified treatment of bulk and dispersed phases supplies a comparison for the separate spray model and its missing feedback. |
| Yao and Zhao, *Compressible APIC/FLIP with Conservative Resampling*, 2026 | Support-adaptive APIC/PIC soft-switch blending and conservative resampling directly inspire `Options.adaptive_apic` and `Solver.reseed` to eliminate thin-sheet and spike-head particle depletion. |
| Wang et al., *Vortex Particle Flow Maps (VPFM)*, SIGGRAPH 2025 | Vortex particle flow maps motivate Deluge's vorticity confinement (`Options.vorticity`), RK2 midpoint advection, and affine velocity-gradient preservation. |
| [Ihmsen et al., 2012](https://cg.informatik.uni-freiburg.de/publications/2012_EG_unifiedSprayFoamBubbles.pdf) | Unified spray, foam and air bubble classification from local neighbourhood density drives `deluge.Whitewater` and `optics` volumetric foam shading. |
| [Schied et al., SVGF, HPG 2017](https://research.nvidia.com/publication/2017-07_spatiotemporal-variance-guided-filtering-real-time-reconstruction-path-traced) | Variance-guided A-Trous wavelet filtering with geometry-stopping normal/depth/albedo AOVs directly informs `View.expose_aov` and `denoise_atrous_svgf`. |
| [Li et al., projected specular manifolds, 2026](https://doi.org/10.1145/3842514) | Differentiable specular manifold sampling points toward real-time SDS caustics; Deluge currently implements directional photon-traced floor caustics (`CausticMap.trace_parallel`). |

## License

Licensed under the [MIT + No Capture License (MITNC-1.1)](LICENSE) (`SPDX-License-Identifier: LicenseRef-MITNC-1.1`, source-available). Free to use, copy, modify, merge, publish, distribute, sublicense and sell for all non-Excluded parties; see [LICENSE](LICENSE) for full terms.
