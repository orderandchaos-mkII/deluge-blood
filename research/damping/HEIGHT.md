# Does the estimated surface return the right restoring force?

This exploratory follow-up was specified on 2026-12-29 after seeing early stage budgets, before evaluating the new pressure experiment. In completed 0.48-cell pairs the one-step position contrast had the opposite sign from the final contrast in $J$. The accumulated projection term differed substantially. This is a reason to test what pressure sees at the surface. A budget alone cannot assign a cause.

## Prediction

When the inferred height leads the volume moment, pressure may start opposing the velocity too early. For a linear mode $H=\sin(\omega t)$, $V=\cos(\omega t)$, a restoring acceleration $-\omega(H+\epsilon V)$ gives $dJ/dt=-2\omega\epsilon V^2$. A modest systematic bias can matter over 40 periods. The surface here is a single graph above a horizontal bottom. Its volume moment is available without an interface mesh. Test whether replacing just the first spatial cosine coefficient of the pressure height with one inferred from the markers shrinks the absolute difference in wave amplitude between the two position policies.

## Measure and intervene

Use a new panel of jitter seeds 49979687 and 67867967, 32 and 48 cells, 0.48 and 0.72 cells of nominal displacement, APIC and fully filtered FLIP. Use 192 intervals per period for 40 periods. Pair both position rules in each of the 16 cases.

1. In every vertical column let the top wet cell have index $i$ and upper pressure cut $\theta$ in cells. Evaluate the elevation in cells $z=i-i_{\rm rest}+\theta-1/2$. Use the filtered height for a resolved upward normal, or invert the upward face weight for a local fallback. Require a contiguous wet column. The first coefficient is $C=2\sum z_j b_j/M$ where $M$ is the number of columns and $b_j=\cos(\pi y_j/L)$ at the centre. The sum includes the width.
2. Use the same initial-bias-subtracted marker moment $H$ as the budget. For the baseline record the accumulated linear estimate

   $$
   Q_G=-\sum_n\omega\Delta t\,(V_{n+1}+V_n)\,[C_n/(G A/h)-H_n].
   $$

   It uses the pre-advection height and both endpoint velocities. Compare current minus prior in $Q_G$ to the change of $J$. The formula neglects interior velocity variation, discrete dispersion, nonlinearities and transfer errors. It is a diagnostic, with no fitted pressure response.
3. In two extra arms target $C^*=G(A/h)H$. Use $G=1$ and the existing [untapered gain](../../docs/ACCURACY.md#surface-neighbourhood) at the fundamental. The latter is $1/8+(7/8)(1-\lambda)^{16}(1+\gamma\lambda)$ with $\lambda=\sin^2(\pi/(2n))/2$ for $n$ cells. Use $\gamma=16+8/3$ for APIC and add $132/49$ for fully filtered FLIP. Both targets are diagnostic choices.
4. After the normal height filter, add the least-squares change on the resolved upward cuts that adjusts the coefficient and preserves their mean before clipping. The direction is $b_j-\bar b$ on that subset. Keep the same pressure domain and local fallback weights in this step. Clip heights to the existing $[0.001,1]$ limits and let the usual solver update all conductances, including sideways links. Report coverage, clipping and residual. Do not alter the position correction, timestep, velocity fit or transfer.

Compare the baseline with unmodified runs of each position rule, including all 25 values in all windows. Report changes in absolute amplitude error and phase error against the independent nonlinear reference, and check peak speed. Separate the two heights. Report exceptions and failed runs. A reduction in the difference between the rules can coexist with two worse solutions. This intervention uses knowledge of the mode, tank and initial sampling bias. It is unsuitable as a general-purpose free-surface algorithm, and it cannot establish a unique cause.
