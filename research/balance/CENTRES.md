# Follow-up on pressure samples at a level interface

This is a separate bug investigation prompted by the half-layer cases of the [placement study](PLAN.md). It concerns **ordinary regular seeding** in the public solver. No new marker placement is needed. It does not change the placement criteria or any v1.2.2 measurement.

## Diagnosis and first candidate

The first-step grid at 8.5 cells of water in the 4 × 16 × 16 tank had 56 of 64 centres in the upper pressure row. Along one column of the plan view, the deposited amounts in adjacent cells were 0.49999988 and 0.5. At that edge the fallback interpolated a zero sideways cut, alongside a zero vertical cut. Both became 0.001 cell, giving both faces about 1,000 times the regular conductance. In an exploratory run with a 0.6 ms step, the top centre had head 0.00050033 cell. It applied about half a gravity step to the horizontal face. The pressure residual alone cannot detect this geometric error.

For the first candidate, treat a supported, flat 1, ½, 0 normal profile as ending at the middle sample. The solver can represent the surface one complete spacing from the interior point instead of placing a nearly singular point on it. Check for a liquid neighbour inside, open air outside and a level transverse neighbourhood. Keep the raw deposits, particles and marker weights intact. A first guard of 2⁻¹⁶ cell equivalents (128 single-precision unit spacings at one) is a numerical choice. It is much smaller than the existing 0.001 minimum cut. Test both sides of this guard. A displaced discontinuity would be a problem too.

This first candidate has already been tried on the three regular half fills at eight markers, the lowest at 64 markers and one ordinary and one mirrored layout at 8.5. The full rest matrix has started again. The checks below are additional experiments, not a blind test of a previously unknown defect.

## Checks to run before considering a patch

* Use the public regular seed for eight markers, also test 64. Reverse the order of the same particles and weights. Vary physical length and depth. Check exact ties and offsets near zero, near the candidate guard and beyond the minimum cut. Measure pressure head, which centres participate, deposited amounts, largest horizontal face speed and marker speed. A fix should remove the large false impulse without transferring it to the next interval. State the remaining range of validity.
* Repeat the original rest matrix with no changes to the measurement. Check the first step and the full period, including ordinary jitter. Compare the complete rotation and mixed-wave histories and their timestep checks. Check an independent scale, the public API, narrow geometry, true slopes and protected thin sheets.
* Retain the detector as a regression test only after reproducing failure on v1.2.2. Check native tests, capillary waves, drops, moving solids, dam break, package integrity and existing performance controls. Audit any numerical differences before release. The study's mirrored placement remains an independent experimental arm.
