# Opposite launches

Local diagnostic design, 30 December 2026. The [moving screen](COMPARISONS.md) has already ruled out the four-pass placement. These comparisons explain error sources and cannot reverse that decision.

Use the same six force and amplitude groups at 16 cells, all eight development seeds with the ordinary and four-pass layouts, and one lattice control. Run the same standing mode with positive, negated and zero **initial velocity** on identical particles, with identical forces, timestep schedule, measurement origin and positive normalization. This reverses the launch of the mode. Time advances in all three runs.

Let H be the first marker moment measured from its value at launch in units of nominal amplitude. Form O = (H⁺ − H⁻)/2 and E = (H⁺ + H⁻)/2 at each saved instant. The linear targets are sin(ωt) for O and zero for E. Check the trapezoidal mean square identity

    (MSE(H⁺, sin) + MSE(H⁻, −sin))/2 = MSE(O, sin) + MSE(E, 0).

Report both parts, the zero-launch RMS, the residual RMS of E − H⁰, and the two-launch error after subtracting H⁰ from each trace. Subtracting H⁰ helps when it reduces the even contribution. Also compare the initial-velocity-odd part of the velocity moment −2Dk Σ sin(ky) v_y / (AωN) with cos(ωt). Advection and marker shifts can make this quantity differ from the derivative of the measured position moment. Retain last-period amplitude and phase of O. Check the positive launch against the original wave screen.

Use cumulative RMS through four periods and compare within seed. Show medians by force and amplitude, counts of improvement and exceptions. The odd component can contain nonlinear terms. The even part can include physical nonlinear effects as well as sampling bias. A zero-velocity run need not predict the even component of a moving wave. None of these diagnostics alone identifies a cause.

The sum and difference use the same symmetry idea as [phase inversion in focused-wave experiments](https://doi.org/10.1017/jfm.2018.339). The observables and flow problems differ.
