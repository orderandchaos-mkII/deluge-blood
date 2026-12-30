# Deluge and Optics roadmap

The [API contract](API.md) describes the stable 1.x entry points. The [audit](docs/AUDIT.md) gives measured results, source references and known discrepancies. The [changelog](CHANGELOG.md) records the history of each tag.

## Current scope

| Area | Available in 1.3 | Limits |
| --- | --- | --- |
| Simulation | PIC, FLIP, [filtered FLIP](docs/TRANSFER.md), APIC, variable-density projection, viscosity, surface tension, volume-weighted reseeding and moving solids. [EnclosedFlow](API.md#fully-filled-tanks) handles full, fixed boxes. | Uniform staggered grid, voxel boundaries and a shared liquid velocity. [Wave timing, attenuation and rotating tanks](docs/ACCURACY.md) depend on marker layout. [Level pools](docs/BALANCE.md#a-remaining-error-in-partial-layers) can drift at fractional fill heights. The inviscid control underpredicts late column height. |
| Materials | Rate-dependent viscosity, phase-specific density and viscosity, pigment diffusion, spray, bubbles, foam and wetting | The miscibility flag affects dye exchange. Secondary visual effects have no feedback into the main liquid. |
| Geometry | Simple OBJ polygons, indexed marching tetrahedra, binary PLY, mesh and analytic distance fields | Voxelization requires closed geometry for reliable inside/outside tests. Smoothing corrects global mesh volume and can alter local topology. |
| Rendering | Trilinear surface intersections, dielectric transport, spatial pigment, HDR maps, receiver lighting, directional caustics and variance-guided filtering. [Fast and Detail](README.md#control-cost-and-appearance) extend the exposure settings. | Finite path budgets and approximate single scattering. Temporal filtering needs motion vectors when the scene moves. |
| Execution | Blood libraries with reusable buffers, parallel CPU paths, native and Wasm exports, GPU previews | The allocation budget applies to measured warmed paths. The browser renders a snapshot. A host owns checkpoint bytes and supplies external scene state. |
| Distribution | Tagged Git dependencies and an independently tested ZIP of both libraries | The full workspace contains the examples and optional companions. The published elevator take uses a local background plate. |

## What to measure next

The following are research questions. They carry no release date or compatibility promise.

1. **Free surfaces.** Extend the [first-step measurements](research/water/public/README.md) to sustained waves at partial depths. Separate sensitivity to the pressure tolerance from the [loss of capillary response](research/water/impulse/README.md). Check noise on curved surfaces before changing the curvature filter. Reduce [amplitude loss](docs/ACCURACY.md#held-out-channel-tests) while retaining the phase and peak-speed improvements. Recover a level surface at partial depths without moving correctly weighted markers. Compare changes against the [mixed waves](docs/BALANCE.md#two-waves-at-once) and [longer standing waves](docs/DAMPING.md), checking timing as well as height. Check moving drops through approach, merger and breakup, especially [thin air gaps](docs/STABILITY.md#neighbouring-cylinders) in one connected body of liquid. Compare marker-based volume control with a density projection. Extend the [column study](docs/AUDIT.md#sensitivity-to-marker-placement) with a moving diaphragm and vary wall conditions at fixed resolution.
2. **Moving solids.** Compare the partitioned pressure coupling with a joint fluid and rigid-body solve over a range of density ratios. Measure added-mass stability and convergence of the voxel boundary under refinement.
3. **Thin sheets.** Track topology, local thickness and temporal stability alongside extracted mesh volume. Compare the smoothed and raw fields at the same camera and ray budget.
4. **Optics.** Extend the [12-frame glass tank comparison](research/optics/motion/README.md) to longer sequences at delivery resolution. Compare with the [paused camera](research/optics/orbit/README.md). Separate flicker from changing silhouettes and newly visible backgrounds. Profile the camera on collisions and measure the cost of keeping a history per pixel. Check thin sheets and refracted motion before adjusting defaults.
5. **Vortex accuracy.** Follow up the [variable-interval experiment](research/enclosed/intervals/README.md) on the errors at higher viscosity. Test nonperiodic schedules and longer three-dimensional trajectories. Keep the full-box condition explicit. For waves, test the [effect of the position update](research/wave-components/README.md) against changes in the surface pressure response. Compare divergence-free interpolation and volume-preserving resampling against [passive tracers](research/vortex/paths/dye/PLAN.md). Include regular marker layouts and measure both velocity error and tracking over several orbits.
6. **Hardware.** Expand native shader comparisons to more adapters. Measure transfer error, memory limits and synchronization costs before considering further GPU simulation stages.

## Release checks

Run the [release script](tools/verify-release.sh) and [numerical verification](demos/README.md#dam-break) with the documented compiler. Check the standalone package separately, exercise the public install commands and inspect the [CI matrix](https://github.com/orderandchaos-mkII/deluge-blood/actions/workflows/ci.yml). Changes to numerical or visual results should include a reproduction and state what the measurement can establish.
