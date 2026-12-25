# Deluge

## Free-surface fluid simulation in Blood

Deluge is a reusable three-dimensional particle and grid solver written in [Blood](https://blood-lang.org/). The solver has no foreign function interface, renderer dependency, or host-language driver. Two experiments use the same library. A collapsing water column exposes numerical error. A lift lobby tests sheet breakup, solid collisions and wall deposition.

| Package | Role |
| --- | --- |
| [deluge](fluid/) | Staggered-grid projection, marker transfer, diffusion, surface and wall kernels |
| [optics](render/) | Optical rendering |
| [dam](demos/dam_break/) | Dry-bed dam break with per-frame measurements |
| [elevator](demos/elevator/) | Inlet model, set geometry and sixfold slow motion |

## Reproduction

Use Blood 0.0.22 and Clang. The launcher selects the installed compiler. On arm64 macOS with Apple Clang 16 it corrects the stack probe in a temporary copy of the emitted LLVM IR. The installed toolchain is unchanged.

```sh
tools/blood check
tools/blood test --engine native
tools/blood run dam.main --release -- 24 120
tools/blood run elevator.main --release -- simulate .work/shot 48 157
```

The dam case uses a 57.15 mm column base and twice that height. Time is reported as both seconds and dimensionless time. Marker volume is carried explicitly. Its conservation alone does not establish local incompressibility. The solver reports the pressure residual separately.

The projection uses a warm-started conjugate gradient solve preconditioned by modified incomplete Cholesky on the active six-point stencil. The optional kinematic viscosity is in square metres per second. The particle surface uses regularized, anisotropic covariance kernels. Wall droplets are traced to the first intersection of a finite wall segment. Mobile film and retained pigment are integrated separately.

The shot runs at 144 simulated frames per second for playback at 24 fps. Geometry, gate velocities and timing are fitted to a set of supplied reference images. Source photographs, audio and binary caches stay local.

## References

The validation case follows [Martin and Moyce, 1952](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf), Tables 2 and 6, with station intervals following [FieldCraft](https://github.com/tangency-labs/fieldcraft/tree/develop/tests/oracle/dam-break-martin-moyce). The solver draws on [Bridson and Müller-Fischer](https://www.cs.ubc.ca/~rbridson/fluidsimulation/) and the anisotropic kernels of [Yu and Turk](https://faculty.cc.gatech.edu/~turk/my_papers/particle_surfaces_tog.pdf).
