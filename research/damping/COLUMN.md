# A test using the whole column

We wrote this protocol after looking at the first pressure intervention on 2026-12-29. In 32-cell APIC with seed 49979687, the absolute gap at 0.48 cells fell from 17.29 points to 0.96 with the nominal target. That intervention has privileged knowledge of the wave. Here we test whether the liquid volume in vertical columns supplies useful information without the wavelength, phase, amplitude, initial sampling bias or a prescribed rest level. We specify one operator and no search for settings. This is an exploratory Deluge experiment.

## Hypothesis and operator

Assume a single connected column of liquid in every horizontal cell, flat floor and vertical reflecting walls. The liquid has constant density and equal marker volumes of $h^3/8$. Use the [released pressure domain and height filter](../../fluid/height.blood). All distances here are in cell widths.

1. Deposit each marker's volume on the horizontal cell centres using a tensor product of centred quadratic B-splines. Sum through the whole column to obtain the equivalent depth $B$. Reflect a contribution outside a wall onto the closest cell inside. The stencil reaches only one centre beyond a wall.
2. Let $z$ be the usual filtered pressure depth, including local fallback values. Let $S$ be the existing flat-patch smoothing matrix on the horizontal rectangle, one half at the centre and one eighth at each of its four neighbours, reflecting missing neighbours back to the centre. The constant $C$ is [the existing long-wave coefficient](../../docs/ACCURACY.md#surface-neighbourhood), $7/24$ for APIC or $7/24+33/112$ for fully filtered FLIP.
3. Form the correction

$$
r=S^{16}\big[B+(1+8C)(I-S)B-z\big].
$$

4. Subtract the mean of $r$ over **resolved upward** cuts. Add this centred correction only to those cuts, clip to the usual $[0.001,1]$ limits and recompute the conductances normally. Count resolution coverage and clipping. Report the maximum change per cut and the maximum absolute change in mean pressure depth from clipping. Keep marker movement, discrete pressure membership, velocity transfer and the time integration rules unchanged.

The quadratic weights for local coordinate $0\le t\le1$ are $(1-t)^2/2$, $1-(1-t)^2/2-t^2/2$ and $t^2/2$. Their mean about the marker vanishes and their second central moment is $1/4$ independent of $t$. For a smooth horizontal cosine of wavenumber $k$, deposition therefore multiplies its coefficient to second order by $1-(kh)^2/8$. In two dimensions the tensor product gives the same expression with $k^2=k_x^2+k_y^2$. Reflection preserves a wall-normal cosine with zero normal derivative.

On a flat rectangular patch, $I-S$ has leading multiplier $(kh)^2/8$. Thus the correction inside the brackets aims for a pressure depth with multiplier $1+C(kh)^2$ through second order. The outer 16 passes reuse the release smoothing length and suppress shorter wavelengths of the **difference**. The derivation does not bound marker noise, predict effective gain across clipping or prove stability. A column integral may turn changes deep in the liquid into fictitious pressure heights.

## Comparisons

- **Bridge.** Two pressure-experiment seeds, two transfers, two grids and two heights, with both position policies. Compare the change in the absolute between-policy gap in final harmonic amplitude. Compare each new result with its own unmodified policy as well.
- **Lattice.** Use the eight regular controls and both policies, kept separate from the jittered cases.
- **Reserved channels.** Use the current policy only. Set aside jitter seeds 86028121 and 104395301 at both grids and transfers and both displacements, 0.48 and 0.72 cells. This makes 16 paired comparisons. Use these to test transfer to new placements once the operator is fixed. Report changes in absolute harmonic, half-range and phase errors against the fine nonlinear reference, and peak speed. Do not use these outcomes to tune the operator.
- **Still water.** Use the [balance driver](../../demos/waves/balance.blood) with zero initial velocity. Pair both grids, both transfers and seeds 0, 49979687, 67867967, 86028121 and 104395301 on the current policy for one linear period. Measure peak speed, peak RMS and final RMS in m/s. Keep the regular grid separate.
- **Square tanks.** Repeat the [96 two-period trials](../../docs/ACCURACY.md#square-tank) on the current policy with and without the new depth estimate. Compare absolute period and amplitude errors against the **linear** targets and peak speed. Record missing crossings as failures. Split by resolution, depth and mode. These runs have no independent nonlinear reference and do not test long-horizon behaviour.

The long channels all use 192 intervals per period for 40 periods. A reduction in the difference between the position rules cannot offset a worsening of accuracy against the reference. Report regressions and retain failed cases. This construction excludes overturning waves, air pockets, dry columns, overhangs, moving solids, multiphase flow and variable marker weights.
