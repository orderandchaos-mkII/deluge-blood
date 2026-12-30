# Changelog

## v1.3.0 (2026-12-30)

- Correct the title card, chapter, captions and metadata for [The Shining Elevator](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-v1.3.0-Elevator.mp4). The original 24-second shot and audio are unchanged.
- Add [Fast and Detail](README.md#control-cost-and-appearance) for framing a shot and resolving fine reflections. The existing Preview, Standard and Final settings keep their defaults. Press `v` in the [terminal viewer](demos/README.md#interactive-terminal-viewer) to compare exposures.
- Batch surface fits and volume estimates, reuse [camera and filter storage](API.md#reusable-animation-buffers) for linear RGB and PNG output, and skip unused work on visibility rays. The [render study](research/optics/README.md) records image differences, frame times, memory use and the limits of each comparison.
- Speed up the [normal weight](research/optics/weights/README.md) in both spatial filters. Preserve the general power function for custom exponents. Compare three timing sessions on the same images in the offline viewers.
- Add [EnclosedFlow](API.md#fully-filled-tanks) and its own restart format for a single liquid filling a stationary rectangular box. This solver uses the previous step's velocities and affine gradients when the interval stays fixed. [Rotating tank and cube trials](research/enclosed/README.md) measure its accuracy. Separate the effects of speed and marker placement on kinetic energy and [measure time step changes](research/enclosed/intervals/README.md).
- Keep free-surface stepping unchanged. [Wave tests](research/wave-components/README.md) isolate how the position and grid updates affect damping. The [vortex](research/vortex/README.md), [still-water](research/water/README.md) and [column](research/column/README.md) studies include inputs and instructions for repeating the comparisons.

## v1.2.3 (2026-12-30)

This patch fixes false sideways motion in level pools with `ghost_surface` enabled. The public APIs, options, renderer, file formats and host ABI are unchanged.

- [Adapt the minimum pressure distance](docs/BALANCE.md#pressure-at-the-waterline) to well-supported level surfaces crossing a pressure centre. Avoid a spurious sideways gradient when two nearly half-full samples round in opposite directions.
- Solve for [pressure relative to the capillary jump](docs/BALANCE.md#surface-tension) on shortened cuts, preserve the small air-side difference and restore scaled pressure for callers.
- Exercise pressure assembly with [240 model states](fluid/centre_model_tests.blood) and [regressions](fluid/centre_tests.blood) for stale guesses, phase inertia and parallel stepping.
- Publish [still-water, rotation and mixed-wave comparisons](docs/BALANCE.md) and [Blood reproduction tools](research/balance/README.md). Mirrored seeding remains experimental. The release checks run 2,064 surface crossings and 336 level and stepped pools and [180 paired boundary-pressure tests](research/balance/README.md#impose-a-uniform-boundary-pressure), then rebuild both figures and the paired summaries.
- Declare the viewer’s direct `terminal` and `ui.tokens` dependencies and test [Blood 0.0.26](API.md#blood-0026) alongside the pinned 0.0.22 release toolchain. Preserve the rejected input position in the wave demo across both runtimes. A [checkpoint comparison](research/balance/RECORD.md#same-starting-state) separates changes in the initial velocities from changes during simulation.

## v1.2.2 (2026-12-29)

This patch publishes the [standing-wave study](docs/DAMPING.md) and checks its results during release verification. The study measures v1.2.1. The solver, renderer, defaults, file formats and host ABI are unchanged.

- Test how marker placement affects the surface used for pressure. Pairing initial offsets reduced peak speed in all 16 jittered still-water cases. None of the 12 moving waves improved in both amplitude and phase. The experimental methods remain outside the libraries.
- Include the [sources and equations](research/damping/METHODS.md), Blood analysis, case lists and tables. Download the [illustrated report](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.2/Deluge-Standing-Waves.pdf) and [reproduction archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.2/Deluge-v1.2.1-Standing-Waves.zip) for the raw histories.
- Create output directories from the actual job list, copy the worker before launching a run and reject incomplete case lists. Rebuild five summary tables and two plots from the saved observations.

## v1.2.1 (2026-12-29)

This patch improves the timing of standing gravity waves and reduces peak speeds in the still-water tests. Public Blood entry points, option defaults, checkpoint and frame formats and the host ABI are unchanged. Rebuild simulation caches when changing versions within a shot.

- Estimate subcell pressure heights from connected surface columns. Exchange corrections in pairs across steps and avoid smoothing through solids or thin air gaps. With `ghost_surface` enabled, the short-wave pressure response accounts for the fraction of FLIP velocity carried without a fit.
- Ease small marker spacing corrections near a free surface. Preserve the full response to large errors and in supported interior cells.
- Reuse adjacent grid planes in dense FLIP velocity fits. Sparse bands keep the single-plane calculation. Both schedules produce the same corrections in the [transfer tests](fluid/flip_tests.blood).
- Add [Blood model checks](docs/ACCURACY.md#model-checking) for surface links, pressure cuts and scratch space as well as transitions between fit schedules. The measurement archive includes seven faulty variants with replayable counterexamples.
- Compare [wave timing and height](docs/ACCURACY.md) with a nonlinear potential-flow solution. Across 28 held-out APIC and fully filtered FLIP waves the median phase error after 40 periods fell from 0.1332 to 0.0220 cycles. Median amplitude error rose from 5.59 to 7.96 percentage points. All 12 additional FLIP cases improved on both measures. Watch for high marker speeds with unfiltered FLIP, especially under surface tension.
- Add still-water, square-tank and independent reference commands to [the wave demo](demos/README.md#still-water-a-nonlinear-reference-and-square-tanks). The [offline report](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Comparison.html) and [reproduction archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) include alternative methods, negative results and 30 matched splash frames.

## v1.2.0 (2026-12-29)

This minor release adds `Options.flip_filter`. It defaults to zero. The numerical fixes can change trajectories even with the filter off. Rebuild simulation caches when switching versions within a shot. Existing checkpoint and frame formats and the host ABI remain unchanged.

- Fit local particle velocities before the FLIP update. The filter accounts for marker volume and phase density. It works with serial and pooled stepping. PIC and APIC skip the fit.
- Preserve the motion of isolated droplets in midpoint advection. Extend the same samples for APIC gradients and distinguish an unsupported face from a real zero speed. Use the mass that normalized momentum when extending pressure and velocity in mixtures.
- Allow stronger marker spacing corrections under weak capillary pressure gradients. Retain the displacement bound of one thirty-second of a cell per axis. Use differences in surface velocity to predict pressure changes on short ripples.
- Compare amplitude, phase and local motion over 100 periods. The [study](docs/TRANSFER.md) covers sensitivity to marker placement, resolution, time step and wave height. [Explore the charts and splash frames](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Comparison.html) or [download the measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.0/Deluge-v1.2.0-Measurements.zip).
- Give the splash demo more space for spray. Match the camera to simulated time so a still and a strided preview frame the same instant identically. Report clearance from the tank sides and ceiling and the number of markers outside the image.
- Add a Blood model check for reuse and partitioning of filter storage. The archive includes three deliberate faults and the shortest failures found for each.

## v1.1.2 (2026-12-28)

This patch reduces local currents in sustained waves and improves pressure estimates on fine curved surfaces. Public Blood entry points, file formats and the host ABI are unchanged. Rebuild cached simulations before continuing a shot across versions.

- Keep pressure in well-supported interior cells that temporarily lack marker centres. When `ghost_surface` is enabled, apply a bounded correction to marker positions under a pressure gradient. Use the local capillary speed to limit that correction when surface tension is active.
- Estimate curvature at wider scales where a connected patch supports it. Separate the local volume fields of nearby liquid bodies to reduce pressure errors across air gaps.
- Track waves for up to 100 periods. Test fixed-size cavities, pairs of cylinders, and sensitivity to marker placement, amplitude, channel width and step size. The [study](docs/STABILITY.md) includes remaining errors and reproduction steps. [Compare the charts](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Comparison.html) or [download the measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Measurements.zip).
- Expand the Blood model checks for prescribed boundary speeds and moving solids. Check insertion order, reverse indices, clears, pose swaps and preservation of stationary obstacles.

## v1.1.1 (2026-12-28)

This patch fixes pressure and motion at liquid surfaces. Public Blood entry points, checkpoint and frame formats, and the host ABI are unchanged. Rebuild simulation caches before continuing a shot with the updated solver.

- Estimate the free-surface height from the two cells straddling the interface. Extend the pressure impulse to normal and tangential faces sampled by markers, using a linear extrapolation where two samples exist.
- Adapt the curvature filter to normal alignment and mean curvature on each connected surface. Start capillary rows with a diagonal estimate when their stored pressure is zero.
- Check translated slabs, sustained waves, local marker speeds and pressure in drops and cavities. Run `tools/measure.sh .work/surface-results surface` to repeat the [comparison with v1.1.0](docs/FREE_SURFACE.md). The [measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.1/Deluge-v1.1.1-Measurements.zip) and [splash comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.1/Deluge-v1.1.1-Comparison.html) are available separately.

## v1.1.0 (2026-12-28)

This minor release adds public Blood APIs and keeps the 1.0 entry points, unweighted file layouts and host ABI. The [audit](docs/AUDIT.md) lists the failures that prompted each change and the measurements used to check it.

### Simulation

- Apply matching face coefficients and capillary pressures in the pressure solve and projection. Track sealed components at variable density, support open drains on all six faces and limit explicit capillary steps.
- Restore hydrostatic balance at walls with directional distances to the free surface. Expose the cells used by the pressure solve through `Solver.pressure_cells()`. Measure gravity, capillary and combined waves and check peak velocity as the time step changes.
- Correct the sign of the pressure jump on spherical drops. Resolve both principal curvatures, filter pressure jumps along the surface and preserve the thickness of thin sheets. Check spheres, cylinders and empty cavities as well as sustained rest and oscillation.
- Track inlet fractions in double precision. Add checked grid reservations, marker insertion, phase registration, prescribed speeds and inflow updates. Honour CFL fractions below 0.01. Check the interval and live options on manual checked and observed steps.
- Resolve voxel collisions in travel order. Leave resting markers in place and allow slow markers to cross open outlets. Use the FLIP drift at both midpoint stages and sample the two outlet guards symmetrically.
- Preserve exact cache endpoints, validate coating layouts and let a final partial group of markers produce spray.
- Keep particle volume, phase, pigment and APIC state aligned through reseeding and compaction. Use volume for reconstruction and mass for momentum. Preserve contribution order in pooled deposition.
- Improve variable viscosity, rigid-body pressure forces and rotation. Correct mesh occupancy, simple concave OBJ faces and shared isosurface vertices.
- Reject Carreau coefficients that lead to negative viscosity. Preserve constant-viscosity limits of the power and Carreau laws and document the density scaling of Bingham yield stress.
- Validate checkpoint contents before changing live state. Continue to read CKP1 and CKP2. Use the new CKP3 format only for weighted markers.

### Rendering

- Add weighted surface reconstruction and optional volume-corrected smoothing. Integrate per-marker absorption, sampled floor lighting and scene-aware caustic visibility.
- Check external scalar fields and rebuild their acceleration structures after edits. Bound spray indexing memory by combining camera tiles for large sweeps.
- Fix strict ray bounds, partial packets, triangle edge cases, dielectric exits, volumetric compositing and image decoding.
- Sample visible GGX normals. Keep transmitted and reflected rays on their respective sides of the surface, including at smooth mesh exits. Add `Crossing.geometric` with a default for existing callers.
- Decorrelate neighbouring camera and photon samples. Remove the zero-stream case and keep random coordinates inside their strata.
- Record per-pixel sample counts and variance. Add optional temporal history with `SvgfHistory.new()`, texture-aware render helpers and reusable buffers from surface refresh through serial PNG output.

### Tools and examples

- Run dam-break checks in Blood for the public water preset and the original inviscid control. Include the original thin slice, a fixed-width reservoir, eight seeds and signed errors at the published stations. Report known height errors at higher resolution. Reproduce the numerical data with [`tools/measure.sh`](tools/measure.sh).
- Compare temporal and spatial filtering with an independent 128-ray reference and check disocclusion in the moving-image test.
- Keep the terminal viewer’s Space shortcut independent of button focus. Export the current image and its surface together when keys arrive in the same batch.
- Export an interactive WebGPU snapshot. Correct the GPU classifier, transfer example and readback. Keep the optional host ABI at `0x0100_0000` and report insufficient checkpoint and particle capacity.
- Add a procedural lobby for checkouts without a projection plate. Extend the elevator simulation automatically when the wave reaches the lens late.
- Keep the elevator lights clear of the inlets so refracted rays see the doors through the wave. Stream the edit directly to FFmpeg to avoid a second copy of the frames.
- Verify the two-library ZIP, runnable README examples, native bindings and Wasm exports. Add a [standalone elevator film](demos/README.md#elevator), twelve stills and a separate [technical showreel](demos/README.md#showreel) with eight annotated studies.

### Upgrading from 1.0

Keep using the existing constructors and read paths. After `reseed`, supply `sim.particle_weights` to the weighted reconstruction or preparation methods and use 1.1 or newer to read a CKP3 checkpoint. Preserve the original grid, options and boundary state when restarting. Numerical corrections can change trajectories, surface indices and pixels. See [API compatibility](API.md#compatibility).

## v1.0.1 (2026-12-26)
- **Double-sided dielectric glass refraction (`render/bvh.blood`, `render/environment.blood`)**: Fixed ray-box intersection for transmissive solids (`Object.transmission > 0`) to return the exit face (`t1`) when rays originate inside a glass slab, enabling physically accurate front+back Snell refraction across both BVH and linear paths.
- **Energy-conserving volumetric whitewater & wall-safe crest detection (`render/foam.blood`, `fluid/whitewater.blood`)**: Replaced `d_tau * exp(-tau)` with exact Beer–Lambert segment integration `(1 - exp(-d_tau)) * exp(-tau)` and excluded solid boundary cells from whitewater air-fraction crest scoring (`air_neighbors_27`).
- **Ergonomics & AOV shading (`render/aov.blood`, `fluid/boundary.blood`)**: Added `View.expose_aov_with` and `View.expose_aov_serial_with` so custom `optics.Texture` shaders run in AOV/SVGF passes, plus public `deluge.Inflow.new(...)` constructor for cross-package callers.
- **v1.0 Showreel & documentation (`demos/showcase/`, `README.md`)**: Added the 4-scene v1.0 showreel pipeline (`caustics`, `whitewater`, `multiphase`, `aov`), `encode_v1.sh`, contact sheets, and `Deluge-v1.0-Showreel.mp4` release video.

## v1.0.0 (2026-12-26)
- **Frozen SemVer API & wire-format contract**: Audited and froze the `1.0.0` public surface across `deluge` (`fluid/`), `optics` (`render/`), `deluge.cabi` (`extras/cabi/`), and `deluge.gpu` (`extras/gpu/`); added `deluge.VERSION`, `optics.VERSION`, `FRAME_FORMAT`, `WET_FORMAT`, `CHECKPOINT_FORMAT`, and checked `View.expose_aov_checked` / `expose_aov_serial_checked`.
- **Frozen C11 ABI (`0x0100_0000`)**: Locked `deluge_abi_version() == 0x0100_0000` with C11/C++11 static-asserted header (`deluge.h`) and Python `ctypes` SDK (`extras/cabi/deluge.py`).
- **Cross-platform CI & Wasm32**: Added Linux x86_64, Linux arm64, and Wasm32 (`wasm32-unknown-unknown`) verification in GitHub Actions alongside local macOS arm64 verification (`141` native tests, `0` lint findings).
- **Documentation & frontier references**: Updated [API.md](API.md), [README.md](README.md), and [ROADMAP.md](ROADMAP.md) with the complete v1.0.0 contract, `Particle.SoA` benchmarks (`2.82 ms` APIC, `2.65 ms` FLIP), and 2025–2026 fluid simulation & rendering citations.

## v0.6.0 (2026-12-26)
- **Native `Particle.SoA` & frontier APIC (`fluid/particle.blood`, `fluid/grid.blood`, `fluid/affine.blood`)**: Migrated `Solver.particles` natively to Blood's `@derive(std.SoA)` `Particle.SoA` with contiguous column slices, `f32x4` SIMD `Particle.SoA.max_speed()`, zero-allocation warmed `@budget` serial transport, bit-identical parallel chunk gather, and optional Yao & Zhao (2026) support-adaptive APIC/PIC soft-switch (`Options.adaptive_apic`).
- **4-ray SIMD packet tracing (`render/packet.blood`)**: Added `Ray4` (`simd<f32, 4>`), `Ray4.interval`, coherent `Bvh.intersect4`, `Volume.intersect4`, and `View.expose_packet_serial` (verified bit-identical to scalar rays).
- **SVGF variance-guided denoising & adaptive presets (`render/aov.blood`, `render/denoise.blood`, `render/settings.blood`)**: Added per-pixel Welford Monte Carlo variance AOV (`AovBuffers.variance`), true SVGF variance-guided `denoise_atrous_svgf`, variance-adaptive `Quality.Standard` / `Quality.Final` presets coupled with denoising, and `RenderSettings.render_parallel` / `render_serial`.
- **Live Metal & WebGPU backend (`extras/gpu/`)**: Added `GpuCamera`, frontier fixed-point `atomic<i32>` WebGPU P2G shader (`wgsl_p2g_fixedpoint_shader`), complete MSL & WGSL real-time dielectric raymarcher (`msl_preview_shader`, `wgsl_raymarch_shader`), WebGPU-compliant staging readback `dispatch_raymarch`, interactive HTML5 WebGPU exporter (`export_webgpu_html`), and native Apple Silicon Metal harness (`extras/gpu/metal_host.m`).

## v0.5.0 (2026-12-26)
- **Multi-phase physics (`fluid/phase.blood`)**: Added per-particle phase tags (`Phase`, `Solver.add_phase`, `add_phased`, `fill_phase`, `seed_phase`), variable-density symmetric pressure projection (`rhs_multiphase` / `solve_pressure_multiphase` / `project_multiphase`) for buoyancy/Rayleigh-Taylor overturning, per-cell phase viscosity in the coupled strain solver, miscible vs. immiscible RGB color diffusion (`Solver.diffuse_color`), and backwards-compatible `CKP2` multi-phase checkpoints.
- **Narrow-band adaptive reseeding (`fluid/reseed.blood`)**: Added `Solver.reseed(ReseedOptions)` to split sparse stretched sheets in the free-surface narrow band and merge over-dense pockets while conserving local momentum and phase identity.
- **Whitewater & native foam shading (`fluid/whitewater.blood`, `render/foam.blood`)**: Added unified `Whitewater` (`Spray` / `Foam` / `Bubble`) emission, classification, and buoyant/surface/ballistic advection, plus a 3D DDA `FoamIndex` volumetric shader integrated directly into `optics.View`.
- **Arbitrary SDF rigid bodies (`fluid/sdf.blood`, `fluid/rigid.blood`)**: Added `ShapeSdf` supporting spheres, cylinders, capsules, tori, hollow bowls, multi-blade pitched propellers, CSG operations (`Union`, `Subtract`, `Intersect`, `SmoothUnion`), exact solid-angle `ShapeSdf.from_mesh`, `Grid.voxelize_sdf`, and `RigidBody.from_sdf` with SDF-normal particle evacuation.
- **Refractive floor caustics & AOVs (`render/caustics.blood`, `render/aov.blood`, `render/denoise.blood`)**: Added serial & parallel directional photon-traced `CausticMap` with Beer-Lambert attenuation and bilinear receiver sampling (`View.build_caustics`), single-pass `View.expose_aov` (`beauty`, `albedo`, `normal`, `depth` + visualization PNG helpers), and joint SVGF-style `denoise_atrous_aov`.

## v0.4.0 (2026-12-26)
- **License & roadmap**: Added `MITNC-1.1` (`LicenseRef-MITNC-1.1`) `LICENSE`, `ROADMAP.md` (Path to v1.0), `API.md`, `CHANGELOG.md`, and `tools/verify-release.sh`.
- **Third-party packaging**: Declared explicit `caps: [.Scheduler]` in package manifests and moved benchmark files to `*_tests.blood` so external `blood pkg add github:orderandchaos-mkII/deluge-blood@v0.4.0` installs build cleanly out of the box.
- **Usability & errors**: Added field-specific diagnostics (`field`, `detail`) to `deluge.Error` and `optics.Error`; `Solver.advance` / `advance_parallel`, `Grid.from_bounds`, `Options` physics presets, `Liquid` & `SkyMap` presets, and multi-body `place_rigids` with built-in tank containment.
- **Functionality & features**: Added OBJ mesh parsing (`parse_obj`), `Grid.voxelize_mesh`, binary PLY export (`Mesh.to_ply`), `optics.TriMesh` BVH raytracing, dielectric glass objects (`Object.transmission`, `Object.ior`), `.pfm` & Radiance `.hdr` `SkyMap` loaders, open outflow drains (`Solver.add_outflow`), vorticity confinement (`Options.vorticity`), full zstd solver checkpoints (`CKP1`), `RenderWorkspace`, and edge-stopping A-Trous denoising (`denoise_atrous`).
- **Performance**: Added bit-identical parallel Z-slab `deposit_parallel`, parallel Red-Black Multigrid smoothing, and spill/trap reductions in `reconstruct_parallel`, `transport`, and `Irradiance.new_parallel`.
- **SDK & viewer**: Added stateful checkpoint-backed C11 ABI (`deluge_checkpoint_create`, `deluge_checkpoint_step`, `deluge_extract_ply`, `deluge_abi_version() == 0x0004_0000`) + zero-dep Python `ctypes` wrapper (`extras/cabi/deluge.py`), and play/pause + PNG/PFM/OBJ export in `demos/viewer`.

## v0.3.0 (2026-12-26)
- Blood 0.0.22 SIMD (`f32x4`, `u8x16`), `@derive(std.SoA)`, and hot-loop trap/spill elimination (`-29%` APIC, `-33%` FLIP, `67.8%` loop-proved).
- Work-stealing 16×16 tiled exposure with cancellation, parallel irradiance, and Z-slab parallel grid projection.
- Zero-alloc `SurfaceWorkspace` & `PngScratch` (`@budget` verified), `DLG2`/`WET2` zstd codecs, `@derive(std.Json)`, typed errors, and `Observer` effect.
- Geometric V-cycle multigrid, RK2 midpoint advection, surface tension & ghost free-surface, PowerLaw/Carreau/Bingham strain rheology, 6-DOF `RigidBody` coupling, narrow-band trimming, and Marching Tetrahedra OBJ export.
- Exact hierarchical integer DDA, AABB BVH, equirectangular `SkyMap`, `direct_cards`, quaternion `Instance.from_quat`, `Clamp`/`Reinhard`/`Aces`/`AgX` tonemapping, 16-bit PNG & HDR PFM.
- `pkg/verify` property, differential, and state-space model tests (118 native tests), `extras/cabi`, `extras/gpu`, `demos/viewer`, and `demos/showcase` (4× `960×540 @ 6 spp` clips + contact sheet).

## v0.2.0 (2026-12-25)
- Independent `deluge` and `optics` Blood packages with PIC/FLIP/APIC, component & coupled strain viscosity, `Pivot` coupling, stratified seeding, Martin & Moyce dam-break validation, and standalone demos (`materials`, `dam_break`, `elevator`).
