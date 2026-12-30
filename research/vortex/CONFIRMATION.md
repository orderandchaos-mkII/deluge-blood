# Tests on reserved cases

Local decision, 30 December 2026, after the [development experiments](DEVELOPMENT.md) and before inspecting the results for the case list below. The files in [FROZEN.sha256](FROZEN.sha256) identify the solver modifications, the driver, the plan, the selection record and the exact case lists. This is an internal check with no external timestamp.

Use the 240 commands in [cases/reserved](cases/reserved). Each line supplies all arguments for one invocation. Always run the fixed-step serial driver against the tagged Deluge 1.2.3 sources. Compare four arms for each of 60 cases.

| Method | Domain | Purpose |
| --- | --- | --- |
| release | volume | Released method |
| history | volume | Time integration only |
| release | laplace | Liquid coverage and velocity extension only |
| history | laplace | Selected candidate with both changes |

Widths 24 and 40 each use the regular lattice and the four new seeds from the plan. Take four steps per cell at unit speed and repeat at eight steps per cell for 24. Each combination uses a steady vortex, a two-roll stretched vortex, a decaying vortex with kinematic viscosity 1/256 and a sign reversal of the steady vortex. All share the same rectangular slip box. Terminal model time is 2. The final quarter is the endpoint. Lengths, velocities and times use consistent model units.

Apply the thresholds in [PLAN.md](PLAN.md) to **all** 12 regular comparisons together and **all** 48 stratified comparisons together. Require both the ratio of group medians and the median of paired relative reductions to meet the thresholds on particle and face error. Compare maxima over the same groups for the four worst-case tests. Energy error is the absolute difference of sampled energy ratio from the analytic ratio. Report all paired losses, subgroup results, trajectories and coverage, including time integration alone. A peak speed times dt/h over 0.93 or any numerical failure rules out the general recommendation. Thresholds are for interpreting this experiment. None permits promoting a change to untested free surfaces.

Use the executable with all development controls present, even when only four combinations are tested. Calculate comparisons from the saved observations. The timing study runs separately without competing simulations. A change to the numerical candidate in response to these results requires a different confirmation set.
