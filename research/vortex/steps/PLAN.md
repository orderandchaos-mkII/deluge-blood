# Can we improve v1.2.3 with the controls it already has?

Recorded after the [secondary settings comparison](../SETTINGS.md) and before these follow-up runs. The release appeared to benefit more from taking smaller steps in a filled rotating box than from adding cells on a lattice. A general recommendation would be risky. Each additional step also transfers information between particles and grid. The earlier [wave challenge](../waves/PLAN.md) and [timing check](../waves/SAMPLING.md) raise separate concerns near air.

Run the original library through its public `Solver.step` with the [pristine clients](../pristine.diff). No experimental fluid code. Use the lattice, seed 42 from the water preset, and new seeds 99013 and 336037 at the same jitter 0.72. Keep the tight pressure settings and force choices in the original study. Matching the preset seed does not make these runs identical to the whole preset. The clocks remain fixed within a run.

## Rotating box

Use the [four analytic flows](../METHODS.md#a-rotating-flow-with-a-known-answer) and [64 runs](rotation). For 32 cells, compare h/4, h/8 and h/16. At 48 cells compare h/4 against 32 cells at h/4 and h/8. Stop at time 2. Reuse the four observation times. The h/4 lattice with one inviscid roll at 32 and 48 is already known from development. Repeat it as a check. The other three flow patterns at these widths and the three jittered seeds extend the settings analysis. The reversed flow shares the geometry and is not statistically independent.

Report relative particle and face errors at the last time, maximum particle error, streamline drift, sampled kinetic energy error and missing pressure cells. Compare missing cells as a fraction of all cells across resolutions. Compare each grid and step combination within a placement. Give the individual outcomes, decrease and increase counts, medians and maxima, with a separate view for seed 42. Halving a step costs twice as many marker updates. Going from 32 to 48 at fixed d/h costs (48/32)⁴ times as many. Do not equate this count with measured wall time.

Call a step change consistent for the tested rotating cases only if it reduces both primary relative errors in **every** paired case of the placement group. Look for reversals at the next halving. Do not infer a convergence order from these steps.

## Standing waves

Use the [same forces, sizes and depths](../waves/PLAN.md). The [96 commands](water) each launch two opposite signs and one rest control. Repeat the original release lattice as a check. All three jittered seeds are new to this comparison. The [second client](half.diff) doubles the number of steps to one linear period, preserving the 64 observation times and the physical initial velocity. Check the clocks and initial quantities directly. Keep the answer for every sign, including rest.

Compare normalized RMS height discrepancy, velocity moment discrepancy, full-field discrepancy, maximum height error, sign-reversing height error and peak speed from rest. Report all pairings, the lattice, all jittered seeds and seed 42, with results grouped by force. Also compare lattice with the median of the three jittered placements within each geometry and force for both clocks. The jitter comparison groups seeds before taking medians over the tank cases.

A broad step recommendation would also require lower median height and velocity discrepancy with no greater maximum height error or maximum rest speed in every force and placement group. Record failures even if the full-field discrepancy improves. These are narrow tests of linearized targets and numerical motion. They cannot justify a production preset change or address turbulence, splashing or a moving obstacle.
