# Predicting the pressure at the first crest

[Study](../README.md) · [Original design](PLAN.md) · [Scale controls](SCALES.md) · [New mode design](SYMBOL.md) · [Prediction code](../analysis/linear.blood) · [Measurement code](main.blood)

The question here is how much of the restoring pressure Deluge applies **on the first step**. A weak first impulse is one possible source of phase lag in a standing wave. Subsequent damping, advection, particle shifts, transfer and a changing pressure domain require their own analysis.

We obtained a concrete prediction for the sampled, aligned interface. For mode 5 on 32 cells the pressure jump due to the linear potential displacement should be **46.236%** of the continuum value. We measured **46.232%** and **46.221%** for displacements of 1/64 and 1/32 cell. The top face acceleration at 1/32 cell was 44.467% of the continuum value, against a prediction of 44.479%. The discrepancy between prediction and measurement is small. The loss relative to the physical target is large.

![Measured pressure jump as a fraction of the small-wave target](../results/impulse.svg)

## What was known first

The [original pairs](PLAN.md) cover modes 1 and 2. After examining them we tested the two wider curvature estimates separately. We then derived the response below. We saved the [predictions](../results/predictions.tsv) **before** running modes 3 and 5. The [local record](../RECORD.md) has no external timestamp. We cannot claim an independent replication.

We use two results from Bush, *Interfacial Phenomena*. We linearize the [pressure jump across a curved surface, equation 5.17](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/b7bb0b648454d24f99424cc25156e7d3_MIT18_357F10_Lecture5.pdf#page=4), and use the [finite-depth dispersion relation, equation 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf). The [earlier pressure analysis](../../../docs/ACCURACY.md#pressure-on-the-staggered-grid) and [tests of a prescribed boundary value](../../../fluid/height_response_tests.blood) already give the discrete normal derivative. The [surface filter](../../../docs/FREE_SURFACE.md#curvature) uses [Jackson weights, Weiße et al., equation 71](https://arxiv.org/pdf/cond-mat/0504627#page=9). The calculation connecting the marker displacement to these operations is specific to this implementation. We make no priority claim.

## Physical and discrete targets

Take an inviscid liquid of depth $D=L/2$, length $L=10$ mm and width $L/4$. Set gravity and the initial velocity to zero. The surface displacement is $A\cos(ky)$ to first order, with $k=j\pi/L$ and mode number $j$. Write $s=\gamma/\rho$ for surface tension divided by density, $h$ for a grid spacing, $q=kh$ and $M=D/h$. At the crest the pressure jump per density and the downward acceleration have amplitudes

$$
P_* = s k^2 A,\qquad a_* = s k^3 A\tanh(kD).
$$

Deluge stores the jump in velocity units $P_*\,\Delta t/h$. The face observable is the downward velocity divided by $a_*\Delta t$. For each sign we project onto the cell-centre cosine with coefficient $2/N$ for $N$ surface rows. We report half the difference of the two signs, both normalized using positive $A$. The raw rows include the corresponding half sums. This removes sign-independent offsets and even powers of displacement. Cubic terms in the response can still give quadratic errors in the gain.

The [flat control](grid.blood) assembles the grid at rest with the curvature force off, then supplies a known jump and solves the pressure system. The pressure amplitude $p_i$ in successive wet layers obeys

$$
p_{i+1}-(2+4\sin^2(q/2))p_i+p_{i-1}=0,\quad p_{-1}=p_0,\quad p_M+p_{M-1}=2J.
$$

$J$ is the prescribed value. The reflecting bottom gives $p_i\propto\cosh((i+1/2)\alpha)$ with $\alpha=2\operatorname{asinh}(\sin(q/2))$. The ratio between the discrete and continuum surface derivatives is

$$
R_g=\frac{2\tanh(\alpha/2)\tanh(M\alpha)}{q\tanh(Mq)}.
$$

We checked the expression by eliminating the tridiagonal rows in double precision. For unit $J$ the first diagonal is $1+\lambda$, the interior diagonals $2+\lambda$ and the last $3+\lambda$, with $\lambda=2-2\cos q$, off-diagonals $-1$ and final right hand side 2. The two evaluations agreed within $5\times10^{-14}$ in the dimensionless derivative. The 56 distinct prescribed cases agreed with the discrete prediction to within $6\times10^{-7}$ in relative face velocity. This tests the pressure operator against its own discrete target. The difference between $R_g$ and 1 remains a source of physical error.

## From displaced markers to a sampled interface

For the remaining runs we call `Solver.step` with no prescribed pressure. Use the ordinary regular lattice with two samples along each axis of every wet cell. For this derivation measure $y,z$ in **cells** from the wall and bottom. Write $\epsilon=A/h$. The two maps have first-order displacements

$$
\delta y=-\epsilon U(z)\sin(qy),\qquad
\delta z=\epsilon W(z)\cos(qy).
$$

| Map | $U(z)$ | $W(z)$ |
| --- | --- | --- |
| Potential | $\cosh(qz)/\sinh(qM)$ | $\sinh(qz)/\sinh(qM)$ |
| Columns | $1/(qM)$ | $z/M$ |

The potential map uses the linear displacement directly. Its divergence vanishes to first order. The column implementation solves $y=Y+\epsilon\sin(qY)/(qM)$ and sets $Z=z(1+\epsilon\cos(qY)/M)$. The horizontal compression and vertical stretch cancel in the determinant. It gives the specified cosine exactly for the continuous surface before finite sampling and rounding.

The raw volume deposit is trilinear. For the markers within a horizontal tent the four offsets are $\pm1/4,\pm3/4$. Differentiating the tent with respect to marker position and summing the horizontal displacements gives $H=\sin(q/4)+\sin(3q/4)$. The corresponding ordinary weighted cosine sum is $V=3\cos(q/4)/4+\cos(3q/4)/4$.

For each pressure level $i$ let $w_i(z)$ be the unit tent centred at $i+1/2$, folding the missing bottom weight into the lowest cell. The unperturbed profile and its cosine variation per unit displacement are

$$
C_i=\tfrac12\sum_z w_i(z),\qquad
B_i=\tfrac12\sum_z\left[H U(z)w_i(z)+V W(z)w_i'(z)\right].
$$

The heights are $z=1/4,3/4,\ldots,M-1/4$. There is no transverse variation. The factor $1/2$ is the volume per marker after summing over the two horizontal directions. The half-cell stratum centres lie away from the knots of each tent.

## A small bias that survives the local filter

Apply the release's two sixth-order binomial passes vertically, equivalent to the normalized binomial coefficients of order 12. Call the resulting profiles $\bar C,\bar B$. The tangential factor is $T=\cos^{12}(q/2)$. At $i=M-1$ the magnitude of the unperturbed fourth-order vertical difference is

$$
G=\frac{8(\bar C_{i-1}-\bar C_{i+1})-\bar C_{i-2}+\bar C_{i+2}}{12}.
$$

The normalized surface slope depends on $T\bar B_i/G$. The applied displacement and the derivative of the sampled profile need not agree.

Consider the long-wave limit with the first variation taken at zero displacement first. Locally, the last wet and first dry levels have unperturbed values $7/8$ and $1/8$, with 1 below and 0 above. Their vertical displacement derivatives are both $1/2$, with zero elsewhere. Thus

$$
\bar B_i=\frac{\binom{12}{6}+\binom{12}{5}}{2\cdot 2^{12}}
=\frac{429}{2048},\qquad G=\frac{20735}{98304},\qquad
\frac{\bar B_i}{G}=\frac{144}{145}.
$$

The [exact-fraction test](../analysis/linear.blood) computes the convolution and slope separately. This factor applies to the **local** estimate, for this grid alignment, in real arithmetic. The full solver blends additional estimates. Holding a finite physical amplitude fixed during refinement also changes the marker support and pressure rows. The fraction is neither a universal calibration factor nor a convergence result.

## Combining the scales and graph

For each additional radius $r=3,7$ apply the two box passes to the current profiles with even wall reflection. Multiply $T$ by

$$
\left(\frac{\sin((2r+1)q/2)}{(2r+1)\sin(q/2)}\right)^2.
$$

Compute $T\bar B_i/G$ at each scale. On the planes tested the confidence factors are saturated wherever the wider estimates contribute. With $n=L/h$ and $t=\min(1,\max(0,n/16-2))$, blend the local value towards the radius-three value by $w=t^2(3-2t)/2$. Then blend that result towards the cumulative radius-seven value by $3w/14$. Call the result $R$. See the [actual scale selection](../../../fluid/curvature_scale.blood) for its dependence on the shape and extent of a more general patch.

The two tangential fourth-order derivatives give a factor $[(8\sin q-\sin 2q)/(6q)]^2$ relative to the continuum second derivative. At first order the normal is vertical at rest. Curvature transport to the estimated surface enters at higher order. The velocity predictor is zero at launch. The planar [graph operator](../../../fluid/curvature.blood) has $X=1-(8/7)\sin^2(q/2)$. Its normalized cosine response is

$$
F(X)=\left[1+\frac{133}{24}(1-X)\right]
\frac{1+\sum_{m=1}^{47} b_m\cos(m\arccos X)}
     {1+\sum_{m=1}^{47} b_m}.
$$

With $u_l=\sin(\pi l/49)$, use $b_m=(4/49)\operatorname{sinc}(2\pi m/17)\sum_{l=1}^{48-m} u_l u_{l+m}$ and $\operatorname{sinc}(x)=\sin(x)/x$. We evaluate this directly using the half-sine autocorrelation as in the [existing polynomial test](../../../fluid/curvature_tests.blood). The production code uses a graph recurrence.

The predicted jump ratio and face acceleration ratio are

$$
R_J=R F(X)\left(\frac{8\sin q-\sin(2q)}{6q}\right)^2,\qquad
R_a=R_g R_J.
$$

A change in the cut location multiplies a first-order pressure jump, so its effect on $R_a$ disappears in the linear limit. Velocities gathered onto markers are a separate observable.

## What the tests establish

* **Smoothing.** At $A/h=1/32$, mode 1, potential map and 48 cells, the local jump was 99.31% of the ideal, the first wider blend gave 98.66% and both gave 97.80%. The comparison at 32 cells was 99.28% in all three builds. [All scale comparisons](../results/scales.tsv) include the larger displacements and mode 2.
* **Additional modes.** The [predictions](../results/predictions.tsv) come from the equations alone. In the [additional tests](../results/extra-modes.tsv), the largest absolute jump and face discrepancies were below 0.00015701 and 0.00011943 respectively in units of the respective continuum targets, within the [0.005 limits](SYMBOL.md). Those limits test the prediction of the code. They do not say how large a physical error is acceptable.
* **Scope.** All tests use regular lattice particles, smooth single modes and a stationary aligned interface at the expansion point. Finite steps, roundoff and the two finite-amplitude maps can affect the measured values. The [public client](../public/README.md) separately measures the initial face velocity at two waterlines with stratified markers. Neighbouring sheets, contacts and multiple periods still require other tests. See [Han, Evrard and Desjardins](https://arxiv.org/abs/2304.08643) for a separate study of curvature accuracy using volume fractions, including the distinction between exact and advected inputs.
