# Does the energy gap come from velocity or sampling?

The [retained-energy table](../vortex/results/energy.tsv) shows that the typical viscous roll at time 2 retains about 0.89 percentage points more kinetic energy than the exact spatial average. A moving sample can favour faster or slower parts of the flow. Before collecting an extra quantity, record how to distinguish these effects.

Use the public full-tank solver on the 15 `unit` and 15 `decay` cases in the [reserved list](../vortex/cases/reserved), with the original time steps, layouts and four observation times. Require all 23 original fields at all 120 observations to match the [library replay](results/reserved.tsv) exactly. Keep the analytic velocity out of the step. These runs share initial conditions with the original study and add measurements to known cases.

Let $M_t$ be the mean of half the squared marker speed at time $t$. Evaluate the [exact velocity](../vortex/METHODS.md) at each **current simulated position** and call the corresponding mean $Q_t$. Define $A_t$ as the exact spatial mean kinetic energy divided by its initial value. This is one for the steady roll and $\exp(-\pi^2 t/64)$ for the viscous roll. We can then split the signed discrepancy into three terms.

$$
\frac{M_t}{M_0} - A_t =
\frac{M_t-Q_t}{M_0}
+ \frac{Q_t-A_t Q_0}{M_0}
+ A_t\frac{Q_0-M_0}{M_0}.
$$

1. **Velocity** compares computed and exact speeds at the same positions. Like all kinetic energy comparisons it misses pure changes of direction.
2. **Sampling** measures the change in the energy of the analytic flow sampled by the markers, beyond the expected physical decay. This includes motion of a finite sample and position errors. It cannot distinguish them.
3. **Initialisation** accounts for the difference between analytic and stored starting velocities, including rounding.

Report each signed term in percentage points at each time. Use arithmetic means across the 15 matched cases per flow so that the terms add up. Check the identity per observation before rounding, and count how often the absolute velocity term is larger than the absolute sampling term. Retain the separate medians in the earlier analysis. The split measures kinetic energy at marker centres. It does not measure the affine velocity inside a particle or provide a total energy budget for a splash.
