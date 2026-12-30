# Transfer tests on reserved cases

Local decisions, 30 December 2026. Known before this plan: the original matrices, placement and wave screen, plus a lattice row from the opposing launches. No reserved results were available. Keep the [original gates](PLAN.md) and [group reductions](COMPARISONS.md). The four-pass placement has already failed. A favourable subset here cannot qualify it for release.

Use 3102803, 4017089, 6079139 and 7012991. Include the unjittered lattice once per setting as a control. Lattice rows at existing settings are repeats for reproducibility only. Build the same tagged solver with the diagnostic code and no variant. Freeze the source of that build before looking at the results.

## Rest

Run `sh research/water/measure.sh transfer BIN NEW_DIRECTORY 6`. For each physical tank (length in mm, cells along length and height, width in cells) = (10,16,4), (13,12,6), (27,24,8), use both fills n/2 and (n+1)/2. Run for 100 steps with the same prescription as before. Repeat with twice as many steps of half the size so the duration in each tank stays fixed. Distinct tanks also change the relative importance of gravity and capillarity. Use these as sensitivity tests, with no claim of convergence.

Run ordinary water, ordinary water with tighter pressure, and the no-force control with the ordinary pressure settings. For the nonzero seeds also run water after the four-pass placement. Check how much tightening pressure changes grid imbalance and particle motion. Record the largest absolute relative change in RMS speed for a nonzero seed, report the counts of smaller imbalances, rest-gate decisions by tank, fill and timestep, and failures. The exact zero-force requirement stays in effect.

## Moving

Run `sh research/water/measure.sh refine BIN NEW_DIRECTORY 6`. Compare the same three standing waves at both amplitudes for four periods in a fixed 10 mm channel. Use n = 16 and n = 24, width n/4. At each resolution use the original steps per period rule and repeat with twice the intervals. Retain the same continuum initial velocity field evaluated at the final positions in each layout. Use ordinary and four-pass placements on the same four seeds. Report all six decisions separately per grid and step count. Record the largest worsening in a matched pair and the identity of each seed with largest accumulated RMS.

This is a transfer check on small, deterministic batches. The same seed at different resolutions does not assign the same offsets to identical physical positions. Smaller timestep comparisons also change the number of particle/grid transfers. No new candidate will be chosen using these cases. No recommendation is being made that would trigger the separate mixed-wave acceptance test.
