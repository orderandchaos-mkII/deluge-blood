# Could observing between projections remove the apparent gain?

A stronger diagnostic added after the wave timing results. The original [cube comparison](PLAN.md) allows the release either of two adjacent projections for each metric. It does not test the segment between them. Repeat the release cases with the unmodified library and save the velocity difference between projections. Report the half-step interpolation and allow a reference-informed best fraction chosen separately for each L2 metric, resolution, placement and time. Do not extrapolate. This is deliberately favourable to the baseline. The optimal fraction requires the answer and is unusable as a solver.

For target field r and endpoint errors normalized by its norm, let a = ‖u₀ − r‖ / ‖r‖, b = ‖u₁ − r‖ / ‖r‖ and d = ‖u₁ − u₀‖ / ‖r‖. The squared error at interpolation fraction f is

$$
(1-f)a^2+fb^2-f(1-f)d^2.
$$

For nonzero d its minimizer is $(a^2-b^2+d^2)/(2d^2)$ clamped to [0,1]. For d = 0 use either endpoint. Cross-check f = 1/2 against a direct pointwise computation, and check both endpoint errors against the original data. Compare the trial's nominal result with this minimum across all faces and separately on vertical faces. Maximum pointwise error is outside this diagnostic. It remains an endpoint comparison. Report all wins and losses.
