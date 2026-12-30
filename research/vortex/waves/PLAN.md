# A free surface as a falsification test

The closed tanks favour the method selected in [the original study](../CONFIRMATION.md). A known risk is mistaking the interior of a full box for evidence about a moving waterline. Test the unchanged candidate with a real air region and weak standing waves before recommending where it is useful. This is a separate exploratory challenge.

## Design

Take the 72 commands in [cases](cases). Each command launches a positive wave, a negative wave and a tank at rest. Pair the original APIC solver with the selected time and coverage changes. Do not change the settings after inspecting the measurements. Use a 1 cm long slip tank, width one quarter of the length, 16 and 24 cells along the length. Use depths of half the length and half a cell higher. Test a lattice and stratified seeds 15787 and 437879, jitter 0.72. Use gravity only, surface tension only, and both together. Start from the water preset, disable viscosity, tighten the pressure settings as in the vortex runs, and retain the appropriate forces for each test. There is no reseeding. All runs use the same step selection for both methods and all three launches in a group.

Follow the finite-depth inviscid small-wave reference in [MIT 18.357, Lecture 19, equation 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf#page=1). Set the signed amplitude to ±0.005 times the length or zero. Start from zero elevation with maximum velocity. Each run lasts one linear period. Use a fixed step with at least 192 intervals, at least 2.5 times the number needed by the initial step bound at peak reference speed, rounded up to a multiple of 64. Compare 64 evenly spaced observations at their actual times, excluding time zero.

## Interpretation

The primary score is RMS discrepancy in the normalized first height moment, averaged in squared error over both signs and 64 times. Subtract each starting moment to remove its constant offset. Do not subtract the zero launch. Also score the first velocity moment, the full velocity field evaluated at the moving particles, and the largest height error. Track motion from rest separately, including peak speed. For zero launch use the nonzero amplitude as a fixed normalization. Retain all comparisons by force, placement and depth, including ties, and report failures if any. Check the pressure residual, step bound and particle count.

The reference omits nonlinear effects. It does not give an exact finite-amplitude velocity or surface. Random placements can have numerical motion even at rest. No general recommendation if any force group loses median height or velocity-moment accuracy, or if a group shows worse peak speed at rest. Even consistent gains would still leave breaking waves, curved interfaces and general use untested.
