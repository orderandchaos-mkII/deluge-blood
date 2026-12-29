# How much noise comes from counting through the full water depth?

After the [whole-column trial](COLUMN.md) raised peak speeds in all 16 jittered still-water cases, we designed a static test on 2026-12-29. It asks whether the added column estimate is noisy **before any liquid moves**. It makes no change to the operator or to the long-run protocol.

## Prediction and comparisons

The volume estimate sums marker contributions from every layer. Independent placement errors of equal variance in different layers would add in variance, even on a perfectly flat surface. We expect the root mean square (RMS) error in the smoothed contribution from deposited depths to grow as the square root of the number of layers at fixed horizontal resolution. The correction also retains a contribution from the local height estimate. Its correlation with the deposited estimate has to be measured.

Fix the [release seeding procedure](../../fluid/solver.blood) and use 128 further seeds $125000003+104729i$, $0\le i<128$. Repeat the same seeds across layouts and both transfer settings. Use one unforced, initially stationary column build from the first step with gravity. Read out the depths from the initial particle positions, before the pressure solve can affect them. In grid cells use these dimensions.

| Width | Length | Depth | Purpose |
| ---: | ---: | ---: | --- |
| 4 | 32 | 8, 16, 24 | Depth dependence at fixed horizontal resolution |
| 6 | 48 | 24 | Finer channel |
| 16 | 16 | 8 | Coarse square tank |
| 32 | 32 | 16 | Fine square tank |

Compare the predicted and measured RMS of the smoothed deposited contribution alone. Also report the centred RMS of the local estimate and of the final modified pressure height, the contribution from the retained local estimate, the covariance, coverage and clipping. Check the mean-square identity. Retain each configuration and both signs of any change. This is a study of input noise. It cannot predict a speed, wave amplitude or accumulated drift.

## Calculation

The following prediction is our derivation for this operator. It uses the within-stratum variance rule in [Pharr, Jakob and Humphreys, *Physically Based Rendering*, 4th ed., section 2.2.1](https://pbr-book.org/4ed/Monte_Carlo_Integration/Improving_Efficiency). It assumes independent uniform offsets **within** each fixed subcell. It does not treat the variation of the subcell centres themselves as noise. The actual [marker generator](../../fluid/solver.blood) uses a deterministic sequence and finite precision. Agreement with the model must be checked empirically.

Measure all distances in cells. Let the horizontal rectangle have $M=w n$ centres and depth $d$. In either horizontal direction, a particle in a full cell has local coordinate

$$
u = \mu+\xi,\qquad \mu=\pm\frac14,\qquad
\xi\sim U[-a,a],\quad a=0.49(0.72)/2.
$$

There are eight particles per three-dimensional cell and two for each combination of horizontal signs. The quadratic deposition stencil reaches the centre and its two neighbours. Its left and right weights are $(1/2-u)^2/2$ and $(1/2+u)^2/2$ respectively. All weights sum to one.

For a direction with $N$ cells let $q=m\pi/N$ and $t=q(j+1/2)$ at centre $j$. Use a discrete cosine basis with **mean square one**, namely the constant 1 at $m=0$ and $\sqrt{2}\cos t$ for $1\le m<N$. Reflection duplicates the end value at the first exterior centre. The weighted value of a nonconstant basis function on the stencil is therefore

$$
F=\sqrt{2}\big[\cos t\,\{1-(1-\cos q)(1/4+u^2)\}
-\sin t\,\sin q\,u\big].
$$

Write $R_q$ for the spatial and sign average of $(\mathbb E_\xi F)^2$ and $V_q$ for the corresponding average of $\mathrm{Var}_\xi F$. At a fixed sign $\mathrm{Var}(u)=a^2/3$ and $\mathrm{Var}(u^2)=a^2/12+4a^4/45$. The mixed terms cancel on averaging. With $b=1-\cos q$ this gives

$$
R_q=\left[1-b\left(\frac{5}{16}+\frac{a^2}{3}\right)\right]^2+
\frac{\sin^2 q}{16},\qquad
V_q=b^2\left(\frac{a^2}{12}+\frac{4a^4}{45}\right)+
\sin^2 q\,\frac{a^2}{3}.
$$

These expressions also give $R_0=1,V_0=0$. The mean deposited field is constant by reflection and the paired signs. Each coefficient of $B$ is the sum of $8Md$ particle contributions, each scaled by $1/(8M)$. The two horizontal offsets are independent in this model. For each pair of modes $(p,q)$,

$$
\mathrm{Var}(\widehat B_{pq}) =
\frac{d}{8M} \left[V_p R_q + R_p V_q + V_p V_q\right].
$$

Finally let $s_{pq}=\tfrac12+\tfrac14(\cos p+\cos q)$ be the eigenvalue of $S$. The deposited part of the new depth is $F_B=S^{16}[B+(1+8C)(I-S)B]$ with [the same $C$ as the trial](COLUMN.md). By orthogonality its expected mean-square deviation from the flat depth is

$$
\sigma_B^2=\sum_{p,q}
s_{pq}^{32} [1+(1+8C)(1-s_{pq})]^2\,
\mathrm{Var}(\widehat B_{pq}).
$$

No independence between different modes is needed. The zero coefficient contributes exactly zero variance. At fixed $w,n,C$ the expression is proportional to $d$, even though the true surface is flat for every depth.

## Check against the actual code

The [driver](static.blood) makes a single step so it can read the [saved fields](noise.blood) of the initial pressure assembly. It uses the same integration interval as the half-depth channel. Only the inputs to the **first** pressure solve enter the measurements. The post-step marker positions play no part.

The unchanged local field is $z$. The retained part is $R_z=(I-S^{16})z$. Before centring and clipping the new field is $F_B+R_z$. The static probe recovers $F_B$ by adding $S^{16}z$ back to the stored correction. Taking the mean over each plane separately, let $b=F_B-d$ and let $z'$ denote the modified pressure depth after subtracting its own mean. If every cut is resolved and none clips then

$$
\langle (z')^2\rangle =
\langle b^2\rangle+\langle R_z^2\rangle+2\langle b R_z\rangle .
$$

The two inputs use the same particles. Dropping the covariance would silently treat them as uncorrelated. We check both this relation and the largest pointwise discrepancy $|z'-b-R_z|$ after single-precision rounding. Bias in the mean level is recorded separately.

The [calculation](analysis/noise.blood) averages squared quantities over the 128 planes **before** taking the square root. The table compares $\sqrt{\mathbb E\langle b^2\rangle}$ to $\sigma_B$. Its sign count uses within-layout differences between the local and final centred mean-square errors. The deterministic seed sequence gives a check on the scale of a model under one placement algorithm. It supplies no sampling distribution for a different algorithm.

## Results

Each row covers 128 layouts with the same seeds reused across rows. All RMS values are in cell widths. The two middle columns compare the formula with the isolated, smoothed contribution of deposited volume. The next two columns compare the whole surface before and after the change. The final column counts layouts with higher centred error.

| Width × length × depth | Transfer | Predicted | Measured | Local | Modified | Higher |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 4 × 32 × 8 | APIC | 0.00951 | 0.00957 | 0.01318 | 0.01555 | 118 |
| 4 × 32 × 8 | Filtered FLIP | 0.01067 | 0.01076 | 0.01371 | 0.01685 | 120 |
| 4 × 32 × 16 | APIC | 0.01344 | 0.01319 | 0.01333 | 0.01823 | 127 |
| 4 × 32 × 16 | Filtered FLIP | 0.01510 | 0.01485 | 0.01387 | 0.01996 | 127 |
| 4 × 32 × 24 | APIC | 0.01646 | 0.01597 | 0.01363 | 0.02036 | 127 |
| 4 × 32 × 24 | Filtered FLIP | 0.01849 | 0.01799 | 0.01420 | 0.02242 | 128 |
| 6 × 48 × 24 | APIC | 0.01603 | 0.01603 | 0.01274 | 0.01991 | 128 |
| 6 × 48 × 24 | Filtered FLIP | 0.01787 | 0.01787 | 0.01323 | 0.02179 | 128 |
| 16 × 16 × 8 | APIC | 0.00887 | 0.00870 | 0.01247 | 0.01452 | 119 |
| 16 × 16 × 8 | Filtered FLIP | 0.00990 | 0.00971 | 0.01294 | 0.01563 | 126 |
| 32 × 32 × 16 | APIC | 0.01198 | 0.01200 | 0.01218 | 0.01665 | 128 |
| 32 × 32 × 16 | Filtered FLIP | 0.01339 | 0.01341 | 0.01263 | 0.01810 | 128 |

Measured RMS of the deposited contribution differed from the prediction by −2.98% to +0.76%. In the narrow 32-cell channel, tripling depth increased this RMS by factors of 1.67 for both transfers. The model predicts $\sqrt{3}\approx1.73$. The RMS of the local surface alone changed by less than 4% there. The measured covariance was positive in all 12 groups.

All 499,712 upward cuts were resolved. None clipped. The largest pointwise discrepancy was below $3.31\times10^{-8}$ cells. The largest group mean-square discrepancy was below $1.62\times10^{-11}$ cells squared. An independent numerical check integrated each one-dimensional stencil at three Gauss–Legendre points in each stratum. That rule integrates polynomials through degree five exactly, sufficient for the square of a quadratic. Summing the resulting tensor products reproduced the predicted RMS values in the [summary](results/noise.tsv).

This is a counterexample to the idea that preserving the total deposited volume suffices for a quiet pressure boundary. The [individual measurements](results/static.tsv) have a flat underlying surface and the same total volume in every paired comparison. The new estimate raised centred error in 1,504 of the 1,536 comparisons. A depth-integrated estimate should first be tested for its response to subcell placement in a motionless liquid. A correction that vanishes for a sampled equilibrium is one way to approach that requirement.

The [paired-offset experiment](PAIRS.md) changes the dependence between markers in a vertical pair. It uses the same seeds and reuses these static results as controls. Its prediction and measurements apply to the modified initialization.
