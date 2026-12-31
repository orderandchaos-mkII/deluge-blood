# Deluge and Optics roadmap

This plan starts from [v1.3.0](https://github.com/orderandchaos-mkII/deluge-blood/releases/tag/v1.3.0). The [changelog](CHANGELOG.md) records what shipped, the [audit](docs/AUDIT.md) covers the original benchmarks and the [API contract](API.md) defines compatibility. The experiments below are proposals.

**Start with [short waves](#short-waves-and-partial-fills) for Deluge and [moving shots](#moving-shots-at-full-resolution) for Optics.** Keep the current defaults while measuring both. In filled tanks, [changing the time step](#changing-the-time-step-in-a-full-tank) still restarts the solver’s two-step update. The alternative failed at high viscosity.

[Further experiments](#further-experiments) · [Recheck the evidence](#recheck-the-evidence) · [Maintenance](#maintenance) · [Release checks](#release-checks)

## Current scope

| Area | Available in 1.3 | Limits |
| --- | --- | --- |
| Simulation | PIC, FLIP, [filtered FLIP](docs/TRANSFER.md), APIC, variable-density projection, viscosity, surface tension, volume-weighted reseeding and moving solids | Uniform staggered grid, voxel boundaries and a shared liquid velocity. Use [`EnclosedFlow`](API.md#fully-filled-tanks) only for one liquid filling a fixed rectangular box with free-slip walls. |
| Materials | Rate-dependent viscosity, phase-specific density and viscosity, pigment diffusion, spray, bubbles, foam and wetting | Miscibility controls dye exchange. Secondary visual effects have no feedback into the main liquid. |
| Geometry | Simple OBJ polygons, indexed marching tetrahedra, binary PLY, mesh and analytic distance fields | Reliable inside/outside tests need closed meshes. Smoothing can preserve global volume while changing local topology. |
| Rendering | Trilinear intersections, dielectric transport, spatial pigment, HDR maps, receiver lighting, directional caustics and [five render presets](README.md#control-cost-and-appearance) | Finite path budgets and approximate single scattering. Moving views need reliable [motion vectors](API.md#temporal-filtering) to reuse pixels. |
| Execution | Blood libraries, reusable buffers, parallel CPU paths, native and Wasm exports, GPU previews | Allocation bounds cover [warmed paths](render/workspace_tests.blood). The browser renders a snapshot. Hosts own checkpoint bytes and external scene state. |
| Distribution | Tagged dependencies and a tested library ZIP | Run the studies and demos from a full checkout. The [released elevator shot](demos/README.md#elevator) uses a local background plate. |

## What to measure next

### Short waves and partial fills

**Can we recover the missing short-wave motion without making still water move?** The two [first-crossing tests](research/water/public/CROSSING.md) used different forces, wavelengths, depths and grids. Compare each with its own control.

| Observation on the regular lattice | What to follow |
| --- | --- |
| Weak water wave, 48 cells, mode 1. Tightening both pressure tolerances moved the first face response from 8.97% to 99.83% of the reference. Quarter-period displacement RMS error barely moved, from 0.0492% to 0.0473% of launch amplitude. | Follow particle displacement and velocity over time before spending more on the pressure solve. |
| Surface tension alone, 32 cells, mode 5. Near the expected flat crossing, 50.58% of the displacement remained. Linear theory gave 0.67% at that sample. | Separate a late crossing from a change in amplitude by measuring both the crossing times and the successive crests. |

1. Reproduce the [quarter-period runs](research/water/REPRODUCE.md#first-crossing). Their [source script](research/water/source.sh) pins v1.2.3. Build a separate copy of the same client against v1.3.0 and compare the overlapping samples before extending it.
2. Follow opposite launches and an undisturbed control for one period, then eight. Halve the step on the same initial markers. Compare the waterline on a cell boundary and half a cell higher, using a lattice, seed 42 and fresh seeds chosen before tuning.
3. Change one thing at a time. Compare [pressure tolerances](research/water/public/README.md#one-very-weak-wave), then [curvature smoothing](research/water/impulse/README.md), then the [position update](research/wave-components/README.md). Record face response, marker velocity, height, phase, peak speed from rest and cost per period. Measure the pressure jump in an instrumented build. The [original reference](research/water/public/CROSSING.md#from-a-signed-launch-to-a-wave-measurement) is inviscid. For water, add a matched viscous reference before attributing amplitude loss to the solver.
4. Publish paired traces and worst cases. Look for lower height and phase errors at reserved depths without worsening [partial-layer drift](docs/BALANCE.md#a-remaining-error-in-partial-layers), [mixed waves](docs/BALANCE.md#two-waves-at-once) or [drop and cavity pressure](docs/ACCURACY.md#drops-and-cavities). Then run the [40-period checks](docs/ACCURACY.md#waves-after-40-periods).

One [volume correction](docs/BALANCE.md#a-remaining-error-in-partial-layers) removed measurable drift in 28 resting controls yet increased small-wave amplitude error by up to 7.11 percentage points. None of the [eight alternative updates](research/wave-components/README.md) passed every criterion.

### Moving shots at full resolution

**Which settings preserve detail through impact at an acceptable cost?** The [moving aquarium](research/optics/motion/README.md) covered just 12 frames at 320 × 200. On one M2 Max, [Fast saved 29.6% of frame time](research/optics/weights/README.md#comparing-settings) versus Standard, with higher displayed error. Detail took twice as long as Final and cut mean displayed RGB error by 60%. The higher-sample reference shares the Final surface and lighting, so it cannot establish surface accuracy.

1. Start with frames 6–17 at 640 × 400, then extend through frame 53. Reuse identical particle records and camera paths across presets. With the [water held still](research/optics/orbit/README.md), compare rebuilding and reusing the same surface and lighting at each camera pose. Try frames 6, 12 and 17 at 1920 × 1200 before budgeting a full sequence.
2. Pair Fast with Standard and Detail with Final. Reverse the order of the settings on repeat, keeping frames in time order. Record surface, lighting, camera, filter and PNG costs, peak memory, worker count and machine load. Time through PNG encoding, excluding simulation and disk writes. Profile the collision camera before revisiting [smaller tiles](research/optics/README.md#would-small-tiles-speed-up-standard).
3. Use [two independent unfiltered references](research/optics/motion/PLAN.md) and report their disagreement. Measure linear and displayed RGB errors, edge error and memory per pixel. Inspect trails after impact. Check [temporal history](docs/AUDIT.md#temporal-reconstruction) along known motion. Score newly exposed backgrounds, reflections and refraction separately. Adjacent frames alone cannot distinguish flicker from a moving highlight.

For a speed-only change, require identical linear images and PNGs within one build and a repeatable saving across both orders. For a quality change, publish matched crops, a short loop and the time and memory cost. Keep a slower setting optional when its benefit depends on the shot.

### Changing the time step in a full tank

**Keep the restart on a step change.** [`EnclosedFlow`](research/enclosed/README.md#how-the-step-works) uses the previous velocity and affine gradients at a fixed interval. A different `f32` interval restarts the update for one step. The [variable-coefficient trial](research/enclosed/intervals/README.md#can-we-keep-the-history-when-the-interval-changes) improved both marker and grid velocity errors in 96 of 96 alternating pairs and 72 of 96 block pairs. All 24 exceptions occurred at the highest tested kinematic viscosity, 1/128 m²/s.

- Start with the [failed pairs](research/enclosed/intervals/results/ratio-losses.tsv). Use the 32-cell grid and seed 99191. Start with eight short steps followed by eight steps three times as long. Log velocity errors immediately before and after each switch. Compare with [forced restarts and omitted position corrections](research/enclosed/intervals/RESETS.md) at the same physical times. Vary the velocity predictor, affine update and projection interval separately in research builds.
- Keep the [original decision rule](research/enclosed/intervals/RATIOS.md). For both ratios (3:1 and 5:3) and each starting order, both errors must fall in every alternating pair and at least 18 of 24 block pairs. Reject a median regression above 5% for either velocity measure at any viscosity. [Energy can get closer while velocity gets worse](research/enclosed/intervals/README.md#why-energy-can-mislead).
- If the candidate passes, test irregular schedules, longer 3D trajectories, serial and pooled agreement, and [`ENC1` restart](fluid/enclosed_tests.blood) across a switch. Measure memory and time per simulated second.

## Further experiments

| Question | Existing evidence and next comparison |
| --- | --- |
| Can dye follow a long orbit? | In the [earlier full-box trial](research/vortex/README.md#where-do-particles-end-up), median marker velocity error was 0.73% at time 8 while median RMS position error reached 13.28% of tank width. Replay those paths through the public API. Test divergence-free interpolation against [passive tracers](research/vortex/paths/dye/PLAN.md) on a fixed velocity record. Test volume-preserving resampling separately. Track worst paths as well as medians. |
| Does the solver handle more complex 3D flow? | The [cube comparison](research/enclosed/README.md#did-the-library-reproduce-the-experiment) ends at time 0.25 in smooth Euler flow, before vortex breakdown. Test viscous Navier–Stokes against an independent reference with matching walls and viscosity. Refine space and time separately. Compare velocity, divergence and energy decay. Turbulence remains unvalidated. |
| Where does the column front lag? | In the [Martin–Moyce comparison](research/column/README.md), recomputing the published mean changed which transfer came closest at 12 cells. Test a moving diaphragm and wall conditions separately at fixed physical width. Retain both targets, the two arrival times and late height, including the [inviscid shortfall](docs/STABILITY.md#collapsing-column). |
| How stable are light moving solids? | Compare the [current pressure coupling](README.md#24-moving-boundaries) with a joint fluid and rigid-body solve. Vary the density ratio, then refine the grid and step separately. Record pressure impulse, body motion, leakage and the onset of instability. |
| When do gaps close or sheets tear? | Extend [stationary cylinders](docs/STABILITY.md#neighbouring-cylinders) to approaching drops and folds in one connected sheet. Compare raw and smoothed surfaces at equal camera and ray budgets. Record local thickness, connectivity, merger time, breakup and volume in the liquid and extracted mesh separately. |
| Can volume correction preserve a level pool? | Compare [marker displacement](fluid/volume.blood) with a density projection at fractional fills. Check the vertical centre of volume alongside total volume, wave height and phase. |
| Would more GPU work pay off? | Compare [preview and transfer kernels](API.md#optional-packages) on another adapter against the CPU. Measure transfer error and peak memory. Include upload, readback and synchronization in total time. |

## Recheck the evidence

From a full checkout with [Blood 0.0.22](README.md#getting-started), rebuild the summaries from saved observations. Each script expects a fresh destination. These commands run the scorers and checks without resimulating the tanks or rendering another shot.

```sh
out=$(mktemp -d)
sh research/water/report.sh tables "$out/water"
sh research/wave-components/report.sh tables "$out/waves"
sh research/optics/report.sh "$out/optics"
sh research/enclosed/intervals/report.sh tables "$out/intervals"
printf 'Reports in %s\n' "$out"
```

Start with `water/crossings.tsv`, `waves/wave-comparison.html`, `optics/weights/motion-time.tsv` and `intervals/ratio-gates.tsv` under that directory. For fresh measurements follow the [wave](research/wave-components/README.md#reproduce), [aquarium](research/optics/motion/README.md#reproduce) and [time-step](research/enclosed/intervals/README.md#reproduce) recipes. Historical replays need the tags named in those recipes.

## Maintenance

- **Compiler upgrades.** Keep one compiler across a shot. [Changing from 0.0.22 to 0.0.26](research/optics/versions/README.md) changed 40 of 72 PNGs on the same inputs. Before moving the pin, review [field patterns](API.md#blood-0026), compare the same saved states and inspect individual outliers before accepting new reference files.
- **Bounded model checks.** Test larger gaps in the [model of missing face velocities](fluid/enclosed_model_tests.blood). Measure when the [96-sweep limit](fluid/enclosed.blood) is reached. In a separate finite model, check that rejected steps leave state intact and that checkpoint reloads resume the same trajectory across interval changes. Report the [states explored and invariants checked](docs/STABILITY.md#model-checking). Numerical stability still needs trajectory tests.
- **Release signing.** The signature on the [v1.3.0 commit](https://github.com/orderandchaos-mkII/deluge-blood/commit/e1e7e399470cde74f61b17fcc494886cef54a956) verified locally. GitHub reported `unknown_key`. A maintainer can check the account’s SSH signing-key registration and verify the status on the next signed commit.

## Release checks

Record the baseline commit, compiler, inputs, reference, held-out cases and decision criteria before tuning. Publish paired results, failed cases, run cost and reproduction commands alongside the study. Keep changes to the solver and renderer independently measurable.

Run `FULL_DAM=1 FULL_SPAN=1 tools/verify-release.sh` from the full checkout for the [extended checks](tools/verify-release.sh). Verify the standalone ZIP, [public install examples](README.md#getting-started), [host bindings](API.md#optional-packages) and [CI matrix](https://github.com/orderandchaos-mkII/deluge-blood/actions/workflows/ci.yml). Check the published files against the release checksums.
