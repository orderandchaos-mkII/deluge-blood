# Deluge & Optics — Path to v1.0

This roadmap defines what **v1.0.0** means for `deluge` (fluid simulation) and `optics` (fluid renderer), and tracks the milestones from `v0.3.0` to a stable, production-ready `v1.0.0`.

## What v1.0 Means

A `v1.0.0` release commits to six hard bars:

1. **Frozen, cohesive public API**: No duplicate/conflicting configuration surfaces; every fallible entry point returns structured, field-specific `Error` values; clear separation between core zero-dep libraries (`deluge`, `optics`) and optional companions (`deluge.cabi`, `deluge.gpu`).
2. **Arbitrary geometry & I/O**: Third parties can collide fluid with and render arbitrary triangle meshes (`.obj`), import real HDR environment maps (`.hdr`/`.pfm`), export binary `.ply`/`.obj` meshes & `DLG2`/`WET2` caches, and save/resume full solver checkpoints.
3. **Production visual quality**: Exact hierarchical DDA, BVH over boxes + triangle meshes, dielectric glass/mirror containers, refractive caustics, filmic `AgX`/`ACES` tonemapping, edge-stopping denoising, and 8/16-bit PNG + HDR `.pfm` output.
4. **Verified numerical & memory guarantees**: Martin & Moyce dam-break validation, `@budget(max_heap_allocs: 0, max_buffer_copies: 0)` on warmed solver and render-workspace loops, serial-vs-parallel bit-identity, and `pkg/verify` property + state-space model coverage.
5. **Embeddable outside Blood**: Stateful opaque-handle C11 SDK (`libdeluge.dylib`/`.so`/`.a` + generated `deluge.h`), Wasm32 SIMD128 build, and ready-to-run Python wrapper.
6. **Clean licensing & release discipline**: Canonical `MITNC-1.1` `LICENSE`, reproducible `tools/verify-release.sh` gate, and standalone verified library archives on every tag.

---

## Milestones

### v0.4.0 — Third-Party Ergonomics, Mesh/HDR I/O, Denoising & Stateful C SDK *(released 2026-12-26)*
- [x] `MITNC-1.1` (`LicenseRef-MITNC-1.1`) `LICENSE`, `ROADMAP.md`, `API.md`, `CHANGELOG.md`
- [x] Field-level error diagnostics (`field`, `detail`) on `deluge.Error` and `optics.Error`
- [x] Presets & boilerplate elimination: `Solver.advance` / `advance_parallel`, `Grid.from_bounds`, `Options.{water,honey,oil,gel_carreau,paste_bingham}`, `Liquid.{water,wine,honey,oil,milk,emerald}`, `SkyMap.{sunset,studio,overcast}`
- [x] Multi-body 6-DOF (`place_rigids`) + built-in tank wall/floor containment & restitution
- [x] Open outflow drain faces (`add_outflow` / `clear_outflows`) + vorticity confinement (`Options.vorticity`)
- [x] OBJ triangle mesh import (`parse_obj`), mesh-to-solid voxelization (`Grid.voxelize_mesh`), binary PLY mesh export (`Mesh.to_ply`), and `optics.TriMesh` + BVH triangle rendering
- [x] Dielectric glass & mirror materials on `optics.Object`, `.pfm` & Radiance `.hdr` (RGBE) `SkyMap` loaders, edge-stopping A-Trous denoiser (`denoise_atrous`), and reusable `RenderWorkspace`
- [x] Full zstd solver checkpoint save/restore (`save_checkpoint` / `load_checkpoint`)
- [x] Performance pass: parallel Z-slab `deposit_parallel`, parallel Red-Black Multigrid smoothing, register-spill reductions in `reconstruct_parallel` & `Irradiance.new_parallel`
- [x] Stateful checkpoint-backed C11 SDK (`deluge_checkpoint_create` / `deluge_checkpoint_step` / `deluge_extract_ply`) + zero-dep Python `ctypes` wrapper (`extras/cabi/deluge.py`)
- [x] Interactive `demos/viewer` upgrades (Play/Pause `p`, one-key PNG/PFM/OBJ export `e`) + `tools/verify-release.sh`
- [x] External `blood pkg add` packaging fixes (`caps: [.Scheduler]`, `*_tests.blood` benchmark separation)

### v0.5.0 — Multi-Phase Physics, Reseeding & Refractive Caustics *(released 2026-12-26)*
- [x] Per-particle phase tags (density/viscosity ratios & immiscible/miscible color transport)
- [x] Narrow-band adaptive particle reseeding (split stretched sheets, merge over-dense pockets)
- [x] Whitewater foam / bubble / spray generation with native `optics` foam shading
- [x] Arbitrary SDF rigid bodies (beyond box unions: spheres, cylinders, bowls, propellers, CSG, mesh SDFs)
- [x] Light-traced refractive floor caustics in `optics` + AOV outputs (albedo, normal, depth) + joint AOV-guided denoising

### v0.6.0 — Packet SIMD, Native `Particle.SoA` Storage & Live GPU Backend *(released 2026-12-26)*
- [x] Migrate `Solver.particles` storage natively to `Particle.SoA` (zero AoS scatter/gather) + Yao & Zhao (2026) support-adaptive APIC/PIC soft-switch
- [x] 4-ray coherent SIMD packet tracing (`Ray4` via `f32x4`) in `Volume.intersect4` & `Bvh.intersect4` + `View.expose_packet_serial`
- [x] Variance-adaptive default presets coupled with SVGF variance-guided A-Trous denoising (`AovBuffers.variance`, `denoise_atrous_svgf`, `RenderSettings.render_parallel`)
- [x] Live Metal / WebGPU backend for `extras/gpu` (fixed-point atomic WGSL P2G, MSL & WGSL real-time dielectric raymarcher, WebGPU HTML5 preview exporter, and native Apple Silicon Metal harness)

### v1.0.0 — API Freeze & Long-Term Stability *(released 2026-12-26)*
- [x] Audit & consolidate overlapping legacy vs. v0.3+ APIs (`deluge.VERSION`, `optics.VERSION`, checked `expose_aov_checked`, unified `API.md` stability contract)
- [x] Full cross-platform verification matrix (macOS arm64 local, Linux x86_64 & Linux arm64 CI, Wasm32 SIMD128 build verification)
- [x] SemVer guarantee for `deluge`, `optics`, `DLG2`/`WET2`/`CKP2` wire formats, and C11 ABI (`deluge_abi_version() == 0x0100_0000`)
