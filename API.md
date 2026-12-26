# Deluge & Optics v1.0.0 — Stable API & SemVer Contract

This document defines the **frozen `v1.0.0` public API, wire formats, and C11 ABI** for `deluge` (`fluid/`), `optics` (`render/`), `deluge.cabi` (`extras/cabi/`), and `deluge.gpu` (`extras/gpu/`).

## SemVer & Stability Guarantees

Starting at **`v1.0.0`** (`deluge.VERSION == "1.0.0"`, `optics.VERSION == "1.0.0"`):

1. **Public Blood API**: All validated constructors, presets, solver/renderer entry points, and `Particle.SoA` accessors listed below follow Semantic Versioning (no breaking changes within `1.x`).
2. **Binary wire formats**:
   - Particle frames: `DLG1` (uncompressed) and `DLG2` (zstd + CRC32) — `unpack_frame` decodes both losslessly across all `1.x`.
   - Wall coatings & spray: `WET1` and `WET2` (zstd + CRC32) — `unpack_wet` decodes both across all `1.x`.
   - Full solver checkpoints: `CKP1` (single-phase) and `CKP2` (multi-phase + pigment, zstd + CRC32) — `load_checkpoint` decodes both across all `1.x`.
3. **C11 ABI (`deluge.cabi`)**: Frozen at `deluge_abi_version() == 0x0100_0000` (`SimConfigC`, `BoxC`, `RenderConfigC`, `LiquidC`, and all 6 `@export` functions).

---

## Installing in a Blood project

Blood installs tagged Git repositories directly (no central registry):

```sh
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.0.1 --name deluge --path=fluid --caps=Scheduler
blood pkg add github:orderandchaos-mkII/deluge-blood@v1.0.1 --name optics --path=render --caps=Scheduler
blood pkg lock
```

Or declare both in `package.blood`:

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
                tag: "v1.0.1"
                path: "fluid"
            }
            caps: [.Scheduler]
        }
        Dep {
            name: "optics"
            source: .Git {
                url: "https://github.com/orderandchaos-mkII/deluge-blood.git"
                tag: "v1.0.1"
                path: "render"
            }
            caps: [.Scheduler]
        }
    ]
}
```

---

## Core `deluge` API (`fluid/`)

| Task | Stable v1.0 API | Notes |
|---|---|---|
| Domain | `Grid.from_dimensions(w, d, h, cell)` / `Grid.from_bounds(box, cell)` | Validated (`fails { deluge.Error }`); `x ∈ [-W/2, W/2], y ∈ [0, D], z ∈ [0, H]` |
| Solver options | `Options.{water, honey, oil, gel_carreau, paste_bingham}()`, `.with_viscosity(Viscosity)`, `adaptive_apic`, `vorticity` | JSON-serializable (`Options.to_json` / `from_json`); Yao & Zhao (2026) adaptive APIC soft-switch |
| Solver & particles | `Solver.from_options(grid, cap, opt)`, `Solver.particles: Particle.SoA` (`at`, `put`, `view_of`, `max_speed`) | Native `@derive(std.SoA)` columns; `f32x4` SIMD `max_speed()`; field-level `Error` |
| Advancing time | `sim.advance(dt_frame, cfl)` / `sim.advance_parallel(dt_frame, cfl)` / `step_observed` | Automatic CFL substepping, parallel Z-slab deposit, parallel Red-Black Multigrid, `Observer` effect |
| Multi-phase | `Solver.add_phase(Phase)`, `add_phased`, `fill_phase`, `seed_phase`, `diffuse_color`, `particle_colors_rgb` | Variable-density symmetric buoyancy projection, per-cell phase viscosity, miscible/immiscible pigment |
| Reseeding & narrow band | `Solver.reseed(ReseedOptions)`, `Solver.trim_interior(band, keep)` | Conservative sheet splitting & dense-pocket merging; narrow-band pruning |
| Static geometry | `grid.obstacle`, `grid.voxelize`, `grid.voxelize_mesh`, `grid.voxelize_sdf` | AABBs, predicates, `.obj` meshes (`parse_obj`), and analytic/CSG/mesh `ShapeSdf` |
| Boundaries | `Inflow.emit(...)`, `sim.prescribe(...)`, `sim.add_outflow(face)` | 6-face inflows + open drain outflow faces |
| Moving bodies | `Pivot` + `place_pivots`; `RigidBody.new` / `RigidBody.from_sdf` + `place_rigids` | 6-DOF quaternion coupling, `ShapeSdf.{sphere, cylinder, capsule, bowl, propeller, from_mesh}`, containment |
| Whitewater & spray | `Whitewater.new` / `step` (`Spray`, `Foam`, `Bubble`), `Spray`, `Film` | Unified crest/shear whitewater + wall coatings |
| Surface & mesh | `SurfaceWorkspace.reconstruct_parallel_into(...)`, `extract_mesh(field)` | Zero-alloc warmed reconstruction; `.to_obj()` & binary `.to_ply()` export |
| Persistence | `pack_frame_zstd` / `unpack_frame`, `Film.pack_zstd` / `unpack_wet`, `save_checkpoint` / `load_checkpoint` | Zstd + CRC32 (`DLG1`/`DLG2`, `WET1`/`WET2`, `CKP1`/`CKP2`) |

## Core `optics` API (`render/`)

| Task | Stable v1.0 API | Notes |
|---|---|---|
| Camera | `Lens.from_look_at(eye, target, up, focal, cx, cy)` | Validated (`fails { optics.Error }`) |
| Materials | `Liquid.{water, wine, honey, oil, milk, emerald}()`, `Liquid.from_linear_transmission(rgb, depth)` | Independent of solver rheology |
| Scene & geometry | `Environment`, `block(...)` (matte/mirror/glass via `reflection`, `transmission`, `ior`), `TriMesh.from_mesh(...)`, `env.build_bvh()` | Flat-array BVH over boxes & triangles |
| Sky / IBL | `SkyMap.{sunset, studio, overcast}()`, `SkyMap.from_pfm(bytes)`, `SkyMap.from_hdr(bytes)` | Equirectangular linear HDR environment maps |
| Zero-alloc loop | `RenderWorkspace.new()` + `settings.prepare_with_workspace(mut rws, ...)` + `rws.encode_png(...)` | Reuses surface field & zlib scratch across frames |
| Exposure & SIMD packets | `view.expose_checked(ex)`, `view.expose_aov_checked(ex)`, `view.expose_packet_serial(ex)`, `Ray4` (`Bvh.intersect4`, `Volume.intersect4`) | Work-stealing 16×16 tiles, 4-ray `simd<f32, 4>` packet traversal, cooperative cancellation |
| Caustics & foam | `view.build_caustics_parallel(CausticSettings)`, `view.foam` | Directional photon-traced refractive caustics + native 3D DDA volumetric whitewater shading |
| Adaptive presets & SVGF | `RenderSettings.new(.Preview \| .Standard \| .Final, w, h)`, `settings.render_parallel(view)`, `denoise_atrous` / `denoise_atrous_aov` / `denoise_atrous_svgf` | Variance-adaptive presets coupled with SVGF variance-guided A-Trous denoising |
| Post & output | `develop_with_parallel(..., .Clamp \| .Reinhard \| .Aces \| .AgX)`, `develop_16(...).png()`, `encode_pfm(...)` | Filmic tonemapping, 8/16-bit PNG, lossless HDR PFM |

## Companion Packages (`extras/`)

- **`deluge.cabi` (`extras/cabi/`)**: Frozen C11 ABI (`deluge_abi_version() == 0x0100_0000`) + generated `deluge.h` + zero-dependency Python `ctypes` wrapper (`extras/cabi/deluge.py`).
- **`deluge.gpu` (`extras/gpu/`)**: Shared `@derive(abi.C, abi.Metal, abi.Wgsl, abi.Hlsl)` GPU structs, fixed-point `atomic<i32>` WebGPU P2G shader, MSL & WGSL real-time dielectric raymarcher, `gpu.Gpu` compute dispatch host, WebGPU HTML5 exporter, and native Apple Silicon Metal harness (`extras/gpu/metal_host.m`).

## Verified Guarantees

- **Bit-identical serial vs. parallel**: `Solver.step` == `Solver.step_parallel`, `reconstruct` == `reconstruct_parallel`, `Irradiance.new` == `Irradiance.new_parallel`, `expose_serial` == `expose`, `expose_aov_serial` == `expose_aov`, `render_serial` == `render_parallel`, `develop_with` == `develop_with_parallel`, and `Ray4` packet BVH/Volume == scalar rays.
- **Zero-alloc `@budget` verified**: warmed `Solver.step`, `SurfaceWorkspace.reconstruct_into`, `RenderWorkspace.encode_png`, and `png_encode_into`.
- **Zero external runtime dependencies**: `deluge` and `optics` depend only on the Blood standard library (`verify` is `test_deps` only).
