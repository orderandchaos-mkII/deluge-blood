# Can the time update alone explain the lost height?

[Prediction before the new runs](PLAN.md) · [All 144 differences](results/mode-pairs.tsv) · [Group results](results/mode-summary.tsv) · [Time step ratios](results/scaling.tsv) · [Reproduce](../README.md#reproduce)

**For one change, closely.** We compared two ways of moving a marker before a full grid velocity update. The second uses its previous velocity too. A single linear oscillator predicted the direction of the change in the sine component of the wave in all 48 comparisons. Across the six groups the median relative discrepancy in that prediction ranged from 1.17% to 1.89%. The oscillator missed much of the change when the grid update also used history.

## Prediction

A small standing wave has a height and a velocity. In units of phase, its simplest model has height derivative equal to velocity and velocity derivative equal to minus height. The [finite-depth dispersion relation](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf#page=1) gives the linear frequency. [Cameron's notes](https://www.math.umd.edu/~mariakc/AMSC661/LectureNotes/SymplecticMethods.pdf#page=16) describe symplectic Euler. [Jiang and Schroeder](https://www.cs.ucr.edu/~craigs/papers/2023-second-order-c/paper.pdf#page=4) motivate the multistep update in the [original trial](../../vortex/METHODS.md#time-integration).

We derived the following diagnostic for this comparison. Let a be the linear angular frequency times the time step. Advance height first, then update velocity from the new height. The two roots of the height recurrence have unit magnitude for the small steps here. Extrapolate **only** the velocity used for the height move, taking 1.5 times its current value minus 0.5 times its previous one. The new roots have magnitude √(1 − a²/2) per step. The amplitude loss over a fixed period should shrink roughly in proportion to the step. The [derivation](PLAN.md) includes startup and the effect of updating velocity with history. We computed both signals directly and [tested them against the eliminated recurrences](../scores/oscillator.blood). No coefficient was fitted to the simulated waves.

## A test on new depths

We knew the [earlier results](../README.md) when choosing this question. For the prediction test we added one full cell to each previous depth, used the lattice and a new jitter seed 104729, and ran the original interval count and twice that count. The tank length, resolutions, three force groups and launch sizes stayed fixed. Each setting used four numerical schemes and three launches. This gave 576 trajectories and 36,864 observations.

Take half the positive signal minus half the negative, which isolates the part that changes sign with the launch. Subtract the drift-first result from the result with the additional position predictor. Project this difference onto the sine of the prescribed wave phase over 64 equally spaced times. This measures a change in a component of normalized height. It is neither the absolute accuracy of the wave nor the energy in the tank.

| Force | Step | Measured sine change | Oscillator | Median relative discrepancy | Signs correct |
| --- | --- | ---: | ---: | ---: | ---: |
| Gravity | Original | −2.496% | −2.518% | 1.53% | 8/8 |
| Gravity | Half | −1.260% | −1.272% | 1.39% | 8/8 |
| Surface tension | Original | −0.717% | −0.752% | 1.77% | 8/8 |
| Surface tension | Half | −0.365% | −0.377% | 1.89% | 8/8 |
| Both | Original | −1.174% | −1.187% | 1.19% | 8/8 |
| Both | Half | −0.589% | −0.597% | 1.17% | 8/8 |

The change columns are medians as a percentage of launch amplitude. Relative discrepancy is the median of the absolute error divided by the absolute prediction **per pair**. The largest individual discrepancy was 17.55%. The [plan](PLAN.md) required at least seven matching signs and at most 25% median discrepancy in each row. The median paired ratios after halving the step were **0.505, 0.499 and 0.501** respectively, all within the specified interval of 0.375 to 0.625. A ratio near 0.5 here describes this particular difference between updates. It does not show that halving the step halves the solver's error.

![Three height differences, showing the close match for the first predictor and a larger discrepancy after changing the velocity update](results/oscillator.svg)

Each row compares a method with drift. The band spans the eight measured cases at every observation. The two lines show the pointwise medians of those cases and their predictions. The numbers on the right use the median of eight individual RMS values over the period. To compare both intervals and all three forces, open `wave-comparison.html` from the [report command](../README.md#reproduce). It runs offline.

## Where the model fails

When the velocity update also uses two times, the model predicts recovery of most of the lost amplitude. It has no APIC slopes, so it predicts identical waveforms for the velocity and affine cases. The simulations disagree.

For example, with both forces and the original interval, the model predicts a sine change of −0.013% of launch amplitude for each of those two cases. We measured −0.146% and −0.076%. The cosine changes were −0.820% and +0.002% respectively. The velocity-only discrepancy is particularly clear in the whole waveform. Its median difference from drift was 0.691% RMS, and subtracting the model prediction left 0.690%. In the position-only comparison the corresponding values were 0.941% and 0.020%.

This isolates one source of amplitude loss in the position-only update. It leaves pressure, the waterline estimate, volume displacement, transfer of local velocity variation and their interactions unresolved. It cannot explain the entire free-surface regression or justify changing the water preset.
