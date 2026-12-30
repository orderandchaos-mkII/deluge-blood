# How much does the wave reference matter?

[Study overview](../README.md) · [Plan](PLAN.md) · [All pairs](results/pairs.tsv) · [Group results](results/summary.tsv) · [Resolution checks](results/resolution.tsv) · [Reference curves](results/signals.tsv)

**One height ranking changed.** We kept every solver sample fixed and scored the same waves against a second reference that follows the moving surface. This affected one of 48 comparisons of time steps. It left all 36 comparisons of the trial with v1.2.3 unchanged in direction. The combined gravity and surface-tension waves still argue against changing the water preset.

| Median height discrepancy with both forces, % of amplitude | Cases | Linear reference | Nonlinear reference | Lower error, linear | Lower error, nonlinear |
| --- | ---: | ---: | ---: | ---: | ---: |
| Release → trial | 12 | 2.230 → 2.524 | 2.224 → 2.518 | 6 | 6 |
| Release → trial with full-interval correction | 12 | 2.230 → 2.355 | 2.224 → 2.348 | 3 | 3 |
| Release → release with half steps | 16 | 1.842 → 2.287 | 1.839 → 2.282 | 4 | 5 |

The change was in the 24-cell tank at a depth of 12 cells with both forces and seed 42. Errors with the original and halved steps were **2.12217% and 2.12240%** against linear theory, then **2.12422% and 2.12406%** against the nonlinear calculation. The lead is below 0.00024 percentage points in both directions. Treat this one case as sensitive to the target.

| All forces, compared with the original release | Pairs | Height improved, linear | Height improved, nonlinear | Velocity moment improved, either reference |
| --- | ---: | ---: | ---: | ---: |
| Trial | 36 | 19 | 19 | 25 |
| Trial with full-interval position correction | 36 | 18 | 18 | 28 |
| Half steps with the release | 48 | 20 | 21 | 28 |

The first two groups share the same baseline. Some lattice cases recur in the third group. No velocity-moment ranking changed. The [velocity timing issue](../waves/SAMPLING.md) remains. This comparison uses each solver's original time labels and changes only the continuum target.

## The independent calculation

The [reference](surface.blood) extends the [tagged gravity-wave calculation](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.2.3/demos/waves/reference.blood) to arbitrary depth in the tested range, pure capillary waves and combined forces. It imports no Deluge solver code. It assumes an incompressible, inviscid, irrotational fluid with a smooth interface and no motion across the width. It starts from the same prescribed flat surface and potential as the [launches](../METHODS.md#free-surface-challenge). The initial state uses a continuum level. It does not fit a surface to each seed.

Measure length in tank lengths $L$ and time in units of $1/\omega$, where $\omega$ is the linear frequency. The horizontal coordinate is $x\in[0,1]$, the floor is at $z=-d$, and $d=D/L$. Define $G=g/(\omega^2L)$ and $C=\sigma/(\omega^2L^3)$ with $\sigma$ the surface tension divided by density. Let $\eta$ denote elevation and $\psi$ the trace of a harmonic velocity potential $\phi$ at the surface. With $(u,w)=\nabla\phi$ evaluated there, the [free-surface equations of Wilkening and Yu, section 2.1](https://math.berkeley.edu/~wilken/papers/water2.pdf#page=4) give

$$
\eta_\tau=w-u\eta_x,\qquad
\psi_\tau=w\eta_\tau-\frac{u^2+w^2}{2}-G\eta+
C\frac{\eta_{xx}}{(1+\eta_x^2)^{3/2}}.
$$

A spatially constant addition to the potential does not affect the velocity. This initial-value calculation leaves that constant free. For signed amplitude $a=\pm 0.005$ use $\eta(x,0)=0$ and $\psi(x,0)=aQ\cos(\pi x)$ with $Q=1/[\pi\tanh(\pi d)]$. In particular $G+C\pi^2=Q$. This yields initial vertical velocity $a\cos(\pi x)$ at the surface including when gravity vanishes.

At each Runge–Kutta stage, match the trace at cosine midpoint nodes using the [potential expansion in Wilkening and Vasan, equations 2.5–2.6](https://math.berkeley.edu/~wilken/papers/afm_dno.pdf#page=6). Use modes $\cos(m\pi x)\cosh(m\pi(z+d))$ with column scaling to limit growth and partial pivoting in the linear solve. The normal derivative vanishes at the side walls and floor. Differentiate the cosine representation of elevation for slope and curvature. No periodic return to the initial state is imposed.

For the positive launch the reference signals are

$$
H(\tau)=\frac{2}{|a|}\int_0^1 \eta(x,\tau)\cos(\pi x)\,dx,\qquad
V(\tau)=\frac{dH}{d\tau}.
$$

These are also the continuum limits of the measured volume moments under uniform sampling. Integrating the cosine through the depth gives the height moment. Differentiating the cosine along fluid trajectories gives the velocity moment. The code obtains the time derivative directly from the surface equation. Reflection about $x=1/2$ reverses both signals for the negative launch. A separate integration checks this symmetry. The analytic state at rest remains flat in both references.

## Accuracy checks and scope

The [solver for the reference](solve.blood) checks each measurement clock and integrates in double precision over the actual interval ending at sample 64. We used classical fourth-order Runge–Kutta. The table reports the largest absolute change over all samples, forces and geometries. Both signals are dimensionless.

| Change | Height below | Velocity moment below |
| --- | ---: | ---: |
| 12 → 20 nodes at 2,048 steps | 1.45 × 10⁻¹⁵ | 2.23 × 10⁻¹⁵ |
| 20 → 28 nodes at 2,048 steps | 1.23 × 10⁻¹⁵ | 2.00 × 10⁻¹⁵ |
| 512 → 1,024 steps at 28 nodes | 1.12 × 10⁻⁹ | 8.56 × 10⁻¹⁰ |
| 1,024 → 2,048 steps at 28 nodes | 7.00 × 10⁻¹¹ | 5.34 × 10⁻¹¹ |
| Sign reversal at the finest setting | 1.00 × 10⁻¹⁵ | 1.56 × 10⁻¹⁵ |

As a separate diagnostic, evaluate the dimensionless energy per unit width

$$
E = \int_0^1\left[
\frac{\psi\eta_\tau+G\eta^2}{2}
+C\left(\sqrt{1+\eta_x^2}-1\right)\right] dx,\qquad
E(0)=Qa^2/4.
$$

At all fine checkpoints and both signs the relative energy change was below 2.55 × 10⁻¹⁴. Absolute mean elevation stayed below 2.89 × 10⁻¹⁸ tank lengths. These are diagnostics of the reference calculation alone. Agreement under refinement cannot exclude a common modelling or implementation error. The [unit tests](reference_tests.blood) also check a known velocity potential on a curved interface, stationary curvature, the flat launch and the limit of vanishing amplitude.

The [comparison code](measure.blood) checked 408 original linear scores from 204 signed pairs of launches before comparing the new values. Maximum RMS changes in the targets were 0.01959% of amplitude for height and 0.02001% of normalized speed for the velocity moment, rounded upwards. For RMS error, the change in each score is bounded by the RMS change in its target. Thus if a pair differs by more than twice that change, its ranking must persist. We allowed 2 × 10⁻¹² extra for rounding. The [margin test](table.blood) alone protects 87 of 120 height rankings and 104 of 120 velocity rankings. The remaining cases require the actual calculation. These are bounds relative to the two computed targets.

This is a sensitivity check designed after the main experiments. It does not provide measurements from a real tank or establish behaviour for steep waves, contact-line dynamics or breaking surfaces. The comparison covers the first mode over one nominal linear period. It leaves the original full-field velocity score unchanged.

## A check on a different harmonic

After comparing the targets, we added a separate test of nonlinear mode generation. A nonlinear calculation could follow the linear first mode well and still get this term wrong. The first correction to the Dirichlet–Neumann operator in [Wilkening and Vasan, page 5](https://math.berkeley.edu/~wilken/papers/afm_dno.pdf#page=5) gives an analytic check independent of the collocation solve.

Set $k=\pi$ and $\lambda_m=mk\tanh(mkd)$. The flat operator $G_0$ multiplies harmonic $m$ by $\lambda_m$. Its first correction is $G_1(\eta)\psi=-\partial_x(\eta\partial_x\psi)-G_0(\eta G_0\psi)$. Use the first-order coefficients $\eta_1=\sin\tau$ and $\psi_1=Q\cos\tau$ of $a\cos(kx)$. Let $H_2$ and $P_2$ be the coefficients of $a^2\cos(2kx)$ in the elevation and potential trace. Collecting second-order terms in the boundary equations gives

$
\begin{aligned}
H_2' &= \lambda_2 P_2 + (k^2Q-\lambda_2/2)\sin\tau\cos\tau,\\
P_2' &= -(G+4Ck^2)H_2 + (1+k^2Q^2)\cos^2\tau/4.
\end{aligned}
$

The curvature denominator contributes only at cubic and higher orders. With $\Omega^2=\lambda_2(G+4Ck^2)$, $B=\lambda_2(1+k^2Q^2)/8$ and $F=k^2Q-\lambda_2/2$, this gives $H_2''+\Omega^2 H_2=B+(B+F)\cos(2\tau)$. Both starting values are zero. Away from $\Omega=2$ the solution is

$
H_2=\frac{B}{\Omega^2}(1-\cos(\Omega\tau))+
\frac{B+F}{\Omega^2-4}(\cos(2\tau)-\cos(\Omega\tau)).
$

None of these cases is at that resonance. Reflection with opposite launch leaves the second harmonic unchanged. Thus the next smooth term after division by $a^2$ is of order $a^2$. We expect the error in this coefficient to fall by about a factor of four on halving a sufficiently small amplitude.

The [diagnostic](harmonic.blood) uses 12 nodes and 1,024 steps, with a second run at 2,048 steps for the smaller launch. Over 64 samples of one linear period, the [maximum errors](results/harmonic.tsv) at amplitudes 0.0005 and 0.001 had ratios between 0.25002 and 0.25024. The smaller launch gave absolute errors below 0.000035 in the scaled coefficient. These are checks of the reference implementation and its nonlinear terms. The regression tolerances were chosen after the first run. This is a change in amplitude, separate from the preceding changes in time step and spatial resolution.

## Repeat the check

From the repository root or the extracted research packet, choose a new directory. The main [saved report check](../REPRODUCE.md#check-the-saved-results) also runs this calculation.

~~~sh
sh research/vortex/nonlinear/report.sh nonlinear-output
~~~

The command checks the [input fingerprints](PLAN.sha256), decompresses and verifies three observation files, builds the Blood programs, runs guarded tests and regenerates all five tables. It compares them with the saved results byte for byte. The code needs Blood 0.0.22 and its native tools. No third-party numerical packages or network access are required.
