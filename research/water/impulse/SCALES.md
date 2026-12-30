# Check the change between 32 and 48 cells

Local extension after the first [impulse test](PLAN.md), 30 December 2026. At 1/32 cell displacement the first-mode jump for the potential map falls from 0.99277 to 0.97801 between 32 and 48 cells. At the same time the discrete pressure derivative ratio moves towards one. The reference calculation agrees with the prescribed jump control to better than one part per million in all 36 cases.

The [additional smoothing in the solver](../../../docs/STABILITY.md#curvature) starts on aligned sheets wider than 32 cells. Keep the 108 signed pairs and the expected values fixed. In disposable builds run the same script with `local` to omit both wider estimates, and with `inner` to omit only the outer estimate. Leave the basic binomial smoothing, surface graph, polynomial filter and pressure operator in place.

Compare the signed change in jump and face acceleration at each resolution, mode, amplitude and map. Expect the prescribed controls to agree and no effect on these aligned patches at 32 or fewer cells. Determine whether the change at 40, 48 and 64 cells survives removing the wider estimates. Do not infer stability from these controls. The original reasons to use the wider estimates, including stability and noise reduction on curved surfaces, still apply. No release candidate is being chosen here.
