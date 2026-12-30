# Replaying the full-tank experiment through the library

[Offline guide](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Vortex-Accuracy.html) · [Run the API example](../../API.md#fully-filled-tanks) · [Time integration](../../fluid/enclosed.blood) · [Restart](../../fluid/enclosed_checkpoint.blood) · [Original experiment](../vortex/README.md)

Use `EnclosedFlow` when the entire rectangular box contains a single liquid, the walls are stationary and free slip, and each marker keeps its identity. In that setting, gaps between markers do not represent air. The solver can keep pressure active throughout the box. For a surface, an inlet, a moving object, a bubble or a splash, use `Solver`. The [wave results](../wave-components/README.md) explain why we kept the ordinary water preset.

## Did the library reproduce the experiment?

Yes for the measured cases. We rebuilt the rotating-tank and cube clients against the library implementation of `EnclosedFlow`, replacing the research hooks with public calls. All **264 observations** and eight numerical reference rows matched the stored tables byte for byte on this arm64 Blood 0.0.22 build. This tests the implementation against an existing experiment. Both use the same inputs and reference calculations.

| Layout | Runs | v1.2.3 marker error | Enclosed marker error | v1.2.3 face error | Enclosed face error |
| --- | ---: | ---: | ---: | ---: | ---: |
| Regular | 12 | 7.79% | 1.24% | 8.00% | 1.15% |
| Stratified | 48 | 3.75% | 1.04% | 3.32% | 0.82% |

These are [median relative velocity errors](../vortex/results/summary.tsv) at time 2. For markers, take the square root of the sum of squared velocity differences divided by the sum of squared reference speeds at the measured positions. Faces sample the flow on a fixed grid. We compare the fields with the analytic solution for a roll, its reversal, two stretched rolls and a viscously decaying roll. [Four times per case](results/reserved.tsv) cover 24 and 40 cells across the tank and include step refinements at 24. Both final measures improved in all 60 pairs. The cases share flow families, seeds and resolutions.

For [3D Taylor–Green flow](../vortex/cube/PLAN.md) in a cube, the reference is a [numerical Fourier solution](results/reference.tsv) of the smooth incompressible Euler problem. We measured at 0.125 and 0.25, on four grids from 16 to 48 cells across and three layouts. All [24 observations](results/cube.tsv) improved in total and vertical face velocity. Median [within-pair reductions](../vortex/results/cube-summary.tsv) were 28.3% and 8.4% respectively. The trial ends early, before vortex breakdown. These data cannot establish turbulent accuracy.

A small velocity error can coexist with a large position error. In the [original longer experiment](../vortex/README.md#where-do-particles-end-up), median marker velocity error was 0.73% at time 8, while median RMS position error reached 13.28% of tank width. Those longer paths are outside this replay. Check particle paths separately when attaching a visible pattern to the liquid.

## How the step works

1. Start from eight samples per cell, with fixed marker order. On startup, drift with the current velocity and project over one physical interval. The same startup applies when the supplied `f32` time step changes. Discard the previous position correction on that step. Changing the interval every time removes the history benefit.
2. With a fixed step, drift with `(3 v[n] − v[n−1]) / 2` plus the bounded displacement computed at the last projection. Deposit `(4 v[n] − v[n−1]) / 3` and the same combination of all nine APIC slopes at the new positions. Use two thirds of the physical interval for the grid update. Gather the projected field and its gradients there. Advance the clock by the full interval. Use `projection_step()` to convert pressure differences to physical units.
3. The [grid stage](../../fluid/solver.blood) retains the ordinary transfer and viscosity steps. Before pressure assembly it marks every interior cell liquid. On an interior face without enough deposited mass, extend the velocity from its neighbours by Jacobi iteration. A wall contributes zero for its normal velocity and a reflected value for tangential velocity. Stop at a maximum change of 10⁻⁷ m/s or 96 sweeps. Large holes can reach the cap without converging. This explicit full-box condition replaces the original trial's test for a previously wet neighbourhood.
4. The step checks current and predicted velocity components before moving. Keep advective travel below 0.93 cell per axis. Position correction can add up to 1/32 cell per axis. A smaller step can still be necessary. Inspect pressure residuals, repeat at smaller steps and refine the grid.

[Ding, Shinar and Schroeder §2.4.1](https://www.cs.ucr.edu/~craigs/papers/2019-mac-apic/paper.pdf#page=7) discuss the order of marker motion and projection. [Jiang and Schroeder, equations 1–8](https://www.cs.ucr.edu/~craigs/papers/2023-second-order-c/paper.pdf#page=4) motivate the Adams–Bashforth and BDF2 time update. Deluge retains its APIC transfer, pressure and viscosity implementation, wall handling and marker displacement. We have no evidence of general second-order convergence for this combination. The [methods and controls](../vortex/METHODS.md) distinguish the paper's method from this adaptation.

## Does retained energy measure velocity accuracy?

A marker can travel backwards at the right speed. The [energy comparison](../vortex/README.md#how-does-kinetic-energy-relate-to-navierstokes) therefore reports both kinetic energy and velocity error. The earlier [84.57% figure](../../docs/ACCURACY.md#rotating-tank) concerns 18 other inviscid runs. The test here uses the same 15 layouts and time steps with viscosity off and on.

We took another measurement to check how marker placement affects the result. The solver sets each marker’s speed. The positions of those markers also determine which parts of the flow we sample. The [plan and identity](ENERGY.md) separate these effects by evaluating the analytic velocity at the **same simulated positions**. All 23 previously recorded fields matched in all 120 observations. [Raw samples](results/sampling.tsv) and [signed differences](results/components.tsv) are available.

At time 2, the viscous roll should retain 73.46% of its initial kinetic energy. The median was 74.35%. The table below uses **means** of signed differences in percentage points so the three terms sum to the total before rounding. Positive means too much kinetic energy at marker centres. The initial rounding term had magnitude below 0.000001 percentage points in all eight groups.

| Flow and time | Velocity | Sampling | Total | Larger absolute velocity term |
| --- | ---: | ---: | ---: | ---: |
| Inviscid, 2.0 | −1.495 | +0.043 | −1.452 | 15 of 15 |
| Viscous, 1.5 | +0.286 | +0.311 | +0.597 | 9 of 15 |
| Viscous, 2.0 | +0.612 | +0.073 | +0.685 | 14 of 15 |

At the end, the speed discrepancies account for most of the average energy gap in both flows. At time 1.5, the sampling term is slightly larger on average for the viscous roll. A finite set of markers can change where it samples the flow even if the trajectories are accurate. The split alone cannot identify which part of the algorithm causes an error.

A [second study](intervals/README.md) varies the viscosity and the time step on a horizontal roll. It gives a direct counterexample to judging accuracy by energy alone. On a 32-cell grid at viscosity 1/256, a change of schedule brought the median absolute energy gap down from 1.00 to 0.04 percentage points. The median marker velocity error rose from 1.17% to 1.33%. The initial conditions here differ from the table above.

## Memory, restart and tests

The time stencil stores twelve extra 32-bit floats per marker after the first step, or 48 MiB for 1,048,576 markers. Extension also keeps indices and temporary values for missing faces. Use `flow.save_checkpoint()` and `EnclosedFlow.from_checkpoint(bytes)` to continue. A solver snapshot alone loses the stencil.

The ENC1 record wraps the uncompressed CKP1 core, 44 bytes for settings and intervals and, after startup, 48 bytes per marker plus four per allocated grid cell for the pending correction. One Zstandard frame, a size and CRC cover the record. The uncompressed limit is 512 MiB. Derived velocities, face lists and residuals are rebuilt on the next step.

[Tests](../../fluid/enclosed_tests.blood) cover analytic rotation, rejected inputs, interval changes, corrupt restarts, serial and pooled agreement and a warmed allocation budget. The [finite model](../../fluid/enclosed_model_tests.blood) runs the actual face extension on a linear ramp while changing walls, positions and gaps of zero, one or two faces. It exhausts 72 states and 216 transitions. Its scope is that finite family of ramps and gaps.

## Reproduce

From the repository root, the first command compares the saved rows. The remaining commands run the solver and finish with the same comparison. They need the [pinned compiler and dependencies](../../README.md#getting-started).

```sh
r=research/enclosed
sh "$r/compare.sh" "$r/results"
out=$(mktemp -d)
sh "$r/energy.sh" tables "$out/saved-energy"
sh "$r/build.sh" "$out/bin"
JOBS=3 sh "$r/run.sh" "$out/bin" "$out/measured"
JOBS=3 sh "$r/energy.sh" "$out/bin" "$out/measured-energy"
```

The [client patch](clients.diff) changes the two clients only. The [additional measurement](energy.diff) exposes the analytic squared speeds that the velocity error already uses. The [Blood analysis](sampling.blood.in) checks each original energy ratio, the analytic decay rate and the reverse triangle inequality between the two velocity fields. The [travel diagnostic](drift.blood.in) reads the public solver. The library is copied as checked out. Use the [original study](../vortex/REPRODUCE.md) to regenerate all baselines. Across architectures or compilers, examine any numerical differences before interpreting a byte mismatch.
