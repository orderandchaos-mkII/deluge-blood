# Can paired marker offsets suppress the initial pressure signal?

We added this experiment on 2026-12-29 after checking the [independent-jitter prediction](NOISE.md). The motivation is [Hammersley and Morton's antithetic variates (1956)](https://www.cambridge.org/core/journals/mathematical-proceedings-of-the-cambridge-philosophical-society/article/abs/new-monte-carlo-technique-antithetic-variates/69A9BBEDC6A4F1B1AF7E0764CD422E15). Negatively correlated contributions can reduce the variance of an average. Whether that happens depends on the actual measurement. Here we derive the prediction for the same quadratic deposition and pressure filter as before.

## Protocol

Repeat the 1,536 static cases with **the same seeds**. Within one cell, the upper and lower halves contain four vertical pairs of markers. For each pair, keep the lower marker. Give the upper marker the opposite horizontal offsets about the shared subcell centre. Keep each marker's vertical coordinate unchanged. For example the two horizontal locations in one quadrant are now $(1/4+\xi,1/4+\eta)$ and $(1/4-\xi,1/4-\eta)$ relative to the cell centre. Each still has the same marginal distribution in the independent uniform model. The cell retains all eight markers, one per subcell.

Compare the RMS of the smoothed deposited contribution with its prediction and with the original independent layout. We expect lower noise in this contribution in all six shapes and both transfer settings. Also compare the actual local and modified pressure heights before motion. Include adverse cases. The local estimator uses vertical position as well. Suppressing horizontal noise can change the covariance between the two signals. The prediction concerns only the deposited part. The test changes one initialization and leaves every operator and filter unchanged. It uses no extra fit, fresh seeds or tuning.

## Prediction

Use the [cosine basis and notation](NOISE.md#calculation) from the independent calculation. For a given centre and stratum in one direction split its contribution as $F=M+e+o$. Here $M$ is the conditional mean, $e$ the centred even part in the offset and $o$ the odd part. With $b=1-\cos q$,

$$
e=-\sqrt{2}\cos t\, b(\xi^2-a^2/3),\qquad
o=-\sqrt{2}\,(2\mu b\cos t+\sin t\,\sin q)\xi .
$$

Symmetry gives zero covariance of $e$ and $o$. Let $E_q$ and $O_q$ be their variances averaged over positions and signs. Then

$$
E_q=4a^4 b^2/45,\qquad O_q=V_q-E_q.
$$

The constant mode has $E_0=O_0=0$. Taking the **mean of two opposite samples** of the two-dimensional product leaves $(M_x+e_x)(M_y+e_y)+o_x o_y$. Independence of the two axes and symmetry give the modal variance

$$
\operatorname{Var}(\widehat B_{pq}) =
\frac{d}{4wn}\left[E_p R_q+R_p E_q+E_p E_q+O_p O_q\right].
$$

There are $4wnd$ pairs, each weighted by $1/(4wn)$. This accounts for the changed prefactor. We apply the same filter and sum over modes as in the first experiment. At long wavelengths the original variance starts at second order in wavenumber. Now $E_q$ starts at fourth order and the product of the two odd variances also starts at fourth order. The depth dependence is unchanged. A lower constant would still leave RMS noise growing as the square root of depth.

This is a proposed initialization for this test only. It assumes full cells, a particular stratification and a preferred vertical direction. The pairing need not persist in a moving liquid. No change to equilibrium speeds, wave accuracy or rendering follows from the variance argument alone.

### Does pairing help only because of the chosen filter?

For the deposited term we can answer this under the uniform model. **Pairing strictly reduces the predicted variance of every nonconstant horizontal cosine mode** for any jitter half-width $0<a\le 1/4$ that keeps each marker in its subcell. This is a comparison at equal particle count. We obtained this bound after examining the measurements.

Let $D_q=O_q-E_q$ and $M=wn$. Subtract the paired variance above from the [independent variance](NOISE.md#calculation). Using $V_q=O_q+E_q$, the difference factors as

$$
\frac{8M}{d}\left[
\operatorname{Var}_{\mathrm{ind}}(\widehat B_{pq})-
\operatorname{Var}_{\mathrm{pair}}(\widehat B_{pq})\right]
= D_p(R_q-D_q)+R_pD_q.
$$

To see the sign, use $0\le b=1-\cos q\le 2$. The odd variance satisfies

$$
O_q=a^2\left(\frac{b^2}{12}+\frac{\sin^2 q}{3}\right)
=a^2\left(\frac{2b}{3}-\frac{b^2}{4}\right)
\le \frac{4a^2}{9}\le\frac1{36}.
$$

Also $E_q\le (16a^2/15)O_q\le O_q/15$, by retaining only the first term in the expression for $O_q$. Thus $0\le D_q\le1/36$, with strict positivity for nonzero $q$. Finally $5/16+a^2/3\le1/3$, so $R_q\ge(1-2/3)^2=1/9$. This proves the claim, including modes constant along just one axis. At zero jitter both variances vanish.

Multiplying each coefficient by the same fixed filter gain in both layouts preserves the ordering, with equality on modes the filter removes. Summing the variances therefore predicts a smaller mean-square deviation for **any** filter diagonal in this basis that passes at least one nonconstant mode. The proof concerns the initial deposited contribution on full rectangular grids. It gives no such guarantee for a single seed, the local height, clipping, the mean bias or subsequent motion.

We checked the factorization in [Blood](analysis/noise.blood) and independently integrated the squared paired response with a three-by-three Gauss rule in each horizontal subcell. The test covers all 20 modes on a 4 × 5 grid at half-widths 0, 0.1764 and 0.25. It reflects both offsets together. Averaging over all four sign combinations would erase the odd–odd product and would require a different sampling scheme.

### Why the first moment matters

After this calculation we found a direct precedent in [Gabrielli and Joyce (2008), *Two-point correlation properties of stochastic splitting processes*](https://doi.org/10.1103/PhysRevE.77.031139). In [equation 26 of the preprint](https://arxiv.org/pdf/0711.0270#page=7) they fix the centre of mass of each group to remove the term quadratic in wavenumber from the density spectrum. They give the two-particle construction with opposite displacements and [extend the condition to several dimensions](https://arxiv.org/pdf/0711.0270#page=8).

Viewed from above, our pair has the same property. For a horizontal wave vector $\mathbf k$ the two offsets $\pm\mathbf u$ give the average $\cos(\mathbf k\cdot\mathbf u)$. Its random part starts at second order in $|\mathbf k|$, so its variance starts at fourth order. The vertical centre of mass still fluctuates. The argument applies to horizontal density. It cannot predict the local surface estimator, which depends on vertical position. The calculation above adds the finite tank, reflected weights and pressure smoothing needed to predict the size of the deposited signal here.

## Still water after one period

This follow-up was specified after seeing the initial paired measurements. The whole-column height and the released local height both had lower initial centred errors with paired offsets. We next ask whether either effect survives gravity and repeated pressure projection. No pair constraints are applied after seeding.

Repeat the [balance test](../../demos/waves/balance.blood) for both transfers and grids at seeds 49979687, 67867967, 86028121 and 104395301. Use both the released and whole-column pressure heights. Compare these 32 additional runs against the original 32 jittered histories, keeping the pressure variant, transfer, seed and resolution together. Check initial pressure-head RMS, first-step speed, peak speed and RMS speed at the end. The working hypothesis is a lower peak under each pressure rule. A lower first speed need not persist. Run the eight regular controls again to check that the operation at zero jitter leaves them unchanged.

The four jitter seeds were used in the channel experiments. This is an exploratory control in a flat, motionless tank. It supplies no estimate of a wave's decay or of behaviour after a sheet breaks.

## What changed at rest?

Each entry summarizes the same 128 seeds. We average the squared deviations over all layouts in a row before taking a square root. Units are cell widths. The prediction and first measurement concern only the smoothed deposited contribution in the paired layouts. The local and whole-column values measure the final pressure heights on those layouts after subtracting their individual plane means. The last column reports the decrease in deposited RMS relative to the [original layouts](NOISE.md#results).

| Width × length × depth | Transfer | Predicted | Measured | Local | Whole column | Drop in deposited RMS |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 4 × 32 × 8 | APIC | 0.000514 | 0.000499 | 0.008558 | 0.005510 | 94.8% |
| 4 × 32 × 8 | Filtered FLIP | 0.000601 | 0.000583 | 0.008938 | 0.005802 | 94.6% |
| 4 × 32 × 16 | APIC | 0.000727 | 0.000725 | 0.008339 | 0.005460 | 94.5% |
| 4 × 32 × 16 | Filtered FLIP | 0.000849 | 0.000846 | 0.008713 | 0.005757 | 94.3% |
| 4 × 32 × 24 | APIC | 0.000891 | 0.000888 | 0.008448 | 0.005503 | 94.4% |
| 4 × 32 × 24 | Filtered FLIP | 0.001040 | 0.001037 | 0.008822 | 0.005808 | 94.2% |
| 6 × 48 × 24 | APIC | 0.000861 | 0.000857 | 0.008109 | 0.005218 | 94.7% |
| 6 × 48 × 24 | Filtered FLIP | 0.001000 | 0.000995 | 0.008465 | 0.005485 | 94.4% |
| 16 × 16 × 8 | APIC | 0.000484 | 0.000487 | 0.007681 | 0.005059 | 94.4% |
| 16 × 16 × 8 | Filtered FLIP | 0.000562 | 0.000566 | 0.008024 | 0.005303 | 94.2% |
| 32 × 32 × 16 | APIC | 0.000664 | 0.000666 | 0.007501 | 0.005028 | 94.5% |
| 32 × 32 × 16 | Filtered FLIP | 0.000773 | 0.000775 | 0.007837 | 0.005274 | 94.2% |

The [pairing operation](pairing.blood) formed 32,243,712 vertical pairs across the static trials. All 499,712 upward cuts were resolved and none clipped. The [observed deposited RMS](results/paired-noise.tsv) differed from the prediction by between −2.90% and +0.71%. The [independent quadrature test](analysis/noise.blood) integrates mirrored quadratic weights over each subcell to check the even variance in every mode.

For each of the 1,536 paired layouts, the local estimate and whole-column estimate both had less centred mean-square error than their counterparts with independent offsets. The whole-column estimate also beat the local estimate within every paired layout. Independent offsets produced the opposite ordering in 1,504 cases. Across configurations the local RMS fell by 34.8% to 38.4% and the whole-column RMS fell by 64.6% to 74.8%. The initial release estimator benefits even though it has no whole-column term.

**A flatter estimate can still have a biased mean.** We checked the mean after seeing the reduction in centred noise. On the local estimator the median absolute error in the plane mean rose from 0.00120 to 0.00132 cells. It fell in only 670 of 1,536 comparisons. Across those entries the signed average went from −0.00011 to +0.00072 cells, giving each plane equal weight. Including the bias squared in the mean-square error still gives a decrease in all 1,536 cases for each estimator. Reproduce these comparisons by joining [original](results/static.tsv) and [paired](results/paired.tsv) rows on the first five columns. Add the square of the corresponding bias to each centred mean square.

The paired estimator retains a contribution from the local height. For the 4 × 32 × 16 APIC layout its RMS is 0.00539 cells, while the deposited part contributes 0.00073. Improving deposition alone would now address the smaller component. The [covariance](NOISE.md#check-against-the-actual-code) still enters the total.

## What happened in still water?

The [original](results/balance.tsv) and [paired](results/paired-balance.tsv) controls use the same seeds. This table keeps the 16 jittered comparisons for each pressure estimate. Each cell shows a median. The change is the median of the 16 within-pair differences. Head error is in cells. Speeds are in mm/s. The first speed and peak speed each refer to the fastest marker. The last row per estimate takes the RMS over all markers.

| Pressure height | Quantity | Original | Paired | Change | Decreases |
| --- | --- | ---: | ---: | ---: | ---: |
| Released local | Initial head RMS error | 0.00839 | 0.00678 | −0.00211 | 16/16 |
| Released local | First speed | 0.197 | 0.092 | −0.100 | 16/16 |
| Released local | Peak speed | 1.678 | 0.989 | −0.773 | 16/16 |
| Released local | Final RMS speed | 0.0520 | 0.0349 | −0.0181 | 16/16 |
| Whole column | Initial head RMS error | 0.01256 | 0.00332 | −0.00926 | 16/16 |
| Whole column | First speed | 0.296 | 0.074 | −0.215 | 16/16 |
| Whole column | Peak speed | 2.231 | 0.926 | −1.342 | 16/16 |
| Whole column | Final RMS speed | 0.0674 | 0.0165 | −0.0467 | 16/16 |

All eight zero-jitter control files matched their originals byte for byte. In the new whole-column runs, all 802,880 column-times had resolved upward cuts and none clipped. That count includes the regular layouts.

Switching between pressure estimates **after fixing the placement** answers a different question. On the paired layouts the whole-column estimate reduced final RMS speed in 16 cases, but peak speed fell in ten and rose in six. Its largest increase in peak speed was 0.101 mm/s. On the original jittered layouts it raised peak speed in all 16. The ranking of pressure methods therefore depends on the initial placement. [All comparisons](results/layout.tsv).

## Check on a moving surface

After the still-water controls we specified one final test of whether the same initialization helps a wave. The pressure rule stays at the released setting. Repeat the [main scan](PLAN.md) at 32 cells for both transfers, $A/h=0.48$ and $0.72$, 192 intervals per period and the three scan seeds. Repeat the four corresponding regular cases as controls. There are 16 additional trajectories of 40 periods. The extra run uses the same analytic initial velocity **evaluated at the new marker positions**. Marker pairs have no special treatment once the simulation starts.

Compare changes in absolute harmonic, half-range and phase error against the fine reference, and in peak speed. Separate both amplitudes and look for differences between transfers. Require exact agreement with the ordinary histories when the jitter is zero. The offsets might remove initial pressure noise yet make no lasting improvement in a moving fluid. These are new variants on existing cases. This follow-up has no independent wave layouts, and it excludes the modified pressure estimates.

### Results after 40 periods

The table compares [paired waves](results/seeding.tsv) with the [original current rule](results/observations.tsv) at matched seeds. Each entry is the median of paired minus original. The counts give the number of decreases. Harmonic change is signed. The next three columns are changes in **absolute error** against the [fine nonlinear reference](results/reference.tsv). Harmonic and half-range use percentage points of the target displacement. Phase uses cycles. Peak marker speed is in units of $A\omega$.

| $A/h$ | Transfer | Δ harmonic | Δ harmonic error | Δ half-range error | Δ phase error | Δ peak speed |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 0.48 | APIC | −0.0015 (2/3) | +0.0015 (1/3) | +0.0036 (1/3) | +0.0017 (0/3) | −0.025 (3/3) |
| 0.48 | Filtered FLIP | +0.72 (1/3) | −0.72 (2/3) | −0.71 (2/3) | +0.0013 (1/3) | +0.034 (1/3) |
| 0.48 | Both | +0.36 (3/6) | −0.36 (3/6) | −0.35 (3/6) | +0.0015 (1/6) | −0.016 (4/6) |
| 0.72 | APIC | −0.02 (2/3) | +0.02 (1/3) | +0.02 (1/3) | +0.0002 (1/3) | −0.006 (2/3) |
| 0.72 | Filtered FLIP | +0.31 (0/3) | −0.31 (3/3) | −0.32 (3/3) | +0.0029 (0/3) | +0.010 (1/3) |
| 0.72 | Both | +0.27 (2/6) | −0.27 (4/6) | −0.27 (4/6) | +0.0018 (1/6) | +0.002 (3/6) |

All four zero-jitter files matched their original histories byte for byte. The 12 jittered comparisons reuse three seeds. Each pooled row combines the same six pairs as the two transfer rows above it.

Amplitude moved closer to the reference in seven of 12 cases. The half-range gave the same direction in each case. Both layouts undershot the reference harmonic in all 12. Phase error rose in ten, by a median of 0.00149 cycles over the whole panel. **No case improved in both amplitude and phase.** The two phase improvements came with an amplitude penalty of 0.49 points (filtered FLIP, seed 15485863 at 0.48) and 0.021 points (APIC, seed 1299709 at 0.72).

The two transfers also differed. APIC peak speed fell in five of six runs, while harmonic error fell in two. For filtered FLIP the counts were two and five. With only three underlying seeds at a single resolution, these differences are descriptive. The analytic reduction concerns a static, deposited depth. Neither it nor the lower speeds in the motionless tank predict a general improvement when markers move.
