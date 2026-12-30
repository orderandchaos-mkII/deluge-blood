# Development after the first comparison

A decision log for the [plan](PLAN.md). These are local records. The original solver on the fixed-step clock is always the comparison for a new method.

## Sampling and pressure support

The first 60 runs used the widths 16, 32 and 48, the lattice and seed 93871. The time history significantly improved the jittered vortex, but error still grew under refinement on the regular lattice. At 48 the history result using the regular layout still had 18.66% particle error. Applying the exact pressure mask **after** computing volume defects reduced that to 15.12%. This timing differs from the archived control, which applied the mask before computing the defects. Repeat both operations separately.

Two further experiments follow from these failures.

* A cell surrounded by liquid one step ago need not have become air just because the last marker centre left it. Test a one-step memory of the pressure domain. Require a full 3 × 3 × 3 neighbourhood at the old step (allow stationary walls), plus present volume support. Apply the rule before computing volume defects. This assumes bounded moves, a static box and no marker edits. Challenge it with a real air pocket. It could delay a newly formed interface in a general free-surface simulation.
* Linear transfers can leave a face poorly supported even inside a wet pressure cell. Compare the wider quadratic B-spline transfers and the reflected slip boundaries described by [Ding et al., sections 2 and 4.1](https://www.cs.ucr.edu/~craigs/papers/2019-mac-apic/paper.pdf). Check the first two moments and reproduction of affine fields independently. Apply the same time integration with and without the wider support. Keep the pressure domain independent of the velocity kernel.

Record the cost and effect on the error at faces as well as particles. A more expensive method must be compared with refining the released method. The volume rule and the exact domain remain controls. These changes affect research copies only.

## Why a supported centre is insufficient

Even inside a full old neighbourhood, requiring a positive hat contribution to the cell centre left 224 cells out of the pressure calculation in the regular 32-cell case. The earlier geometry control was reproduced by setting the mask before computing the defects. It gave 4.39% error at 32 and 6.49% at 48 with the release method on the fixed clock.

Compare a broader local check using at least half the expected volume in the old 3 × 3 × 3 neighbourhood, excluding walls. Use it with and without an additional repair for missing face velocities. Dense fluid may surround a face with no marker in its smaller interpolation stencil. At a liquid–liquid face receiving no usable mass, use the mean of the midpoint predictions from axes with two supported neighbours. Use the original mass as a mask so no new value can influence the next. Repeat the repair alone. No physical units or test identifiers enter the branches. This correction is a hypothesis about local gaps in the velocity sampling, with no accuracy guarantee at an interface.

## Removing the half-volume threshold and comparing transfer widths

At 48, requiring half the local volume still lost 624 cells in the repaired history run. Its sampled kinetic energy ratio (0.999995) concealed 7.78% velocity error. The next comparison used strictly positive volume in the old interior neighbourhood. Under a component travel limit of less than one cell, a free interface at the previous step would have to have been in the same or an adjacent cell to enter this one. The test enforces the prior liquid condition on **all** 26 neighbours and on the centre, treating walls as closed. This does not prove that particles will remain evenly spaced.

The symmetric face repair with this history reduced the regular case to 0.63% at 48, then rose to 3.35% at 64. Compare this with quadratic transfers. At 48 the latter gave 0.31% and 0.33% on the regular and jittered layouts with pressure memory. They also showed more damping at 16. Try the fixed half-particle width suggested by [Bardenhagen and Kober, equation 40](https://www.sci.utah.edu/~guilkey/MPMPubs/BardenhagenKober%20copy.pdf#page=9), with two particles per axis per cell. This uses an averaged linear kernel of half-width 1/4 cell and its own second moment in the MAC APIC fit. It is an adaptation of a weighting function. It does not simulate the solid mechanics from that paper.

## Interior memory and harmonic extension

Positive local volume did not suffice at 64. The quadratic run there dropped up to 576 cells. Test dropping the current support condition when every possible one-step source lies in the old interior. This is the `memory` test. For a completely full closed box it will continue to label the entire box as liquid. The absence of missing pressure cells in such a test is then a construction, not a discovery.

The remaining problem is transferring velocity where a face has no usable mass. Compare three versions at the same geometry. Leave the value alone, extend the component by a discrete Laplace solve only at unsupported interior faces, or use the same extension for faces with up to one marker of mass. For a missing patch this is an interpolation assumption. It minimizes squared nearest-neighbour differences at convergence for fixed boundary values. It need not reproduce curved velocity fields. The threshold for the second version is the release's own normalization threshold. Use a simultaneous iteration with the existing wall parity, at most 96 passes and an absolute update threshold of 10⁻⁷ in velocity units. The iteration limit also makes it possible to return an approximate extension.

The trilinear history method with the missing-face extension (`history laplace`) is the primary candidate. It was effective at coarse and fine resolutions, including additional jitter seeds, and retains the release's relatively narrow velocity transfer. The finite-width tent did better on the regular layout at 64 with extension. It has a larger stencil, and received fewer comparisons. The selection is a practical judgement, not a claim of optimality. See [the confirmation record](CONFIRMATION.md).
