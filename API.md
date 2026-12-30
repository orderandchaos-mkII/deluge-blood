# Deluge and Optics 1.2 API

`deluge.VERSION` and `optics.VERSION` are both `"1.2.3"`. The two libraries depend only on the Blood standard library at runtime. The [examples](README.md#use-the-solver-independently) cover a complete application. The [transfer study](docs/TRANSFER.md), [stability study](docs/STABILITY.md), [free-surface study](docs/FREE_SURFACE.md) and [1.1.0 audit](docs/AUDIT.md) cover numerical assumptions and measured limits.

## Compatibility

The public entry points in the 1.0 [contract](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.0.1/API.md) remain available throughout 1.x. Version 1.1 adds weighted reconstruction, smoothing, pigment, receiver lighting, temporal history and reusable frame buffers. Version 1.2 adds an optional FLIP filter. Corrections can change numerical trajectories, images and mesh indexing. Rebuild cached footage when switching versions mid-shot.

| Data | Readable in 1.2 | What it stores |
| --- | --- | --- |
| [Particle frames](fluid/frames.blood) | `DLG1`, `DLG2` | Quantized positions at 16 bits per axis. Keep phase data and marker weights separately if rendering from these files. |
| [Coatings](fluid/wet_cache.blood) | `WET1`, `WET2` | Wall deposits and airborne droplets |
| [Checkpoints](fluid/checkpoint.blood) | `CKP1`, `CKP2`, `CKP3` | Clock, marker positions and velocities, APIC gradients and pressure. CKP2 adds phase and pigment data. CKP3 adds relative marker volumes. |

`FRAME_FORMAT`, `WET_FORMAT` and `CHECKPOINT_FORMAT` retain the 1.0 values `DLG2`, `WET2` and `CKP2`. `WEIGHTED_CHECKPOINT_FORMAT` is `CKP3`. Only a nonempty `particle_weights` array selects CKP3, which requires a 1.1 reader. Unweighted solver states still use CKP1 or CKP2. The [compatibility tests](fluid/legacy_tests.blood) use samples produced by the 1.0.1 writer.

Recreate the same grid, options, static geometry, boundaries and external body state before `sim.load_checkpoint(bytes)?`. The loader checks grid dimensions and spacing, validates the stored data and commits only on success. It cannot validate caller-owned scene state. Derived velocities and diagnostics rebuild at the next step.

## Installing in a Blood project

Install from the tagged Git repository with Blood 0.0.22. `optics` depends on `deluge`.

```sh
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.2.3 --name=deluge --path=fluid --caps=Scheduler
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.2.3 --name=optics --path=render --caps=Scheduler
blood pkg lock
```

You can also declare both in `package.blood` and run `blood pkg lock`.

```blood
Package {
    name: "my_app"
    entry: "my_app.main"
    caps: [.Scheduler]
    deps: [
        Dep {
            name: "deluge"
            source: .Git {
                url: "https://github.com/orderandchaos-mkII/deluge-blood.git"
                tag: "v1.2.3"
                path: "fluid"
            }
            caps: [.Scheduler]
        }
        Dep {
            name: "optics"
            source: .Git {
                url: "https://github.com/orderandchaos-mkII/deluge-blood.git"
                tag: "v1.2.3"
                path: "render"
            }
            caps: [.Scheduler]
        }
    ]
}
```

### Blood 0.0.26

The release and its numerical tables use 0.0.22. We also test the source on [0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) with matching dependencies. The repository lock pins packages from 0.0.22. For a compatibility run, use a separate checkout of the full repository with 0.0.26 selected. Update that copy’s lock before running the preview. Use the version you are upgrading from. For a 0.0.25 project, replace `--from 0.0.22` below with `--from 0.0.25`.

```sh
tools/blood --version
tools/blood pkg update
tools/blood rewrite --to 0.0.26 --from 0.0.22
tools/blood check
tools/blood --frozen lint
tools/blood --frozen test --engine native --guard --release
```

**Review field patterns by hand.** In a struct or enum variant pattern, `{ ACTIVE }` now binds a local value even if `ACTIVE` names a constant or unit variant. To compare against that name, write `{ ACTIVE: ACTIVE }`. This rule applies to patterns, including those inside `is` and `match`. Object construction keeps its original meaning. The [compiler comparison](research/balance/RECORD.md#compiler-comparison) shows a case where the preview proposes no edits and the program changes behaviour.

Keep a single compiler version for a reproducible shot. The standing-wave demo uses `std.f32.sin_cos` to launch the liquid. Its output changed between 0.0.22 and 0.0.26. The [same-state tests](research/balance/RECORD.md#same-starting-state) quantify the effect. The demo now reports malformed input positions itself because the 0.0.26 runtime prints only the error type in this case.

---

## Core `deluge` API

All distances are in metres and time is in seconds. Use checked constructors for external values. They return `deluge.Error` with `kind`, `field` and `detail`. Low-level functions such as `Grid.new` and `Solver.add` have preconditions and can assert.

| Task | Entry points | Contract |
| --- | --- | --- |
| Grid | `Grid.from_dimensions(width, depth, height, cell)`, `Grid.from_bounds(box, cell)`, `Grid.validate()`, `grid.capacity_checked(volume)` | Each extent must cover two cells. The domain centres x about zero. y and z start at zero. Extents are rounded up and x uses an even cell count. `from_bounds` uses the dimensions, ignoring the box centre. |
| Options | `Options.water()`, `honey()`, `oil()`, `gel_carreau()`, `paste_bingham()`, `with_viscosity`, `to_json`, `from_json`, `validate` | [Presets and checks](fluid/error.blood) include advection, transfer, `adaptive_apic`, `vorticity` and viscosity. See [defaults](README.md#configure-the-solver). |
| Solver | `Solver.from_options(grid, capacity, config)`, `sim.particles`, `sim.speed()` | Capacity reserves space. The checked APIs enforce representable cell volumes, valid strides and 32-bit marker indices. They cannot predict available RAM. `Particle.SoA` supports `at`, `put`, `view_of` and `max_speed`. Prefer `try_add` for externally supplied positions and velocities. |
| Markers | `add`, `add_checked`, `try_add`, `add_phased`, `add_phased_checked` | Checked insertion validates position, velocity, capacity and any phase ID before appending. `try_add` returns a Boolean. |
| Time | `advance(dt_frame, cfl)`, `advance_parallel`, `step_bound`, `step`, `step_checked`, `step_parallel`, `step_parallel_checked`, `step_observed` | `advance` returns the substep count. It accepts a positive CFL fraction capped at 0.93. For changing inflows and bodies, place them and update boundary conditions at each manual substep. Check `stats` and `viscous_stats`. |
| Pressure | `sim.pressure_cells()`, `sim.wet`, `sim.pressure` | Ordered cell indices from the most recent projection, their count and the full grid of scaled pressures. The index view is empty at construction, after loading a checkpoint and after a step with no markers. |
| Phases | `Phase.validate`, `add_phase`, `add_phase_checked`, `fill_phase`, `seed_phase`, `diffuse_color`, `particle_colors_rgb` | The first registered phase sets the reference density. Other phases share its velocity grid. A positive phase viscosity overrides the common value. Miscibility controls dye exchange. |
| Sampling | `reseed(ReseedOptions)`, `particle_weight(i)`, `volume()`, `trim_interior(band, keep)` | [Reseeding](fluid/reseed.blood) splits and merges within a phase. A weight of one is $h^3/8$. Zero `max_per_cell` disables merging. Interior pruning discards volume. |
| Obstacles | `grid.obstacle`, `voxelize`, `voxelize_mesh`, `voxelize_sdf`, `parse_obj` | Use simple planar polygon faces for OBJ input and closed geometry for solid occupancy. |
| Boundaries | `Inflow.new`, `emit`, `emit_checked`, `prescribe`, `prescribe_checked`, `clear_boundary`, `add_outflow`, `clear_outflows` | Inward normal speeds are positive. Keep each `Inflow` between calls. Emission accepts up to one cell of travel per substep. Failed checked calls preserve source and solver state. Open faces allow markers to leave. |
| Moving bodies | `Pivot.from_inertia`, `place_pivots`, `RigidBody.new`, `RigidBody.from_sdf`, `place_rigids` | Place before each step, then advance the body. `ShapeSdf` includes `sphere`, `cylinder`, `capsule`, `bowl`, `propeller` and `from_mesh`. Body-to-body contacts remain external. |
| Secondary effects | `Whitewater.new`, `Whitewater.step`, `Spray`, `Film` | Spray, foam, bubbles and deposits have no feedback into the bulk. |
| Surface | `plan_surface`, `reconstruct`, `reconstruct_weighted`, `SurfaceWorkspace.reconstruct_weighted_parallel_into`, `Field.mesh_volume()` | Pass one positive relative volume per marker or `[]` for unit weights. `SurfaceOptions.smoothing` accepts 0–32 passes. Reconstruction can fail with `SurfaceError`. |
| Geometry and storage | `extract_mesh`, `Mesh.to_obj`, `Mesh.to_ply`, `pack_frame_zstd`, `unpack_frame`, `Film.pack_zstd`, `unpack_wet`, `save_checkpoint`, `load_checkpoint` | Mesh export uses indexed marching tetrahedra. See [compatibility](#compatibility) for cache and restart contents. |

`step_checked`, `step_parallel_checked` and `step_observed` check the mutable options, layout, clock and time step before one manual update. The caller still chooses a stable `dt` and maintains the grid storage and marker arrays. With `surface_tension` enabled, `step_bound` also applies a capillary wave limit. The coefficient is surface tension divided by the first phase’s density, in m³/s². The [free-surface study](docs/FREE_SURFACE.md) quantifies residual motion and local pressure errors. `advance` and `advance_parallel` choose substeps using the maximum of current marker, prescribed face and moving boundary speeds. If a later substep fails, already completed substeps are retained.

Read `sim.pressure[i]` for `i` in `sim.pressure_cells()`, converting each index to `u64`. The cells describe the liquid **before** marker advection. The pressure unit is $\rho_{ref} h / \Delta t$ in pascals for that substep. A checkpoint can hold pressure for a warm start without a current list of pressure cells. With `ghost_surface`, a lightly filled cell at the exposed edge of a pool may have markers and no pressure unknown. It still contributes mass to the velocity grid. Pressure increments can extend to marker-supported faces outside that domain. Those faces do not acquire pressure unknowns.

With `ghost_surface` enabled, an interior cell without a marker centre can carry pressure if its deposited volume is at least 75% of a cell and each open face neighbour has at least 50%. A single well-supported crossing uses [neighbouring pressure heights](docs/ACCURACY.md#estimating-a-level-from-moving-markers). The [lower bound on the distance to air](docs/BALANCE.md#pressure-at-the-waterline) is normally 0.001 cell. Near a well-supported, level crossing it can fall to 0.000001 cell along the normal. Thin layers and ambiguous corners keep the local rule. If a shortened cut carries a capillary jump, the [projection](docs/BALANCE.md#surface-tension) retains the small pressure difference for air faces. `sim.pressure` still returns full scaled pressure.

On the measured arm64 build each liquid cell touching air takes 36 bytes for the surface row when the pressure boundary is active. A resolved height needs another 72 bytes for its column, links and work arrays. These counts exclude vector capacity, metadata and the separate curvature workspace. The solver reuses the pressure map for lookup.

Under a pressure gradient the solver also adjusts marker positions by at most 1/32 cell per axis before travel and contact limits. [Small volume residuals near air](docs/ACCURACY.md#volume-correction-near-air) receive a weaker correction. With surface tension, the local capillary speed further limits the response to weak gradients. The correction leaves the transfer velocity alone. `ghost_surface` defaults to `false` and is enabled in `Options.water()`. Even in a filled tank the pressure mask comes from samples and can develop gaps. The [rotating tank](docs/ACCURACY.md#rotating-tank) illustrates the sensitivity to placement.

With positive `surface_tension`, the solver [predicts a change in the pressure jump](docs/TRANSFER.md#predicting-short-ripples) from differences in surface velocity. This applies to all transfers, including when `ghost_surface` is off. The update is explicit. Continue to call `step_bound` before stepping.

After an external particle permutation, apply it to each populated `particle_phase`, `particle_color` and `particle_weights` array and call `reset_affine()`. Library insertion and compaction keep the arrays aligned. APIC splitting evaluates the parent velocity field at opposite offsets. Merging averages each gradient by volume and can dissipate kinetic energy.

### Filtered FLIP

`Options.flip_filter: f32` accepts a finite fraction from 0 to 1. A JSON configuration that omits `flip_filter` gets zero and keeps its previous transfer setting. `Options.validate` and checked steps reject invalid strengths with `.InvalidOptions` and field `"flip_filter"`. Set both fields when starting from `Options.water()`, which selects APIC.

```blood
let options = deluge.Options.water()
options.transfer = .Flip { fraction: 1.0 }
options.flip_filter = 1.0
```

The FLIP fraction controls how much particle velocity survives the PIC blend. The filter strength controls how much of that carried velocity comes from a [local affine fit](fluid/flip.blood). It uses marker volume and the same capped phase densities as momentum deposition. The grid is projected before filtering. `residual_advection` uses the filtered residual in both midpoint stages. PIC, APIC and zero FLIP fraction skip the fit. A nonzero strength can smooth thin sheets, reduce spray or change wave timing. Co-located phases share a fit.

With `ghost_surface` enabled, the [pressure reconstruction](docs/ACCURACY.md#pressure-and-the-flip-residual) also uses the fraction of incoming velocity carried without a fit, `fraction * (1 - flip_filter)`. The fitted particle velocities are still computed after projection. Changing the strength can therefore change the projected grid even on the first step. The pressure response is independent of this setting for PIC, APIC and zero FLIP fraction. With `ghost_surface` disabled the fit strength has no direct effect on the pressure solve.

For a blend of 98% FLIP and 2% PIC, keep `.Flip { fraction: 0.98 }` and set `flip_filter` to `1.0` to fit the carried velocity. The [measurements](docs/ACCURACY.md#fast-particles-with-flip) cover both this combination and the full FLIP fraction. Check local speeds as well as amplitude, especially with surface tension.

For $N$ markers, padded xy area $S$ in cells and $w$ active filter workers, allow about $16N+176wS$ bytes for the stable order, velocity corrections and one fit plane per worker. The [rolling schedule](docs/ACCURACY.md#cost-of-the-velocity-fit) adds two planes per worker when $352wS\le8N$. Also allow for plane offsets and vector overhead. Buffers retain capacity when workloads or worker counts change. Checkpoints need no additional fields. Restore the same options separately when continuing a shot.

In 1.2, midpoint advection and APIC gradient sampling distinguish missing air samples from valid zero velocities. Their shared mask costs one byte per padded grid cell. The solver interpolates over supported corners and retains the first-stage velocity if the midpoint has no support. This can change trajectories even at zero filter strength. See [measurements and limits](docs/TRANSFER.md).

### Viscosity and shear

[`Rheology.effective_nu(base_nu, gamma_dot)`](fluid/solver.blood) returns kinematic viscosity in m²/s for a nonnegative shear rate in s⁻¹. The Newtonian case returns `base_nu`. Each other law supplies its own viscosity and selects the [coupled strain solver](fluid/strain.blood) even if `viscosity_model` is `.Component`. The solver estimates the rate from the incoming velocity and holds the resulting viscosity fixed for that linear solve.

| Model | Parameter conventions |
| --- | --- |
| `.PowerLaw` | Set `consistency` to the uncapped kinematic viscosity at 1 s⁻¹. Rates below 0.0001 s⁻¹ use that floor. The result is clamped between `min_nu` and `max_nu`. |
| `.Carreau` | `lambda` is a time in seconds. With `index` below one, viscosity moves from `zero_nu` toward `inf_nu`. An index of one or a zero time scale gives constant `zero_nu`. For a positive time scale, `validate()` rejects an index above one with `zero_nu < inf_nu`, which would eventually give negative viscosity. |
| `.Bingham` | Divide physical yield stress in pascals by density in kg/m³ before setting `yield_stress` (m²/s²). The solver adds `yield_stress / (gamma_dot + 0.001)` to `plastic_nu` and caps the result at `max_nu`. Below yield, the material can still creep. |

For example, 10 Pa at 1,000 kg/m³ gives `yield_stress:0.01`. When several phases use the same Bingham model they share this density-normalized coefficient. See the [constitutive checks](docs/AUDIT.md#viscous-decay) and [strain tests](fluid/strain_tests.blood).

## Core `optics` API

Use `RenderSettings.new(quality, width, height)` with `.Preview`, `.Standard` or `.Final`. Presets are editable. `Exposure.validate()` checks the pixel count and sampling parameters. `View.validate()` checks projection, liquid and transport parameters. Checked exposure methods propagate `optics.Error`.

| Task | Entry points | Contract |
| --- | --- | --- |
| Camera | `Lens.from_look_at(eye, target, up, focal, cx, cy)`, `Projection` | Focal length and principal point use projection pixels. Lenses control depth of field and the projection maps output pixels into that frame. |
| Material | `Liquid.water()`, `wine()`, `honey()`, `oil()`, `milk()`, `emerald()`, `from_linear_transmission(rgb, depth)` | Supply linear transmission at positive depth in metres. Material parameters are independent of rheology. |
| Scene | `Environment`, `block`, `TriMesh.from_mesh`, `TriMesh.from_mesh_checked`, `Instance.from_quat`, `env.build_bvh()` | Build the object index after editing boxes. Each triangle mesh maintains its own index. Dielectric solids need both entrance and exit surfaces. |
| Sky | `SkyMap.sunset()`, `studio()`, `overcast()`, `from_pfm(bytes)`, `from_hdr(bytes)` | Linear equirectangular environment maps |
| Preparation | `prepare_serial`, `prepare`, `prepare_into`, `prepare_weighted_serial`, `prepare_weighted`, `prepare_weighted_into` | Return a `View`. Supply `xyz, weights, spacing, liquid, scene, drops` in the weighted variants. The `_into` forms take a mutable `SurfaceWorkspace` first. |
| Optical variation | `Pigment.from_particles(xyz, rgb, weights, spacing, depth)`, `view.pigment` | Use linear transmission triples at the stated depth. The [pigment grid](render/pigment.blood) integrates optical depth through the bulk and uses one index of refraction. |
| Lighting and foam | `view.build_floor_lighting`, `build_floor_lighting_parallel`, `build_caustics`, `build_caustics_parallel`, `view.foam` | Set pigment and geometry before building receiver maps. The standalone `CausticMap.trace` and `trace_parallel` take only a volume and material, so use the `View` methods for scene occlusion. |
| Raw exposure | `expose_checked`, `expose_serial_checked`, `expose_aov_checked`, `expose_aov_serial_checked`, `expose_with`, `expose_aov_with` | Linear RGB, optionally with guide buffers. Parallel textures must implement `std.Shareable`. |
| External scalar fields | `Volume.from_field`, `Volume.from_field_parallel`, `volume.rebuild()`, `volume.rebuild_parallel()` | Validate the lattice and all density values before indexing. Rebuild after every manual edit. `View.validate` detects changed shape, origin, spacing or threshold. It does not scan values for in-place edits. Rebuild dependent lighting maps separately. |
| Surface queries | `Volume.intersect(ray, near, far)`, `Crossing` | A hit has distance `t`, `entering`, a smooth outward `normal` and the root cell’s outward `geometric` normal. The latter defaults to `ZERO` in hand-built crossings. Interface transport checks the outgoing sides against the geometric normal. |
| Packet queries | `Ray4`, `Bvh.intersect4`, `Volume.intersect4`, `View.expose_packet_serial` | The camera uses coherent packets for supported one-sample previews and falls back to scalar exposure for other inputs. |
| Filtered exposure | `render_serial`, `render_parallel`, `render_serial_with`, `render_parallel_with`, `denoise_atrous`, `denoise_atrous_aov`, `denoise_atrous_svgf` | Spatial filtering is part of the Standard and Final render paths. `AovBuffers` records the actual sample counts and variance. |
| Development | `develop_with`, `develop_with_parallel`, `develop_16`, `encode_pfm` | Choose `.Clamp`, `.Reinhard`, `.Aces` or `.AgX` for PNG. Use PFM for linear HDR samples. |

### Reusable animation buffers

1. Make `rws = optics.RenderWorkspace.new()` and keep a prepared view. `prepare_with_workspace` and `prepare_weighted_with_workspace` accept a task provider. For serial setup, `prepare_weighted_serial` also works.
2. For each later frame, call `settings.refresh_serial(mut rws, mut view, xyz, weights, spacing)?` or `refresh_parallel`. This replaces the field, traversal index, transport settings and incident-light grid. The camera, material and scene objects persist.
3. Restore any pigment, drops, foam, sampled floor lighting and caustics. Refresh discards the previous frame’s values.
4. Call `settings.render_png_serial(mut rws, view, .AgX)?` or `render_png_serial_with` with an additional texture. Consume `rws.png_bytes` before the next encode. To encode an already developed image, call `rws.encode_png(image)`.

The [workspace tests](render/workspace_tests.blood) check the warmed serial sequence against the regular renderer. A zero-allocation budget covers the tested operations when all buffers have sufficient capacity. New geometry, more particle bins, larger compressed images, a custom shader, scheduling and optional map construction may require allocations.

### Temporal filtering

Create one `history = optics.SvgfHistory.new()` per camera. The call `history.resolve(move frame, motion, options)` takes current `AovBuffers`, a [motion vector](render/temporal.blood) per pixel and `SvgfOptions`. Offsets go from each current pixel centre to its previous location, with positive y down. Set `previous_depth` to the predicted old distance, zero to use the current distance, or a negative value to reject history. Use `[]` only for a static view. Depth guides use finite, nonnegative hit distances. Invalid current and previous distances reject history. Resizing clears history automatically. Call `history.reset()` on a cut or an exposure change. The [moving-image check](demos/showcase/quality.blood) shows a complete example.

## Optional packages

[`deluge.cabi`](extras/cabi/) implements the fixed 1.x host ABI in Blood. `deluge_abi_version()` returns `0x0100_0000`. The generated header preserves `SimConfigC`, `BoxC`, `RenderConfigC`, `LiquidC` and six exports. State is passed as checkpoint bytes owned by the caller. On `deluge_checkpoint_step` success the return value is the marker count and `out_ckp_len[0]` is the checkpoint byte count. On `-6` that slot reports the required **number of markers**, so allocate three floats per marker. On `-4` it reports the required **checkpoint bytes**. Retry with the original checkpoint. Each of those failures leaves both output buffers intact.

The release includes the [generated host header](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.3/deluge.h) and a [WebAssembly module](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.3/deluge.wasm) for runtimes with SIMD128. The module needs no imports. A WebAssembly host should allocate in linear memory and refresh typed array views after any call that can grow it. See the [executable host example](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.2.3/.github/workflows/ci.yml) for buffer lengths, checkpoint retry and rendering.

[`deluge.gpu`](extras/gpu/) provides shared buffer layouts, Metal and WGSL preview kernels, active-block classification and a fixed-point WGSL transfer example. [The demo](demos/README.md#interactive-webgpu-preview) captures a field in Blood and renders it in a browser. The full solver and reference renderer run on the CPU.

## Verification

[Serial and pooled tests](fluid/concurrency_tests.blood) compare matching inputs and sample sequences within one build. The [release checks](tools/verify-release.sh) exercise the native workspace, standalone archive, numerical benchmarks and bindings. Platform coverage and limitations are recorded in the [audit](docs/AUDIT.md#software-and-hardware-checks).
