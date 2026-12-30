# A genuinely three-dimensional check

Follow-up designed after the two-dimensional confirmation, before testing the three-dimensional case. The candidate in [the frozen inputs](../FROZEN.sha256) remains unchanged. This is a numerical verification in a closed cube. We cannot infer turbulent accuracy or agreement with a physical experiment from these short runs.

## Reference

Start with the [Taylor–Green initial condition given in section 8.3 of this NASA-hosted report](https://ntrs.nasa.gov/api/citations/20160001635/downloads/20160001635.pdf#page=47). Only the initial velocity and pressure come from that example. We solve the incompressible Euler equations. Choose unit peak velocity and length scale 1/π. With X = π(x+1/2), Y = πy, Z = πz and τ = πt, the velocity at time zero is

$$
(\sin X\cos Y\cos Z,-\cos X\sin Y\cos Z,0).
$$

Use the reflection planes of this periodic solution to restrict it to [0,π]³ with stationary slip walls. Each velocity component is odd under reflection of its own coordinate and even in the other two. Reflection commutes with inviscid evolution. Normal velocities vanish on the six walls. Vertical velocity develops despite starting at zero.

Compute a short-time reference in double precision using the Euler Fourier recurrence of [Morosi, Pernici and Pizzocchero, equations 2.5 and 3.2](https://arxiv.org/pdf/1203.6865#page=5), with our own initial field and Fourier normalization. Their specific numerical examples use other initial fields. Compare the reference at orders 12, 18 and 24. If necessary, increase the order or shorten the interval **before running Deluge**. Require agreement between the two highest orders better than 10⁻⁷ relative L2 at each sampling grid. Check symmetry, solenoidality, conserved energy, the analytic first acceleration and the second-order enstrophy coefficient. Treat order differences as consistency tests, never as certified error bounds.

## Measurements

Use cubes of width 16, 24, 32 and 48, each with a regular lattice and jittered placements with seeds 67489 and 637201. Use eight markers per cell and dt = h/4. Compare the release against the unchanged linear APIC history method with liquid memory and harmonic velocity extension. Model times are 1/8 and 1/4. Record relative L2 error on all interior velocity faces and separately in the newly generated vertical component. Include the worst pointwise error. Compare vertical motion against the vertical reference norm, not against the total velocity.

The release stores its projected grid before the last particle move. Check both its nominal snapshot and the next projection **against the same target time**. Report both and compare the candidate with the smaller baseline error in each metric. This gives the release an extra projection as a control for sample timing. The candidate uses its nominal snapshot. Neither solver sees any reference after seeding. Record all wins and losses, each resolution and both observation times. These data are a separate challenge for the selected method. They do not enter the original acceptance criteria.
