# Deluge

[![CI](https://github.com/orderandchaos-mkII/deluge-blood/actions/workflows/ci.yml/badge.svg)](https://github.com/orderandchaos-mkII/deluge-blood/actions/workflows/ci.yml)
[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](LICENSE)

Deluge simulates 3D liquids in [Blood](https://blood-lang.org/). [Optics](render/) reconstructs and ray traces the surface. Use the [solver](fluid/) on its own or render particles from another source. Both libraries use only the Blood standard library at runtime.

<picture>
  <source media="(max-width: 600px)" srcset="docs/elevator-mobile.jpg">
  <img src="docs/elevator.jpg" width="100%" alt="Twelve frames from the elevator render. A dark red surge erupts beside two elevator doors, curls across the lobby, strikes a chair and washes over the lens.">
</picture>

**[The Shining Elevator · 28 seconds](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-v1.3.0-Elevator.mp4)** · **[Technical showreel · 40 seconds](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Showreel.mp4)** · [12 full-size PNGs](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Stills.zip) · [Render the scene](demos/README.md#elevator)

The elevator film opens on a brass dial and follows the wave all the way to the lens. The separate [technical reel](demos/README.md#showreel) shows surface tension, buoyancy, viscosity, two liquids, whitewater, caustics, tone mapping and denoising. The footage was rendered with v1.1.0. The v1.3.0 elevator edit corrects the title card, captions and chapter name. Both films run at 1080p and 24 fps with chapter marks and optional English visual descriptions.

[Install](#getting-started) · [Simulate](#use-the-solver-independently) · [Render](#render-a-particle-cloud) · [Presets](#control-cost-and-appearance) · [Render comparisons](research/optics/README.md) · [API](API.md) · [Surface balance](docs/BALANCE.md) · [Wave accuracy](docs/ACCURACY.md) · [Wave damping](docs/DAMPING.md) · [Filtered FLIP](docs/TRANSFER.md) · [Wave stability](docs/STABILITY.md) · [Free surfaces](docs/FREE_SURFACE.md) · [Research audit](docs/AUDIT.md) · [Validation](#3-validation-against-a-collapsing-column) · [Roadmap](ROADMAP.md) · [Changes](CHANGELOG.md) · [License](#license)

| Clear water | Amber liquid | Thick black oil |
| :---: | :---: | :---: |
| [![Clear liquid rising into a thin crown](docs/water.png)](docs/water.png) | [![An amber sheet spreading across the grid](docs/amber.png)](docs/amber.png) | [![A glossy, viscous black mound](docs/oil.png)](docs/oil.png) |
| 0.000001 m²/s | 0.007 m²/s | 0.087 m²/s |

Each image shows the same initial drop and pool after **146 ms**. Kinematic viscosity controls the motion. Absorption, scattering, refraction and roughness control the appearance. These are illustrative settings.

## Getting started

Install [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22) and Clang 16 or later. We also test [Blood 0.0.26](API.md#blood-0026). Read the migration notes before changing toolchains.

Inside an existing Blood package, add `deluge` first. Add `optics` if you need the renderer. Give your package the `.Scheduler` capability if it has an explicit capability list. Rendering to a file also needs `.Fs`.

```sh
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.3.0 --name=deluge --path=fluid --caps=Scheduler
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.3.0 --name=optics --path=render --caps=Scheduler
blood pkg lock
```

You can also add these dependencies to `package.blood` and run `blood pkg lock`.

```blood
deps: [
    Dep { name: "deluge", source: .Git { url: "https://github.com/orderandchaos-mkII/deluge-blood.git", tag: "v1.3.0", path: "fluid" }, caps: [.Scheduler] }
    Dep { name: "optics", source: .Git { url: "https://github.com/orderandchaos-mkII/deluge-blood.git", tag: "v1.3.0", path: "render" }, caps: [.Scheduler] }
]
```

The [standalone ZIP](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/deluge-blood-1.3.0.zip) includes both libraries, their tests, a locked workspace and the [compiler launcher](tools/blood). The launcher uses the installed compiler. On Apple Silicon with Apple Clang 16 it substitutes Darwin’s stack probe in a temporary LLVM module. Run these checks in the extracted directory or the full checkout.

**Offline guides** &nbsp; [Compare render settings](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Optics.html) · [Inspect a moving tank](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Aquarium.html) · [Explore velocity and energy](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Vortex-Accuracy.html) · [Measure wave height](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Wave-Diagnostics.html). Download a guide and open it in a browser.

```sh
tools/blood pkg fetch
tools/blood check
tools/blood test --engine native
```

All source files in [fluid](fluid/) and [render](render/) are Blood. [GitHub Linguist](https://github.com/github-linguist/linguist/blob/main/lib/linguist/languages.yml) currently omits `.blood` from its language statistics. The full repository also includes [demos](demos/README.md), shell scripts, a [Python binding](extras/cabi/deluge.py) and an [Objective-C test host](extras/gpu/metal_host.m) for [Metal shaders](extras/gpu/).

Run [`tools/verify-release.sh`](tools/verify-release.sh) from its root to test the workspace, numerical benchmarks, [standing-wave analysis](research/damping/README.md), [surface study](research/balance/README.md), [dam-break scores](research/column/README.md), [still-water and capillary measurements](research/water/README.md), [vortex and particle tracking study](research/vortex/README.md), [wave comparisons](research/wave-components/README.md), [render measurements](research/optics/README.md), standalone archive, README examples and bindings. The checks also use `gzip`, `shasum` or `sha256sum`, `zip`, `unzip` and Python 3 for the optional SDK test. The [Blood model checks](docs/TRANSFER.md#model-checking) cover filter workspaces, [boundary updates and marker metadata](docs/STABILITY.md#model-checking), [pressure assembly at the waterline](fluid/centre_model_tests.blood) and [velocity extension in full tanks](fluid/enclosed_model_tests.blood). The [transfer study](docs/TRANSFER.md) and [audit](docs/AUDIT.md) give numerical results and limits.

## 1. Library packages

| Package | What it does |
| --- | --- |
| [`deluge`](fluid/) | PIC, FLIP and APIC transfers on a 3D staggered grid, pressure projection, viscosity and surface tension. Includes moving bodies, multiphase flow, secondary particles, mesh extraction and restart files. |
| [`optics`](render/) | Particle surfaces, dielectric ray tracing, HDR environments, floor lighting, caustics, foam, camera guides, denoising and PNG or PFM output. Depends on `deluge` for geometry and math. |
| [`deluge.gpu`](extras/gpu/) | Optional WebGPU and Metal preview shaders, buffer layouts and a browser snapshot exporter. [Download the interactive WebGPU example](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-WebGPU.html). |
| [`deluge.cabi`](extras/cabi/) | Optional Blood entry points for native and Wasm hosts. Blood emits the C11 header. A Python `ctypes` wrapper is included. |

### Use the solver independently

Copy `fluid/` into a Blood workspace next to a client directory named `tank/`. All names below refer to this separate workspace. Put `Workspace { members: ["fluid", "tank"] }` in its `workspace.blood`. The two files below constitute a headless client.

**`tank/package.blood`**

```blood
Package {
    name: "tank"
    entry: "tank.main"
    caps: [.Scheduler]
    deps: [Dep { name: "deluge", caps: [.Scheduler] }]
}
```

**`tank/main.blood`**

```blood
namespace tank

priv fn simulate() -> deluge.Frame fails { deluge.Error } {
    let grid = deluge.Grid.from_dimensions(0.20, 0.60, 0.30, 0.01)?
    let options = deluge.Options.water()
    let water = deluge.Solver.from_options(grid, grid.capacity_checked(0.004)?, options)?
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

pub fn main() fails { deluge.Error } {
    let frame = simulate()?
    assert frame.number == 96
}
```

Run `blood pkg lock` and `blood run --release tank.main` in the new workspace. If you use the compiler launcher above, copy `tools/` too and run `tools/blood run --release tank.main`. The example uses the [tested water preset](#3-validation-against-a-collapsing-column) to release four litres into a tank with 1 cm cells. It checks the count of 32,000 markers and the nominal volume after 96 steps.

[Grid](fluid/domain.blood) dimensions are in metres. The x axis is centred on zero, y starts at the back wall and z increases upwards from the floor. `deluge.bounds` takes a centre followed by three full extents. Set static obstacles with `grid.obstacle(mut water.solid, box)` before filling.

### Configure the solver

| [`deluge.Options`](fluid/solver.blood) | Default | Effect |
| --- | --- | --- |
| `seeding` | `.Lattice` | Regular placement or `.Stratified { seed, jitter }` with a repeatable seed and jitter from 0 to 1 |
| `transfer` | `.Flip { fraction: 0.98 }` | Blend 98% FLIP with 2% PIC. Select `.Pic` or `.Apic` for the other transfer modes. |
| `flip_filter` | `0.0` | Smooth the FLIP velocity with a [local affine fit](API.md#filtered-flip). Set from 0 (off) to 1 (full fit). |
| `adaptive_apic` | `false` | Fade the affine contribution in cells with fewer than four markers |
| `advection` | `.Euler` | First-order particle advection or `.Midpoint` (RK2) |
| `preconditioner` | `.Mic` | Modified incomplete Cholesky or `.Multigrid` (3D geometric V-cycle) |
| `gravity` | `9.81` | Downward acceleration in m/s² |
| `acceleration` | `[0, 0, 0]` | Additional body acceleration along x, y and z in m/s² |
| `restitution` | `[0, 0, 0]` | Fraction of normal marker speed retained on rebound along each axis |
| `surface_tension` | `0.0` | Kinematic surface tension $\gamma/\rho$ in m³/s² |
| `ghost_surface` | `false` | Use marker volume for subcell pressure and bounded position correction |
| `viscosity` | `0.0` | Uniform kinematic viscosity in m²/s |
| `viscosity_model` | `.Component` | Independent velocity diffusion or `.Strain` for a coupled implicit solve |
| `rheology` | `.Newtonian` | [Power law, Carreau and Bingham](API.md#viscosity-and-shear) automatically select the coupled strain solver |
| `wall_friction` | `0.0` | Tangential stationary-wall penalty from free slip (0) to a fixed wall (1) during diffusion |
| `vorticity` | `0.0` | Strength of the optional curl confinement force |
| `compression` | `0.0` | Strength of the density correction in the pressure solve |
| `residual_advection` | `0.0` | Fraction of the subgrid velocity residual used for advection |
| `floor_drag` | `0.0` | Additional damping near the floor |
| `max_iterations` | `60` | Iteration cap per linear solve |
| `relative_tolerance` | `0.001` | Residual tolerance relative to the initial RMS |
| `absolute_tolerance` | `0.000001` | Absolute RMS residual tolerance |

The table describes `Options {}`. The [liquid presets](fluid/error.blood) set several parameters together. For example, `Options.water()` selects APIC, midpoint advection, multigrid, stratified seeding, a ghost surface, viscosity and surface tension. Use `advance` to subdivide a frame or `step_bound` to limit the next manual time step. Include the fastest planned inlet velocity when estimating peak speed. The displacement fraction is capped at 0.93 cells. For a single manual step with input validation, call `step_checked` or `step_parallel_checked`. Inspect `water.stats.iterations` and `water.stats.final_rms` after each step to monitor pressure convergence.

The serial `step` call mutates only the solver. For parallel execution call `water.step_parallel(dt)` inside `provide { std.tasks.PoolTasks } { ... }`. The solver uses the serial path below 16,384 markers or with a single worker. Use `add_checked`, `try_add`, `add_phased_checked` or the seeding helpers to keep parallel arrays aligned. If you reorder `particles` directly, apply the same permutation to any populated `particle_weights`, `particle_phase` and `particle_color` arrays. Call `reset_affine()` after replacing or reordering markers. Switching to PIC or FLIP clears the stored gradients on the next step.

Use `solver.seed` for custom marker regions with spatially varying velocities and `grid.voxelize` for static obstacle predicates. A rectangular [inflow](fluid/boundary.blood) accepts any of the six domain faces. Clear the previous fluxes with `solver.clear_boundary()` before calling each source’s `emit_checked(mut solver, speed, dt)?` once per substep. Retain the source between calls so fractional flow carries forward. For manual injection, pair `solver.prescribe_checked(face, u, v, inward)?` with marker insertion. Prescriptions persist until cleared. Repeated writes to a face cell update its speed in place. Coordinates are zero-based interior cell indices along the two remaining axes in x, y, z order. Positive velocity points inward.

For a **completely full box** with fixed, free-slip walls, use [`EnclosedFlow`](API.md#fully-filled-tanks). It keeps the velocity history of each marker. The [replay](research/enclosed/README.md) measures the difference on rotating flows. Keep using `Solver` for splashes, waves and moving objects.

### Render a particle cloud

Copy `render/` alongside `fluid/`. Set the workspace members to `["fluid", "render", "tank"]`. Update `tank/package.blood` with the dependencies and file capability.

```blood
Package {
    name: "tank"
    entry: "tank.main"
    caps: [.Scheduler, .Fs]
    deps: [
        Dep { name: "deluge", caps: [.Scheduler] }
        Dep { name: "optics", caps: [.Scheduler] }
    ]
}
```

Keep `simulate` and replace only `main` in `tank/main.blood`. Run `blood pkg lock` and `blood run --release tank.main` again to write `tank.png`.

```blood
pub fn main() needs { std.sys.Fs }
    fails { std.sys.IoError, deluge.Error, deluge.SurfaceError, optics.Error } {
    let frame = simulate()?
    let settings = optics.RenderSettings.new(.Standard, 640, 400)
    settings.surface.floor = true
    settings.surface.radius = 1.5
    let lens = optics.Lens.from_look_at(optics.v3(0.54, -0.40, 0.38),
        optics.v3(0.0, 0.18, 0.04), optics.v3(0.0, 0.0, 1.0), 855.0, 320.0, 200.0)?
    let projection = optics.Projection { lens, frame_width: 640.0, frame_height: 400.0 }
    let scene = optics.Environment { projection, sky: optics.rgb8(57, 87, 118) }
    let floor = deluge.bounds(0.0, 0.3, -0.01, 8.0, 8.0, 0.02)
    scene.objects.push(optics.block(floor, optics.rgb8(210, 225, 232)))
    scene.cards.push(optics.card(optics.v3(-0.4, 0.6, 0.55), optics.v3(0.5, 0.0, 0.0),
        optics.v3(0.0, 0.2, 0.0), optics.ONE.scale(2.5), 0.2))
    let liquid = optics.Liquid.from_linear_transmission(optics.v3(0.27, 0.68, 0.85), 0.05)?
    let view = settings.prepare_serial(frame.xyz, frame.h, liquid, scene, [])?
    let pixels = settings.render_serial(view)
    let image = optics.develop_with(pixels, 640, 400, .AgX)
    std.sys.Fs.write_atomic("tank.png", image.png())?
}
```

The renderer also accepts a flat array of world positions from any particle source. Each triple holds x, y and z in metres. `frame.h` is the simulation cell width, with eight markers per full cell. For lower-level control, the same pipeline splits into three stages.

1. Pass the `f32` position array, cell width and `deluge.SurfaceOptions {}` to [`deluge.reconstruct`](fluid/field.blood). The result is a scalar field. Invalid coordinates or options return `.InvalidInput`. A field exceeding the size limit returns `.TooLarge`.
2. Move that field into [`optics.Volume.new(field)`](render/volume.blood). Use `volume.intersect(ray, near, far)` to query the first surface crossing. The result includes the ray parameter, surface normal and whether the ray enters the liquid. For an external scalar lattice, use `Volume.from_field(field)?`. Call `volume.rebuild()?` after editing the lattice or threshold.
3. Combine the volume, a liquid material and an environment in [`optics.View`](render/light.blood). Call [`view.expose(settings)`](render/camera.blood) with a task provider to obtain linear RGB values. Convert them with `optics.develop(linear, width, height)` and call [`image.png()`](render/png.blood) for encoded bytes.

Use `solver.snapshot()` for full-precision positions or fill a reusable `Vec<f32>` with `solver.positions(mut xyz)`. If you reseed, pass `solver.particle_weights` after `xyz` to `prepare_weighted_serial` or `prepare_weighted`. An empty weights array means equal volumes. For parallel reconstruction and tracing, use `settings.prepare(...)` and `view.expose(...)` inside a `std.tasks.PoolTasks` provider. The serial and parallel paths use the same sample sequence. Custom [textures](render/instance.blood) work with `expose_serial_with` or `expose_with`. Parallel shaders must implement `std.Shareable`.

### Control cost and appearance

Choose an editable [preset](render/settings.blood). Width and height must be positive, with at most 268,435,456 pixels. Call `settings.exposure.validate()?` and `view.validate()?` before exposing user-supplied settings. Plan the memory for the scene, image and filter buffers separately.

| Preset | Samples per cell edge | Voxel cap | Camera samples per pixel | Noise limit | Interfaces | Filter passes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `.Preview` | 1 | 32 million | 1 | Off | 4 | 0 |
| `RenderSettings.fast(w,h)` | 2 | 128 million | 2 | Off | 10 | 1 |
| `.Standard` | 2 | 128 million | 4–8 | 0.025 | 10 | 2 |
| `.Final` | 3 | 512 million | 8–24 | 0.008 | 16 | 3 |
| `RenderSettings.detail(w,h)` | 3 | 512 million | 16–64 | 0.006 | 16 | 1 |

**Fast and Detail are new in v1.3.0.** Use Fast to frame a shot on the Standard surface. Try Detail for close-ups on the Final surface. In [two 640 × 400 shots](research/optics/weights/README.md#time-to-a-png) on an M2 Max, Fast saved 42.6% and 51.2% of frame time versus Standard. [Displayed RGB error](research/optics/README.md#measured-at-640--400) rose by 0.81–1.91 levels on an 8-bit scale. Detail took 2.19× and 2.37× Final and reduced the error by 48–49% against a higher-sample reference. Timings are medians of paired ratios through PNG encoding. They exclude simulation and disk writes. Press `v` in the [viewer](demos/README.md#interactive-terminal-viewer) to compare settings without advancing the simulation.

For motion, [compare the glass tank](research/optics/motion/README.md). Both water and camera move across 12 frames. Fast saved 29.6% of the paired frame time versus Standard at 320 × 200. Detail reduced mean displayed error from 2.29 to 0.91 levels versus Final. The offline viewer includes slow playback, magnification and a choice of three timing sessions.

To [preview the final silhouette](API.md#preview-a-final-surface), prepare Detail once and reduce just the image size and sample count. For a sequence, reuse an [`optics.RenderWorkspace`](render/workspace.blood) and call `settings.render_png_parallel(mut work, view, .AgX)?` inside a task provider. The [materials demo](demos/materials/main.blood) also shows the custom texture variant.

- **Geometry** — Increasing `surface.samples_per_cell` from 2 to 4 needs roughly eight times as many voxels. Set `surface.smoothing` to 0–32 for optional curvature smoothing. Use `deluge.plan_surface(xyz, h, settings.surface)?` to inspect `voxels()` and `work_bytes()`. The `surface.memory_limit` budget covers estimated reconstruction storage, including smoothing scratch.
- **Sampling** — `exposure.samples` sets the maximum. Every four rays, starting at or above `min_samples`, the sampler checks each linear RGB channel’s estimated standard error. Set `noise_limit` to zero to use every ray. Use `render_serial` or `render_parallel` to include the preset’s spatial filter. Calling `view.expose` returns the raw exposure.
- **Lighting** — `transport.interfaces` and `cutoff` bound transmission. Standard and Final, including their Fast and Detail variants, enable spray and an incident-light grid. Set `scatter` to `.None` to skip that grid. The [camera](render/camera.blood) takes a world-space eye, target and up vector. Focal length and principal point use projection pixels. `scene.far_clip` limits each ray segment in metres.
- **Material** — `Liquid.from_linear_transmission(rgb, depth)?` takes linear fractions from 0 to 1 measured through a thickness in metres. Edit `ior`, `roughness` and `return_color` independently. Use [`Pigment.from_particles`](render/pigment.blood) for spatially varying transmission.
- **Sequences** — Reuse a [`RenderWorkspace`](render/workspace.blood) and `View` with `refresh_serial` or `refresh_parallel`. Refresh replaces the field and clears per-frame effects. Restore pigment, drops, foam and lighting maps before exposure. After `settings.render_png_serial(mut rws, view, .AgX)?` the byte stream is in `rws.png_bytes`. [Tests](render/workspace_tests.blood) check for zero Blood heap allocations and buffer copies on the warmed serial path at sufficient capacity.
- **Output** — Use [`develop_with`](render/tonemap.blood) or `develop_16` for display images and `encode_pfm` for a linear floating-point master. [`extract_mesh`](fluid/mesh.blood) exports indexed marching tetrahedra. [DLG frames](fluid/frames.blood) retain quantized positions. [WET files](fluid/wet_cache.blood) store coating and airborne droplets. [Interpolation](fluid/interpolate.blood) assumes append-only primary markers and increasing spray IDs. Use a [checkpoint](fluid/checkpoint.blood) to restart a simulation.

## 2. Numerical methods

### 2.1 Momentum transfer and projection

A full cell starts with eight markers of volume $h^3/8$ each. [Reseeding](fluid/reseed.blood) splits or merges these volumes within a phase. The optional narrow-band `trim_interior` deliberately discards volume. Following [Bridson and Müller-Fischer, §6.1](https://www.cs.ubc.ca/~rbridson/fluidsimulation/fluids_notes.pdf#page=61), the optional stratified sampler perturbs one marker per octant before evaluating the seed predicate. At maximum jitter the range spans 98% of the octant width. This breaks up regular rows in thin sheets. A partially filled cell can receive different marker counts for different seeds. Positions and velocities are single precision. The clock and dot-product accumulation use double precision. The [staggered grid](fluid/grid.blood) stores normal velocities on faces, with pressure and occupancy at cell centres. For each component, trilinear weights transfer particle momentum to grid faces. Empty faces next to liquid receive extrapolated values where possible. Solid faces carry prescribed normal speeds and tangential ghost samples impose free slip.

Let $I_p$ interpolate the grid at marker $p$, $u^0$ denote the grid velocity before forcing, and $u^+$ the projected field. With FLIP fraction $b$ and the filter off, the velocity update is

$$
v_p^+ = (1-b) I_p u^+ + b \left[v_p^0 + I_p(u^+ - u^0)\right].
$$

A small PIC component damps particle noise. The `floor_drag` option reduces the effective blend near the floor. The solver limits component travel to 0.97 cells per step and advects with the interpolated grid velocity plus an optional fraction of the subgrid residual. Midpoint advection applies this residual at both stages. [Voxel contact](docs/AUDIT.md#advection-and-solid-contact) follows the order in which the trajectory crosses grid faces. The [affine transfer](fluid/affine.blood) instead carries three velocity gradients per marker, evaluating the local affine field at each face and differentiating the interpolant on return. Its basis follows [Jiang et al., 2015](https://www.math.ucdavis.edu/~jteran/papers/JSSTS15.pdf) and [Jiang, Schroeder and Teran, 2017](https://arxiv.org/abs/1603.06188). With `adaptive_apic`, a cell holding $n$ markers scales the affine contribution by $\min(1,n/4)$. The [affine tests](fluid/affine_tests.blood) verify reproduction of a linear field in the interior. Boundary contacts and merging can change angular momentum.

The [pressure solve](fluid/pressure.blood) uses the scaled unknown $q=\Delta t\,p/(\rho_{ref} h)$. Each liquid row sums the conductances of its open faces on the diagonal. Its off-diagonal entries are the negative conductances to liquid neighbours. In a uniform liquid each interior conductance is one. With [multiple phases](fluid/phase.blood), let $r_i$ be the volume-weighted density relative to phase zero, with density ratios clamped to 0.05–20. The face shared by two liquid cells uses $2/(r_i+r_j)$. All phases share one velocity field.

At air, the base conductance is $1/r_i$. The optional [ghost surface](fluid/capillary.blood) uses deposited marker volume to choose pressure centres and divides the conductance by a directional distance. The usual range is 0.001 to 1 cell. At a [well-supported crossing through a pressure centre](docs/BALANCE.md#pressure-at-the-waterline), the lower bound along the surface normal can fall to 0.000001 cell. With surface tension, the [filtered curvature jump](fluid/curvature.blood) includes a [velocity correction for short ripples](docs/TRANSFER.md#predicting-short-ripples). The pressure equation and velocity update use the same conductance and jump. On a shortened cut with a nonzero jump the solver works with the difference, then restores the full pressure for callers. A marker can also sample a face between two air cells. Where a marker has deposited enough mass to normalize momentum, the solver extends the pressure change to that face.

With [filtered FLIP](docs/TRANSFER.md#the-velocity-filter), a local velocity fit replaces a fraction of $v_p^0$ in the update above. Deposition and projection use the original velocities. With subcell pressure enabled, the [surface estimate](docs/ACCURACY.md#pressure-and-the-flip-residual) also accounts for the FLIP fraction and fit strength. The fit defaults to off. Dense bands now reuse neighbouring planes to reduce the work per marker.

The warm-started conjugate-gradient solve uses modified incomplete Cholesky or a geometric multigrid V-cycle for uniform density. The variable-density solve uses diagonal preconditioning. Each [sealed component](fluid/pressure_tests.blood) has one pressure reference. To handle incompatible fluxes, the solver subtracts each component’s mean right-hand side. Check `stats.sealed_regions` and `stats.flux_mismatch` alongside `stats.final_rms`. The mismatch reports the largest absolute mean removed, in m/s. The residual tracks convergence of the corrected system.

The [component solver](fluid/viscosity.blood) uses a face-centred Laplacian. With $a=\nu\Delta t/h^2$, it uses forward Euler for $a\le 0.162$ at free slip. Larger steps and wall friction select backward Euler. Both schemes skip unsupported air samples. The displacement bound in `step_bound` controls advection. Refining the step also improves temporal accuracy.

The [coupled strain solver](fluid/strain.blood) follows the energy formulation of [Batty and Bridson, 2008](https://www.cs.ubc.ca/~rbridson/docs/batty-sca08-viscosity.pdf). Normal differences are evaluated at cell centres. Each edge shear combines two perpendicular velocity differences. With face masses $M$, difference operator $B$ and nonnegative stress weights $W$, the solve for the correction is

$$
(M+B^T W B)\Delta u=-B^T W B u.
$$

This implementation estimates volume fractions from deposited marker weights, uses voxel walls and omits unsupported shear stencils. It approximates the free surface condition. The [tests](fluid/strain_tests.blood) distinguish rigid rotation from pure shear and check momentum and energy. `solver.viscous_stats` reports the implicit residuals separately from pressure. Even at zero viscosity, transfer, contact drag and finite resolution affect apparent thickness.

#### Wave timing and amplitude

[Surface balance in v1.2.3](docs/BALANCE.md) explains why a level pool could accelerate sideways when the waterline crossed a pressure sample. Across 2,064 tests the worst horizontal face speed in the surface layer fell from 50% of a gravity step to less than three millionths. The [median over those cases](research/balance/results/summary.tsv) was unchanged. Rotating the wave and its particles together also resolved most of an apparent directional difference. Mirrored starting positions reduced amplitude error in 81 of 96 comparisons and increased timing error in 86. The seeding options stay unchanged. [Illustrated report](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.3/Deluge-Surface-Balance.pdf) · [Study archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.3/Deluge-v1.2.3-Surface-Balance.zip)

A [follow-up on still water and surface tension](research/water/README.md) found that adjusting the initial particles reduced median RMS speed by 26% and 33% at two depths. We rejected the adjustment because it made some waves less accurate. In a separate first-step test, the solver applied only 46.22% of the ideal pressure jump for the fifth mode on a 32-cell regular grid. The [calculation](research/water/impulse/README.md) predicted 46.24% for that case. At the [first expected crossing](research/water/public/CROSSING.md), about half the initial displacement remained in two runs of that wave. A [separate first-step test](research/water/public/README.md) measured sensitivity to waterline height and pressure tolerance.

With `ghost_surface` enabled, Deluge [reconstructs the liquid level](docs/ACCURACY.md#estimating-a-level-from-moving-markers) from adjacent marker volumes and smooths along connected surface columns. The [pressure filter](docs/ACCURACY.md#why-a-pressure-filter-changes-the-period) compensates for part of the long-wave delay introduced by the grid and marker transfers. Near air, small volume errors produce smaller position corrections.

[![Measured amplitude and phase over 100 periods with regular APIC markers at 32 cells](docs/accuracy.svg)](docs/ACCURACY.md#gravity-waves)

In the v1.2.1 study of [28 held-out gravity waves](docs/ACCURACY.md#held-out-channel-tests), the median absolute phase error after 40 periods fell from **0.1332 to 0.0220 cycles** against an independent nonlinear reference. The median amplitude error rose from **5.59 to 7.96 percentage points**. In 16 paired still-water runs, the median peak marker speed fell from 2.22 to 1.59 mm/s. The final RMS speed rose in ten.

The [standing-wave study](docs/DAMPING.md) tests how marker placement affects the pressure calculation for small gravity waves. Pairing initial marker offsets lowered peak speed in all 16 still-water tests with jitter. None of the 12 moving waves improved in both amplitude and phase. [Read the illustrated PDF](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.2/Deluge-Standing-Waves.pdf) or [download the raw data and Blood programs](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.2/Deluge-v1.2.1-Standing-Waves.zip).

* **Start with APIC** for the water preset. Across [18 longer runs](docs/ACCURACY.md#gravity-waves) all three transfers improved in phase. Final amplitude error fell in five of six APIC cases, two of six fully filtered FLIP cases and three of six 98% FLIP cases.
* **Check peak speeds** with [FLIP and subcell pressure](docs/ACCURACY.md#fast-particles-with-flip). At 32 cells, unfiltered 100% FLIP reached 7.09 times the reference surface speed in a gravity wave. A 98% blend reached 1.30 in the same window. The full velocity fit can overshoot the target amplitude. [Capillary waves](docs/ACCURACY.md#waves-with-surface-tension) have different tradeoffs.
* **Check marker placement** when refining the grid. In a [full rotating tank](docs/ACCURACY.md#rotating-tank) a regular lattice developed gaps even when particles followed the analytic flow. Stratified sampling improved pressure coverage in that test. A [follow-up study](research/vortex/README.md) found lower velocity error in full tanks but higher errors in some wave heights. The new [full-tank API](API.md#fully-filled-tanks) keeps this assumption separate. [Tests of the individual changes](research/wave-components/README.md) explain why the water preset retains its existing step.

Download the [offline comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Comparison.html) to explore the wave and column runs and compare 30 splash renders. The [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) includes the CSVs, Blood programs, alternative methods and model-checking counterexamples. See the earlier studies on [transfer](docs/TRANSFER.md), [wave stability](docs/STABILITY.md) and [free surfaces](docs/FREE_SURFACE.md).

### 2.2 Reconstructing and tracing liquid

The [field builder](fluid/surface.blood) sorts positions into spatial bins while preserving source IDs. Weighted neighbourhood covariance estimates the orientation of thin sheets. Regularization limits degeneracy and determinant normalization preserves individual kernel volume. The method adapts [Yu and Turk’s anisotropic reconstruction](https://faculty.cc.gatech.edu/~turk/my_papers/particle_surfaces_tog.pdf). The sampled density is a sum of compact kernels proportional to $\max(0,1-r^2)^3$. The level is relative to the expected density of eight markers per cell. Optional [smoothing](fluid/fairing.blood) reduces ripples, then adjusts the field to recover its pre-filter mesh volume. The [thin-sheet measurements](docs/AUDIT.md#reconstruction-and-optics) distinguish this quantity from the physical volume of the markers.

The [volume index](render/volume.blood) skips empty regions at 16, 4 and 1 cell scales. Restriction of a trilinear field to a ray is cubic. Splitting the interval at stationary points exposes two crossings even when the endpoints have the same sign. The renderer searches in increasing distance for the first crossing. Relevant precedents include [Marmitt et al., 2004](https://www.sci.utah.edu/~wald/Publications/2004/iso/IsoIsec_VMV2004.pdf) on voxel roots and [Wald et al., 2005](https://www.sci.utah.edu/~wald/Publications/2005/IsoSurfaceRT/download/wald_TVCG05.pdf) on traversal. Our index uses regular blocks.

The [optics kernel](render/light.blood) samples a visible GGX micro-normal, evaluates unpolarized Fresnel reflection and Snell refraction, and follows the transmitted path through successive liquid and dielectric glass interfaces. Total internal reflection redirects the ray. For a homogeneous path of length $d$, each channel transmits $T_c(d)=\exp(-\sigma_c d)$. See [PBRT on specular interfaces](https://www.pbr-book.org/4ed/Reflection_Models/Specular_Reflection_and_Transmission) and [transmittance](https://www.pbr-book.org/4ed/Volume_Scattering/Transmittance). [Pigment](render/pigment.blood) integrates a varying extinction along the ray while keeping a shared index of refraction. An incident-light grid modulates single scattering. [Area lights](render/floor_light.blood) sample visibility from a horizontal receiver. A separate [photon map](render/caustics.blood) estimates refractive caustics. Reflections and shadow queries have finite budgets.

For [denoising](render/denoise.blood), `View.expose_aov` records per-pixel guides, sample counts and variance. `denoise_atrous_svgf` filters one frame. Create one [`SvgfHistory.new()`](render/temporal.blood) per camera. Supply motion vectors to reproject earlier samples and reset history on cuts. The [eight-frame comparison](docs/AUDIT.md#temporal-reconstruction) measures colour error, flicker and how the filter handles newly revealed pixels.

### 2.3 Spray, spreading and retained pigment

[Spray](fluid/spray.blood) samples the fast interface, advances secondary droplets under drag and gravity and resolves the first crossing of a finite receiver. A camera-space tile index bounds candidate droplets for [moving sphere intersections](render/droplets.blood). Large projected footprints automatically use coarser tiles, keeping at most 16,777,216 references or one per droplet for larger inputs. Entering and exiting a spherical bead gives an analytic optical chord. The bulk field is sampled once per frame. Shutter sampling applies to the moving beads.

[Wall contacts](fluid/walls.blood) also track primary marker arrivals. Each footprint expands over four samples with an oblique stretch and satellite spots. A subcycled finite-volume pass drains mobile liquid down the panel, while a persistent mask records the retained stain. The representation draws on [surface droplet flow](https://faculty.cc.gatech.edu/~turk/my_papers/shallow_water_drops.pdf) and [structured surface wetting](https://ep.liu.se/en/conference-article.aspx?Article_No=3&issue=7&series=ecp). Spray and pigment are one-way visual models. Their mass is not subtracted from the bulk.

### 2.4 Moving boundaries

A [`deluge.Pivot`](fluid/body.blood) couples a compound solid to fluid pressure about a fixed vertical axis. Construct it with `deluge.Pivot.new(x, y, inertia)` using a positive moment of inertia. Add boxes at their rest positions to `pieces`. Call `pivot.place(mut water)` before filling and before each solver step, then `pivot.advance(water, dt)` after the step.

Each exposed face receives the normal component of the solid velocity. The pressure solve supplies a signed angular impulse

$$
\Delta L_z = \rho h^3 \sum_f q_f \ell_f,
\qquad
\ell_f = \big[(x_f-x_0)\times n_f\big]_z ,
$$

where $x_0$ is the pivot, $x_f$ is the face centre and $n_f$ points from liquid to solid. The pressure at the face is extrapolated from cell centres where a second liquid sample of matching density is available. The integrator applies dry friction, angular damping and travel limits. The next placement updates the occupied cells and moves trapped markers outside the solid.

For several independent pivots, call `deluge.place_pivots(mut bodies, mut water)` before the pressure solve and advance each body afterward. For full 3D translation and quaternion rotation, [`deluge.RigidBody`](fluid/rigid.blood) couples fluid pressure forces, torques, buoyancy, particle evacuation and wetted added-mass stabilization to `optics.Instance.from_quat`. [Tests](fluid/body_tests.blood) and [physics tests](fluid/physics_tests.blood) cover signed torque, opposing tractions, prescribed face speed, static cells, friction and 6-DOF buoyancy. For a variational treatment of joint fluid and rigid-body dynamics, see [Batty, Bertails and Bridson, 2007](https://uwspace.uwaterloo.ca/items/f5cb877f-1b56-4ff5-81d9-f7473a5e7f1a).

## 3. Validation against a collapsing column

We tested the v1.2.1 water preset in an eight-cell slice against [Martin and Moyce’s collapsing column](https://doi.org/10.1098/rsta.1952.0006) with a 57.15 mm base and twice that height. The table gives dimensionless travel times from the 1.44 station and the height remaining at two instants. The last column is the fall between those instants. The [experiment](docs/AUDIT.md#collapsing-column-experiment) defines the measurements and comparison bands. The [latest results](docs/ACCURACY.md#collapsing-column) cover three transfers, three resolutions and an inviscid control.

| Model | Cells across base | ΔT to 3.00 | ΔT to 4.11 | H(1) | H(2) | Fall |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Reference | | 1.320 | 2.140 | 0.806 | 0.500 | 0.306 |
| Water, APIC | 12 | 1.335 | 2.125 | 0.804 | 0.497 | 0.307 |
| Water, APIC | 24 | 1.446 | 2.188 | 0.801 | 0.496 | 0.305 |
| Water, APIC | 48 | 1.399 | 2.141 | 0.802 | 0.497 | 0.305 |
| Water, 98% FLIP | 48 | 1.408 | 2.162 | 0.802 | 0.497 | 0.305 |
| Water, filtered FLIP | 48 | 1.402 | 2.168 | 0.802 | 0.497 | 0.305 |
| Inviscid, APIC | 48 | 1.385 | 2.137 | 0.801 | 0.467 | 0.334 |

All nine water runs in this slice met the [FieldCraft comparison bands](https://tangency-labs.github.io/fieldcraft/oracle.html) and the extra H(1) check. At 48 cells with APIC, the front took 5.96% longer than measured to reach 3.00 and 0.07% longer to reach 4.11. The largest absolute interval errors in the slice rose from [9.05% and 2.17% in v1.2.0](docs/TRANSFER.md#collapsing-column) to 9.55% and 2.24%.

All nine [square-reservoir trials](docs/ACCURACY.md#collapsing-column) passed at a fixed physical width. The largest absolute error in the first interval fell from 8.10% to 7.69%. In the second it rose from 2.22% to 2.26%. Refining the grid did not consistently improve arrival times. The leading marker can detach and the eight-cell slice changes physical width with resolution.

The inviscid control’s final height was 6.60% low with APIC and 6.55% low with FLIP at 48 cells. In a [controlled comparison](docs/AUDIT.md#inviscid-control-settings) in v1.1.0, changing only the initial marker placement to stratified sampling brought both errors below 1%.

[Run the benchmark](demos/README.md#dam-break) to compare serial and pooled execution. The earlier [station plots](docs/AUDIT.md#station-by-station-comparison), [48 square-reservoir trials](docs/AUDIT.md#sensitivity-to-marker-placement) and [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Measurements.zip) refer to v1.1.0. The [research audit](docs/AUDIT.md) also covers buoyancy, optics, surface quality, GPU dispatch and image error.

## 4. Performance

In the [serial wave tests](docs/ACCURACY.md#cost-of-the-velocity-fit) on an Apple M2 Max, fully filtered FLIP used **10.8–11.1% less median CPU time** in v1.2.1 than in v1.2.0. APIC and unfiltered FLIP used 0.4–1.2% more. At 100% FLIP, enabling the fit still added 38.6–39.4% at the two grid sizes. These timings cover simulation and diagnostics. Rendering is separate.

In [two render sequences](research/optics/README.md#what-changed-at-the-same-settings), Preview, Standard and Final matched v1.2.3 byte for byte in both linear RGB and PNG across 72 paired renders. In a [separate timing run](research/optics/weights/README.md#comparing-with-v123) at 640 × 400, 70 of 72 repeated comparisons of those settings favoured v1.3.0. In the separate 1920 × 1200 run before the filter change, six more pairs matched and peak process memory fell by 24–44%. [Orbiting a paused shot](research/optics/orbit/README.md) can skip surface reconstruction entirely.

[Particle transfers](fluid/concurrency_tests.blood) preserve the order of contributions to a given face across worker counts. Parallel work includes particle updates, grid operations, reconstruction, irradiance and camera exposure in runs of 128 pixels. The checks compare serial and pooled results within a build. Floating-point results may vary by compiler, hardware and particle order. For a reproducible shot, [keep one compiler version](research/optics/versions/README.md) throughout.

For the water image above, switching from Preview to Final grew the density field from **520,905 to 12,398,265 voxels** at the same 640 × 400 output size. The solver still took 126 steps. If the field is too large, reduce `samples_per_cell`. If reflections look noisy, increase the ray budget. [Render the materials study](demos/README.md#materials) to see separate times for the solve, view construction and tracing.

Run `tools/blood bench --samples 9` to measure individual operations. The [1.0.1 and 1.1.0 timing ranges](docs/AUDIT.md#performance-measurements) overlapped in all seven tests on a busy machine. The [allocation tests](render/workspace_tests.blood) check a separate property. Once warmed, a serial workspace can refresh a surface, render, filter and encode a PNG without allocating new Blood buffers.

## License

Licensed under the [MIT + No Capture License (MITNC-1.1)](LICENSE) (`SPDX-License-Identifier: LicenseRef-MITNC-1.1`, source-available). Free to use, copy, modify, merge, publish, distribute, sublicense and sell for all non-Excluded parties. See [LICENSE](LICENSE) for full terms.
