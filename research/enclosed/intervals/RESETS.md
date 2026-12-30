# What changes when the solver forgets its history?

The [interval experiment](PLAN.md) found larger marker and face errors in all 24 cases for each alternating order. Moving to a different interval also puts the integrator back in startup mode. It uses a single velocity level, a full projection interval and no correction for the previous volume error. Those changes may explain some of the extra error.

Repeat the same 24 combinations of grid, viscosity and layout, now using **only** the fixed interval. In a temporary source copy, add a test helper that can put the solver through a startup step, or suppress just the pending displacement by setting it to zero. Leave the time, step count, pressure, marker order and current APIC state untouched. At each cadence compare the following.

* Fixed repeats the public fixed-step run. All 96 reference rows must match byte for byte.
* Reset requests a startup step after every eight steps or every step. This gives the same history schedule as Blocks or Alternate, respectively, at constant step size.
* No shift keeps history and the normal projection interval while zeroing the displacement at the same cadence. An empty displacement uses a different branch from a zero displacement. Here the advective bound keeps velocities inside the limiter.

Check the same four times and the projected intervals. Count errors relative to Fixed at time 2 over the 24 combinations. Retain all three measures and all individual observations. Compare each variable schedule with its fixed-interval reset control. If Reset alone reproduces a directional change from Fixed, a different physical interval was not necessary for that change in these cases. If No shift alone also does so, look at magnitudes before attributing the change to the time integrator. The contributions can interact. The comparison cannot identify the order of convergence or determine which schedule works best in general.

The helper is for this experiment only. Keep it out of the solver package.
