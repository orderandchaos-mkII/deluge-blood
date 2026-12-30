# What happened after the first step?

[Main study](../README.md) · [First face velocity](README.md) · [Plan before this run](MOTION.md) · [Measurements](results/crossings.tsv) · [Reproduction](../REPRODUCE.md#first-crossing)

**The striking initial error in the weak water wave told us very little about its later motion.** The short capillary wave was a different case. About half of the imposed displacement remained at a time when linear theory put that wave very close to level.

This check follows two examples from the first-step study. We chose them after seeing the original results. We specified the launch conditions, observables and integration window [before continuing the trajectories](MOTION.md). We made no changes to the solver, preset or curvature filter.

![Water nearly reaches its expected flat crossing. The fifth capillary mode retains half its displacement.](results/crossing.svg)

## The weak water wave

For a 48-cell tank at 24½ cells of water, displace the surface by $h/32$ in mode 1 and start from rest. On the regular lattice the signed first **grid face** velocity changed from 8.97% to 99.83% of the reference when both pressure tolerances were tightened. Over the following 796 steps, including that first one, the **particle displacement** RMS error was 0.0492% of the nominal amplitude with the preset tolerances and 0.0473% with the tighter pair. The corresponding velocity RMS errors were 0.1702% and 0.1685% of the reference velocity scale. This is a small difference over 22.38 ms.

| Layout | Initial face response, preset / tight | Displacement RMS error, preset / tight | Velocity RMS error, preset / tight |
| --- | ---: | ---: | ---: |
| Regular lattice | 8.97 / 99.83 | 0.0492 / 0.0473 | 0.1702 / 0.1685 |
| Water seed 42 | 92.83 / 110.17 | 3.0054 / 3.0051 | 3.6969 / 3.6958 |
| Seed 29312923 | 100.97 / 116.15 | 3.9352 / 3.9330 | 4.2790 / 4.2754 |
| Fresh seed 67390871 | 90.23 / 108.42 | 2.6696 / 2.6618 | 2.8655 / 2.8561 |
| Fresh seed 76400291 | 95.03 / 112.96 | 2.5449 / 2.5437 | 2.6272 / 2.6259 |

All entries are percentages. The physical reference in the first column is 100%. The ideal errors in the last two columns are zero. The pressure settings are [the same as in the tolerance study](README.md#one-very-weak-wave). We included seed 29312923 because its first-face error increased the most in that experiment. The two fresh seeds had no role in the earlier choices.

The [paired changes](results/motion-pairs.tsv) in the initial response favoured the tighter solve in two cases and the preset tolerances in three. The tighter solve was closer in both integrated errors on all five pairs. No reduction exceeded **0.010 percentage point** of its reference scale. These small changes differ in magnitude from the effect of changing marker layout. The observation window is short and the sample sizes are too small to establish a general advantage.

In particular, a grid-plane projection at one instant measures a different quantity from a moment of the whole particle distribution. For the regular water case, the signed particle velocity moment at step one was about 169% of its reference with the default tolerances even though the face result was 8.97%. To check this, take the step-one velocity half difference for trajectories 0 and 1 and divide by $-\sin(\omega t)$. The leading response can also be small in absolute units. Inferring a wave frequency by treating the initial face ratio as a constant multiplier of the restoring force would be unjustified here.

## The short capillary wave

In the 32-cell tank with 16 cells of liquid we used mode 5, no gravity or viscosity and the tight pressure settings. The regular lattice had given a [46.22% pressure jump](../impulse/README.md) and a 44.47% initial face response. The surface displacement was again $h/32$. Here 57 steps end 2.945 ms after release.

The **0.67%** below comes from applying [equation 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf) to this tank. At the [recorded sample time](results/crossings.tsv), $t=0.00294458606$ s and $\omega=531.184579$ rad/s give $100\cos(\omega t)=0.66776$. The sample falls just before the theoretical zero crossing.

| At the last sampled time | Linear reference | Regular lattice | Water seed 42 placement |
| --- | ---: | ---: | ---: |
| Signed displacement as % of $A$ | 0.67 | 50.58 | 50.43 |
| Signed velocity moment as % of $A\omega$ | −100.00 | −55.47 | −55.78 |

The initial particle estimates were 99.75% and 99.82% of $A$ respectively. The RMS displacement errors over the interval were **24.31%** and **24.27%**. The RMS velocity errors were **35.62%** and **35.47%**. A loss of short-wave response therefore shows up well beyond the pressure measurement in these two trajectories. It remains possible for advection, the changing pressure domain, position corrections and transfer to contribute. This test cannot attribute the entire error to the initial curvature estimate.

Only the 32-cell capillary example and the 48-cell water example were followed. They differ in resolution, forcing, depth and wavelength. This is a check on the interpretation of the original measurements. It cannot measure the error in a rendered scene, establish full-period damping or supply a general correction.

## From a signed launch to a wave measurement

For each case we ran the positive displacement, the negative displacement and the undisturbed sample. The first update uses [the same code](probe.blood) as the one-step study. The [trajectory client](motion.blood) then continues the identical solver instance. We kept the original fixed step. At every step the client checks the speed bound, time, particle count and volume. It does not warm up the liquid or remove velocities. Both pressure settings retain gravity, viscosity, surface tension and a 60-iteration cap for water.

We measure the particles at steps 0 and 1 and at the nearest integer step to each of 32 subdivisions of the run. The last step is nearest to a quarter of the inviscid linear period. That reference is a zero crossing for a freely oscillating wave released from a crest. We use the actual final time in the calculation, allowing for rounding to the nearest step.

The finite-depth reference follows from [J. W. M. Bush, MIT 18.357, *Water Waves*](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/resources/mit18_357f10_lecture19/), [equations 19.2 to 19.4](https://ocw.mit.edu/courses/18-357-interfacial-phenomena-fall-2010/229785489c81648500f89044a97c0e51_MIT18_357F10_Lecture19.pdf). We write $\sigma$ for surface tension divided by density, so $\omega^2=(gk+\sigma k^3)\tanh(kD)$ with water depth $D$ and wavenumber $k$. For each launch measure the two normalized quantities

$$
H=\frac{2D}{AN}\sum_p \cos(k y_p),\qquad
U=-\frac{2Dk}{A\omega N}\sum_p v_{y,p}\sin(k y_p).
$$

For a surface $D+\eta\cos(ky)$, integration over a uniform volume gives $H=\eta/A$. The velocity moment follows by differentiating the cosine for particles moving with their velocities. A finite marker set samples this integral with error. In the discrete solver position corrections and the advection rule can also make the actual position change differ from the measured particle velocity. We therefore check both quantities.

Define $H_o=(H_+-H_-)/2$ and $U_o=(U_+-U_-)/2$. The reference for the odd quantities is $(\cos(\omega t),-\sin(\omega t))$. We do not rescale the observed starting height. Squared errors use the trapezoidal rule with the true sample spacings, then we divide by elapsed time and take the square root. The [independent reduction](../analysis/motion.blood) also computes the RMS of $(H_++H_-)/2-H_0$, a measure of how the common height response differs from the undisturbed trajectory.

## Files

* [The raw table](results/motion.tsv.gz) contains 36 trajectories of 34 samples each. `id` identifies a signed launch. `first_face` is that launch's signed, normalized initial grid response, repeated for identification, and `height` and `velocity` are the two particle moments. `iterations` is cumulative. `peak`, `max_iterations` and `residual` take running maxima over completed steps. The peak particle speed and the residual are in m/s.
* [The twelve comparisons](results/crossings.tsv) pair the signs and the unperturbed sample. `gain` is the odd first face response. `height_initial`, `height_end` and `velocity_end` refer to the odd moments. `height_goal` and `velocity_goal` are the reference at the last actual time. `background_rms` is the common-response diagnostic above. The speed, iteration and residual maxima include all three runs in a comparison.
* [The five paired decisions](results/motion-pairs.tsv) compare the absolute first-face error and both integrated RMS errors after tightening the pressure tolerances. Each entry compares the same grid, geometry, sample and timestep.
* See [reproduction commands](../REPRODUCE.md#first-crossing) and the [SHA-256 of the uncompressed traces](results/MOTION.sha256).
