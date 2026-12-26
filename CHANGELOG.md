# Changelog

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
