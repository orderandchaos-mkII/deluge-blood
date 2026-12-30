# Does position correction contribute to drift?

Added after seeing the 16 and 32 results in the [longer test](PLAN.md). At width 32 the regular lattice finished with 0.70% relative velocity error. The marker RMS displacement error was 17.10% of the wide side. The field is evaluated at current positions, so both can be true.

[Kugelstadt, Longva, Thuerey and Bender](https://animation.rwth-aachen.de/media/papers/66/2019-TVCG-ImplicitDensityProjection.pdf) explain why a divergence-free velocity alone need not preserve a uniform marker distribution in hybrid liquid methods. They propose an implicit density projection. Deluge uses a local gradient of weighted cell volume defects in [volume.blood](../../../fluid/volume.blood). This experiment concerns that existing local correction.

On an isolated copy, after the history method's projection, zero only the argument that supplies the next position correction. Keep the clock, integration, pressure rule, face repair, collision model and initial particles identical. Repeat all nine history runs with this one change. The pressure solves and trajectories can diverge on subsequent steps. Compare with the unchanged history runs, including actual sample gaps, peak particle count in a cell, velocity, energy and individual paths. This control changes the feedback loop. It cannot assign a percentage of total error to a single source.

This is an exploratory diagnosis. A gain in tracking alone cannot justify turning off the position correction in a general solver.
