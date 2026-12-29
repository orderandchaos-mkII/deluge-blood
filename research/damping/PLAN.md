# Standing-wave study plan

This is a local design record, written on 2026-12-29 after viewing the v1.2.1 measurements and before running the new cases. It has no external timestamp or registration. Keep the published cases separate from new measurements. Report any changes to this plan.

## Existing evidence

In the v1.2.1 archive `bench/motion` compares the new pressure heights with two position rules. In the original 12 cases at 32 cells and $A/L=0.015$ the median paired decrease in the displacement harmonic was 0.09, 2.03, 5.27, 9.73 and 15.63 percentage points at periods 1, 10, 20, 30 and 40. In all 12 cases the gap grew more during periods 21–40 than during 1–20. At $A/L=0.025$ the final median decrease was 1.93 points. In the separate matched controls, 0.48 cells lost more amplitude than 0.72 at both resolutions. These observations motivated the design. A decrease can also remove excess amplitude.

## Primary comparisons

Use the v1.2.1 gravity channel, changing only the local defect for the position correction. Call the v1.2.0 defect `prior` and the v1.2.1 defect `current`. Both use v1.2.1 pressure heights, timestepping, transfer and fit. Use APIC and 100% FLIP with the full velocity fit. Each comparison uses identical starting particles and velocities.

1. Does the **change in amplitude** depend on amplitude in cells? Over 40 periods, compare current minus prior at nominal $A/h=0.48$ and $0.72$ at fixed seed, transfer and grid. Also check the intervening region and both sides. Measure the actual top wet pressure cell in each vertical column before advection. Test whether all columns stay on the resting row for waves below half a cell and whether the largest adjacent decrease in the magnitude of the gap falls immediately either side of 0.50. A scan alone cannot identify causation. Check the release-style phase and amplitude against the independent gravity calculation as well as reporting the paired change.
2. **Immediate or accumulated?** From each pre-move state, use one pressure solve and the same velocities for three alternatives. Apply each position rule and a zero defect separately. Continue just the assigned trajectory. For the squared first-mode signal $J=H^2+V^2$ sum the one-step changes under current minus prior on each trajectory, including their symmetric average. Compare signs and magnitudes against the observed paired difference in $J$ at the end. Also record the change in $J$ from advection and the velocity update without a shift. Classify a larger remaining history term by absolute size. A step on a fixed state cannot predict a full alternative run.
3. **Energy accounting.** Track equal-mass marker kinetic and gravitational potential changes, including a separate APIC affine term. Difference the grid energies before forces, before projection and after projection and slip. Keep the change of representation separate from potential energy and the effect of the move. Check each ledger against independently computed endpoints. Keep peak speed, particle count, support, timestep and balance checks. Compare a change in the wave with a change in total energy and avoid using either alone to infer the other.

Use medians of paired differences, sign counts, ranges and raw cases. Use percentage points for amplitude, cycles for phase and dimensionless changes for $J$ and energy. Increasing the number of periods does not create independent replicates. Do not fit a threshold. No change to the production solver, no selection of parameters against this panel and no prediction of general stability.

## Cases

- **Replay.** All 40 archived motion pairs, including the original 28, using both positions. Compare the 25 standard fields with the originals in all windows.
- **Scan.** New jitter seeds 1299709, 15485863 and 32452843, width $L/8$, 32 and 48 cells along the channel, both transfers, 192 nominal intervals per period and nominal $A/h$ in 0.40, 0.48, 0.50, 0.52, 0.60, 0.72, 0.80. This is 84 pairs. Hold seed and transfer together across heights. There are 12 matched comparisons of 0.48 with 0.72. At fixed $A/L=0.015$, 32 and 48 cells also give these two displacements.
- **Step size.** Repeat the 32-cell scan at 0.48 and 0.72 with 96 and 384 intervals per period, giving another 24 pairs.
- **Controls.** Repeat both resolutions, both transfers and 0.48 and 0.72 on the regular lattice, giving eight pairs. In addition, follow the zero-defect trajectory for these eight and the eight corresponding runs with seed 1299709.
- **References.** For each new amplitude ratio, compare the 24-node, 768-interval gravity solution with a finer 32-node, 1536-interval integration at 40 periods. Use the same decimal ratio for both. Report the discrepancy alongside the solver errors. The discrete representation of the input ratio may differ by a final rounding in the particle code.

The target is 156 pairs and 16 zero-defect trajectories. If a run fails, identify it and keep it out of comparisons requiring the missing endpoint. Do not substitute a new seed. Test the instrumentation on development cases and compare its ordinary output against an uninstrumented build before interpreting changes.

## Interpolation diagnostic

Added before the instrumented runs, while the unchanged control build is running. On each projected field sample eight phases per period in a fixed interior block. Compare the divergence of the standard trilinear reconstruction at a quarter-cell offset in all eight octants with the derivative predicted by the quadratic/linear B-spline construction of [Schroeder, Roy Chowdhury and Shinar](https://www.cs.ucr.edu/~shinar/papers/2022_div_free.pdf#page=6). Record the discrete divergence at the centre for scale. Require a full wet neighbourhood and report coverage. Evaluate the fields on identical data. The spline diagnostic does not move the particles or address extrapolation into air. This tests a precondition for trying a new advection method. It cannot measure its effect on wave damping.
