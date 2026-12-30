# Does changing the interval change viscous decay?

The [first energy comparison](../../vortex/README.md#how-does-kinetic-energy-relate-to-navierstokes) used a fixed step. The public [full-tank integrator](../../../fluid/enclosed.blood) uses two levels of history only while the interval stays fixed. Measure the consequence of resetting that history, without giving one schedule more steps. A change in step size also changes integration and transfer error. These schedules test the combined behaviour. They do not isolate the reset.

## Flow

Use the Taylor–Green solution in [Lowery and Reynolds, Stanford TF-26, §4.2.3, equations 4-5a–c, p. 43](https://web.stanford.edu/group/tfsa/TF_reports/TF-026_Lowery.pdf#page=70). Rotate our previous test into the horizontal plane. In a box of lengths 1, 1, 1/4, let $X=x+1/2$ and $Y=y$. With $A=\exp(-2\pi^2\nu t)$ use

$$
\boldsymbol u = A\left(\sin(\pi X)\cos(\pi Y),-\cos(\pi X)\sin(\pi Y),0\right).
$$

The paper uses a full periodic wavelength. We use half a wavelength with free-slip walls. The velocity normal to each wall and the normal derivatives of both tangential components vanish. The flow is divergence-free. Pressure per unit mass $A^2(\cos(2\pi X)+\cos(2\pi Y))/4$ cancels the convective acceleration, and the Laplacian of the velocity is $-2\pi^2\boldsymbol u$. Thus the exact spatial mean of half the squared speed is $A^2/4$ and its retained fraction is $\exp(-4\pi^2\nu t)$. Only the initial velocity enters the solver.

## Runs and controls

* Blood 0.0.22 at optimisation level 3. Public serial EnclosedFlow with default pressure controls and eight equal-mass markers per interior cell. Grids have 16 and 32 cells across the unit square, width $h=1/n$. Use a lattice and stratified layouts with jitter 0.72 and seeds 73019 and 99191.
* Kinematic viscosities of 0, 1/1024, 1/256 and 1/128 in square metres per second. Zero is an Euler control. Compare **within** the same viscosity, resolution and layout. No changes to solver parameters based on results.
* Take $8n$ steps to time 2. Fixed uses $d=h/4$. Four other schedules use the same numbers of $d/2$ and $3d/2$ intervals. Use blocks of eight short and eight long steps or alternate every step. Test both initial orders in each. These intervals are exactly representable in binary32. Check time, step count, marker count and each projection interval. Count first-order projections including startup.
* Score after each half second. There are 120 runs and 480 observations. Keep all. Fail on a rejected interval or non-finite measurement. Report primary results at time 2. Do not choose an observation time or a mode after measuring it.

## Measurements

At each current marker compare computed velocity $a$ with analytic velocity $b$. Record relative RMS vector error, relative RMS speed error and the directional contribution. Normalise the three sums by $\sum |b|^2$ before taking square roots. Check the identity

$$
\sum |a-b|^2 = \sum (|a|-|b|)^2 + 2\sum (|a||b|-a\cdot b).
$$

The last term can be large even when the energy agrees. Independently compare the velocity of every interior staggered grid face with the corresponding analytic component. Record mean marker kinetic energy per unit mass, its value relative to the identical starting sample and the exact spatial target. For a check on sampling, also record the mean analytic energy at the same final marker locations.

Report the median marker and grid errors, median retained fraction and median **absolute** energy gap over the three layouts for each grid, viscosity and schedule. For each variable schedule count lower, tied and higher errors relative to Fixed on those 24 matched cases. Count separately for the marker, grid and absolute energy errors. Check whether the signs differ between the two orders and whether cases with less energy error also have less vector error. No significance test, universal convergence claim or estimate of free-surface accuracy follows from these related inputs.
