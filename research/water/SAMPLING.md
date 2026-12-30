# Sampling experiment

Local extension, 30 December 2026. The diagnostic matrix is known. The comparisons below are planned before testing the new placements. The [original pass criteria](PLAN.md#decisions-before-trying-changes) stand.

## Rationale

In the jittered release runs, tightening pressure settings lowered net grid flow imbalance while barely changing particle speeds. The lattice was much quieter. We want to test a one-time adjustment to jittered positions. Keep the same particles in the same half-cell strata. Minimise the squared difference between the deposited marker volumes and those of one centred marker per occupied stratum. Use the trilinear weights from the pressure method. The ideal integrated volume matches this target for axis-aligned boxes built from whole strata. Do not infer a ground truth for general geometry.

Use the transpose of the derivative of the deposit, projected back into each stratum. Test 1, 4, 16 and 64 simultaneous gradient updates with step 1/8 when the gradient is in units of one marker volume. Record how far the markers actually moved. Compare unmodified jitter, half jitter and the regular grid. Also compare the earlier mirrored placement on mixed waves if a candidate reaches that stage. Take the smallest iteration count passing the rest gates, and examine the others for sensitivity. Retain all reported cases. If this approach fails, record the reason before changing direction.

[Position Based Fluids](https://matthias-research.github.io/pages/publications/pbf_sig_preprint.pdf) corrects density constraints through particle positions using SPH kernels. [Implicit Density Projection](https://www.vci.rwth-aachen.de/publications/0000/0537/) treats volume in hybrid liquid simulation. Both concern time integration. Our trial changes positions only before assigning initial velocities. Neither paper demonstrates this placement rule.

## Development tests

Use the full preset, the same eight nonzero seeds and both fills in the [diagnostic design](PLAN.md). Retain the default surface tension, viscosity, pressure settings and position correction.

For the first moving tests use APIC in a 10 mm channel 4 cells across, 16 cells long and high, filled to 8 cells. Start a wave from its velocity maximum with a force-free tangential wall. Use the 8 seeds at A/L = 0.005 and 0.015 under gravity alone, capillarity alone and both together. Use inviscid linear theory as the comparison, the tighter pressure settings from the earlier wave tests, and four periods with at least 192 steps per period and at most half the solver's initial bound. Define a group by amplitude and force combination. Compare the last-period sine and cosine coefficients and the normalized RMS discrepancy from the sine over the whole run. The finite amplitudes and discrete quadrature can contribute to the discrepancy. This test can reject a new sampler. Passing it alone is insufficient to recommend one.

The [additional test seeds](PLAN.md) remain reserved. If needed, detail the mixed-wave and confirmation comparisons before running them.
