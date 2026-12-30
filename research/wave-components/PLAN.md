# Which part of the tank experiment changes a standing wave?

This is a diagnostic follow-up. We have already seen the [original 36 pairs](../vortex/waves/PLAN.md), the follow-up change of the correction clock and the [nonlinear comparison](../vortex/nonlinear/README.md). Heights with both gravity and surface tension were worse in the median. The two endpoint rows below are already known. Freeze this list and the scoring rules before inspecting any intermediate arm.

## Inputs and contrasts

Use the isolated v1.2.3 copy and research hooks from the vortex study, with the same domain, step count, viscosity, layout, positions, launches, pressure settings and 64 samples. Do not run the sealed-box API on any of these partially filled tanks. Take all 36 groups in [the original order](../vortex/waves/clock). In each run start with equal and opposite velocities and separately from rest.

| Label | Operation | Comparison |
| --- | --- | --- |
| release | Published step and volume-based pressure mask | Known reference |
| support | Published step, prior interior mask and extension of missing faces | Isolate support with the original clock |
| drift | Move first with the stored velocity, solve for a full interval, sample there | Compare movement and sampling order with release |
| ab | Use the two-level position predictor for drift after the first step | Compare with drift |
| velocity | Also use the two-level velocity combination and the shorter grid interval | Compare with ab |
| affine | Also apply the velocity combination to APIC slopes | Compare with velocity |
| history | Also use prior interior support and extend missing faces | Known experimental endpoint. Compare with affine |
| fixed | Release without the volume-based marker displacement | Control for the position correction |
| unshifted | History without the volume-based marker displacement | Control for the position correction |

For drift through affine retain the volume-based mask. Disable displacement by zeroing the scaled volume correction after the pressure solve, leaving subcell pressure conditions and forces on. The drift arm uses first-order movement on every step. The old MoveFirst diagnostic used a midpoint gather after startup, so it does not define this arm. Record combinations explicitly. The velocity contrast changes both the deposited velocity and pressure interval. It cannot attribute an effect to one of the two. These are ordered contrasts and two paired controls, not independent main effects.

## Outcomes

* Require exact agreement with every saved release and history observation on this installation. Use identical starting moments, marker counts, solver times and observation times within each matched comparison. Check the initial velocity, maximum advective travel and residuals. Keep the raw observations even when the arms coincide.
* Primary outcome is the RMS change from the initial normalized first height moment relative to the [nonlinear reference](../vortex/nonlinear/results/signals.tsv), over both nonzero launches and all 64 times. Score the linear reference too. Split the signal into the part reversing with launch and the part common to both launches. Report RMS for each. The two squared errors should sum to the total squared error. Check the mean height residual projected on sine and cosine over a period to distinguish signal size from timing. These are projections, not estimates of a new frequency.
* Keep the nominal-time nonlinear velocity-moment RMS, full-field linear velocity RMS, maximum instantaneous linear height discrepancy, and peak speed from rest. The [timing study](../vortex/waves/SAMPLING.md) cautions against reading differences in the stored velocity as improved physical transport.
* For each force report every arm's group medians and within-pair changes. Also break the combined-force changes down by depth and layout. Count strict improvements and ties separately. Compare all controls even if they contradict the expected mechanism. Keep the release as default. A lead for further validation must improve median total and reversing height discrepancy in **each** force group, improve total height in at least seven of twelve cases per force, and avoid larger median peak motion at rest in every force group. If a method meets this screen it needs new runs on unexamined cases. This study cannot qualify a general change in the water preset.
