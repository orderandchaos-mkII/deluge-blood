# Replace a restart with variable coefficients?

In the [forced-start controls](results/control-pairs.tsv), restarting at every step increased both velocity errors in all 24 cases, even without changing the interval. Try preserving history in a **temporary** solver. No change to the published API, its first step or its restart rules is implied.

## Formula

Write $d$ for the next interval, $p$ for the previous one and $r=d/p$. For transport, integrate the line through the two previous velocities from 0 to $d$. This gives an average velocity $u_n+(r/2)(u_n-u_{n-1})$. Use the same prediction in the component speed check.

For the grid stage use [Li and Liao, equation 1.4](https://arxiv.org/pdf/2201.00527#page=2). Solving the variable-step backward difference formula for its newest value gives

$$
u_{n+1}=u_n+\frac{r^2}{1+2r}(u_n-u_{n-1})+\frac{1+r}{1+2r}d\,F_{n+1}.
$$

Use the middle coefficient on the previous difference for both velocity and the nine affine coefficients before transfer. Use the last time factor for viscosity and the pressure projection. Retain the pending marker displacement. When $r=1$, use the fixed implementation's arithmetic exactly. The reference analyses an initial-value formula. Its stability results cannot be extended here to the split particle, pressure, viscosity and displacement steps without further analysis.

## Comparisons before looking at trial results

1. Reuse the [24 combinations and five schedules](PLAN.md). First compare on the already examined 3:1 ratio of long to short steps. Keep every fixed-step result byte-identical and check each projection interval. Count rejected steps and report failures.
2. Make a second comparison on a milder 5:3 schedule. Short and long steps are now 3/4 and 5/4 of the fixed interval. Run the public solver and the candidate with exactly these schedules. This is a new interval choice on the same grids and layouts. Run it regardless of the result on the 3:1 schedule. Use one implementation of the variable coefficients throughout.
3. For each schedule and ratio, compare final marker and grid relative velocity errors and absolute energy gaps in the 24 matched pairs. Record the direction of the change, median ratios, worst individual ratios and every case with an increased velocity error. Count both initial orders separately. Use the same four observation times, retaining the first three as diagnostics.
4. For the candidate to merit more development, require both velocity errors to decrease on **each** alternating case and on at least 18 of 24 cases per block order at each ratio. Reject any median regression above 5% in either velocity error within a viscosity, ratio and order. A failure of any gate keeps this a research result. Even a pass needs independent trajectories, arbitrary step sequences, stability and restart tests before library use.

The growth multiplier on the previous difference is 9/7 when the interval triples. Very large ratios can amplify errors. The experiment accepts only the specified schedules, uses no saved solver checkpoints and does not exercise parallel stepping.
