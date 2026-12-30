# Does extrapolating the position alone damp a standing wave?

This is a follow-up to the [nine-way comparison](../PLAN.md). We have seen its outcomes. In particular the sine component of the signed height difference went down in all 12 combined-force comparisons when adding the two-level position update to the drift-first step. We have not run the [new depths and clocks](cases). Freeze the following test before doing so.

## A prediction with no fitted coefficients

Let q be normalized height and u its derivative with respect to phase. Model the first linear mode with q′ = u, u′ = −q, q(0) = 0, u(0) = 1. Take a = ω Δt at the actual frequency and step. A first position update followed by a full velocity update gives

    q[n+1] = q[n] + a u[n]
    u[n+1] = u[n] − a q[n+1]

This is drift. Starting at n = 1 the position-only predictor (ab) instead uses

    q[n+1] = q[n] + a (3u[n] − u[n−1])/2

Using u[n] − u[n−1] = −a q[n] gives

    q[n+1] = (2 − 3a²/2) q[n] − (1 − a²/2) q[n−1]

In the oscillatory regime the conjugate roots have modulus √(1 − a²/2). Drift has unit modulus. At fixed period the ab amplitude deficit should be roughly proportional to Δt for sufficiently small steps. A time integrator can change both phase and amplitude, so compute the discrete signals instead of using this approximation to score them.

For velocity and affine the two-level velocity update after the first step becomes

    u[n+1] = (4u[n] − u[n−1] − 2a q[n+1])/3

Thus 3u[n]/2 − u[n−1]/2 is the prior extrapolation minus a q[n] from n = 2 on. The height recurrence returns to q[n+1] = (2 − a²) q[n] − q[n−1]. A startup difference remains at q[2] = 2a − 3a³/2. The two-level velocity weights should largely undo the amplitude loss in the oscillator. It has no affine gradients and predicts no difference between velocity and affine.

## Test

Use just the isolated challenge code and the two small changes in [step.diff](step.diff) to vary the depth and the step count. Take both 16 and 24 cells per length, adding a full cell to each previous depth. Test the lattice and a different stratified seed, 104729. Take all three force groups, the base step count and twice that count, and all four listed schemes, with both launches and rest. That gives 24 settings, two clocks, 192 triples, 576 trajectories and 64 output times per trajectory. The comparison changes no settings based on the observation.

At the same 64 observation times, form the reversing part of each height signal, half the positive launch minus half the negative. Compare the sine projection (2/64 times the sum of signal times sin(ωt)) of ab minus drift with the prediction from stepping the oscillator. This difference has no target wave or fit to the measured frequency. For each force and clock, require at least 7 of 8 differences to have the predicted sign and median absolute discrepancy divided by absolute prediction at most 25%. Also check for each force whether the median ratio of fine to coarse signed differences lies between 0.375 and 0.625. If a denominator is zero record a failure. These are diagnostic thresholds about agreement with this simple model.

Report the signed projection for the other schemes relative to drift, cosine projection and full-waveform discrepancy as checks on the explanation. The oscillator ignores particle transfer, boundary reconstruction, pressure errors, curvature, volume correction and nonlinear mode interactions. Do not interpret any positive result as a change to the recommendation about free surfaces.
