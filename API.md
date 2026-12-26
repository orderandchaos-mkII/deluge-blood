# Deluge & Optics API Guide

This guide highlights the **recommended v1-track API** for third-party Blood projects. Older assert-based constructors (`Grid.new`, `Solver.new`, `Lens.look_at`, `develop`) remain supported for backwards compatibility, but new code should prefer the validated constructors and presets below.

## Installing in a Blood project

Blood has no central package registry — `blood pkg add` installs tagged Git repositories directly:

```sh
blood pkg add github:orderandchaos-mkII/deluge-blood@v0.4.0 --name deluge --path=fluid --caps=Scheduler
blood pkg add github:orderandchaos-mkII/deluge-blood@v0.4.0 --name optics --path=render --caps=Scheduler
blood pkg lock
```

Or declare `deluge` (and optionally `optics`) directly in your `package.blood`:

```blood
Package {
    name: "my_app"
    entry: "my_app.main"
    deps: [
        Dep {
            name: "deluge"
            source: .Git {
                url: "https://github.com/orderandchaos-mkII/deluge-blood.git"
                tag: "v0.4.0"
                path: "fluid"
            }
            caps: [.Scheduler]
        }
        Dep {
            name: "optics"
            source: .Git {
                url: "https://github.com/orderandchaos-mkII/deluge-blood.git"
                tag: "v0.4.0"
                path: "render"
            }
            caps: [.Scheduler]
        }
    ]
}
```

Then lock and run:

```sh
blood pkg lock
blood check
blood run --release my_app.main
```

*(On Apple Silicon with Apple Clang 16, invoke via `tools/blood` from this repository.)*

---

## Core `deluge` API (`fluid/`)

| Task | Recommended API | Notes |
|---|---|---|
| Domain creation | `Grid.from_dimensions(w, d, h, cell)` / `Grid.from_bounds(box, cell)` | Validated (`fails { deluge.Error }`); `x ∈ [-W/2, W/2], y ∈ [0, D], z ∈ [0, H]` |
| Solver options | `Options.water()`, `.honey()`, `.oil()`, `.gel_carreau()`, `.paste_bingham()`, `.with_viscosity(Viscosity)` | JSON-serializable via `Options.to_json` / `from_json` |
| Solver creation | `Solver.from_options(grid, cap, opt)` | Validates all 19 option fields with `Error { kind, field, detail }` |
| Advancing time | `sim.advance(dt_frame, cfl)` / `sim.advance_parallel(dt_frame, cfl)` | Automatically substeps with CFL bound; `step_observed` emits `Observer` telemetry |
| Static geometry | `grid.obstacle(mut sim.solid, box)`, `grid.voxelize(...)`, `grid.voxelize_mesh(mut sim.solid, mesh)` | Supports AABBs, predicates, and `.obj` triangle meshes (`parse_obj`) |
| Boundaries | `Inflow.emit(...)`, `sim.prescribe(...)`, `sim.add_outflow(face)` | 6-face inflows + open drain outflow faces |
| Moving bodies | `Pivot` + `place_pivots` (1-DOF); `RigidBody` + `place_rigids` (6-DOF) | Full quaternion rotation, buoyancy, particle evacuation, optional tank containment |
| Surface & mesh | `SurfaceWorkspace.reconstruct_parallel_into(...)`, `extract_mesh(field)` | Zero-alloc warmed reconstruction; `.to_obj()` and binary `.to_ply()` export |
| Multi-phase & reseeding | `Solver.add_phase`, `fill_phase`, `diffuse_color`, `reseed(ReseedOptions)` | Variable-density buoyancy, per-cell viscosity, miscible/immiscible pigment, narrow-band split/merge |
| Whitewater & SDFs | `Whitewater.new` / `step`, `ShapeSdf.{sphere,bowl,propeller,from_mesh}`, `RigidBody.from_sdf` | Unified spray/foam/bubbles; analytic, CSG, and closed-mesh 6-DOF rigid bodies |
| Persistence | `pack_frame_zstd` / `unpack_frame` (`DLG2`), `Film.pack_zstd` (`WET2`), `save_checkpoint` / `load_checkpoint` | Zstd + CRC32 (`CKP1` single-phase, `CKP2` multi-phase); `unpack_frame` reads `DLG1` & `DLG2` |

## Core `optics` API (`render/`)

| Task | Recommended API | Notes |
|---|---|---|
| Camera | `Lens.from_look_at(eye, target, up, focal, cx, cy)` | Validated (`fails { optics.Error }`) |
| Materials | `Liquid.{water, wine, honey, oil, milk, emerald}()`, `Liquid.from_linear_transmission(rgb, depth)` | Independent of solver viscosity/rheology |
| Scene & lighting | `Environment`, `block(...)` (matte/mirror/glass via `reflection`, `transmission`, `ior`), `TriMesh.from_mesh(...)`, `env.build_bvh()` | Flat-array BVH over AABBs & triangles |
| Sky / IBL | `SkyMap.{sunset, studio, overcast}()`, `SkyMap.from_pfm(bytes)`, `SkyMap.from_hdr(bytes)` | Equirectangular linear HDR environment maps |
| Zero-alloc loop | `RenderWorkspace.new()` + `settings.prepare_with_workspace(mut rws, ...)` + `PngScratch` | Reuses field, volume masks, irradiance, and zlib scratch across frames |
| Exposure | `view.expose_checked(ex)` / `view.expose_with(ex, shader)` | Work-stealing 16×16 tiles, cooperative cancellation, bit-identical to serial |
| Caustics, foam & AOVs | `View.build_caustics_parallel`, `View.foam`, `View.expose_aov`, `denoise_atrous_aov` | Light-traced refractive caustics, volumetric whitewater shading, beauty/albedo/normal/depth AOVs |
| Post & output | `denoise_atrous(linear, w, h, passes, sigma_color)`, `develop_with_parallel(..., .AgX \| .Aces)`, `develop_16(...).png()`, `encode_pfm(...)` | Filmic tonemapping, edge-stopping denoiser, 8/16-bit PNG & HDR PFM |

## Guarantee Matrix

- **Bit-identical serial vs. parallel**: `Solver.step` == `Solver.step_parallel`, `reconstruct` == `reconstruct_parallel`, `Irradiance.new` == `Irradiance.new_parallel`, `expose_serial` == `expose`, `develop_with` == `develop_with_parallel`.
- **Zero-alloc `@budget` verified**: warmed `Solver.step`, `SurfaceWorkspace.reconstruct_into`, `RenderWorkspace`, and `png_encode_into`.
- **Zero runtime external dependencies**: `deluge` and `optics` depend only on the Blood standard library (`verify` is `test_deps` only).
