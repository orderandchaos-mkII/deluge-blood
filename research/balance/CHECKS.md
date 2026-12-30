# Validation of the short-cut correction

Local checkpoint, 29 December 2026. Before looking at the two reserved seeds in this study, select the **local pressure correction only**. Keep the half-volume classification, existing marker shifts and ordinary placement. Use the size of departures from the level profile in a five-column cross to limit how far the cut floor can decrease. Use a relative pressure unknown where the shortened cut carries a nonzero capillary jump.

The regular, mirrored, rotation, mixed, half-fill and stepped-surface cases used during development are **known cases**. The first revised rotation and mixed reruns are underway. In exploratory tests a shifted wet threshold moved the spurious current. Modifying volume correction for general partial layers stopped drift but cost accuracy for some waves. A very short cut with absolute capillary pressures left a large measured flux after projection. These findings influenced the selection.

## New checks

* Run the 192-interval two-wave experiment on **24 and 48 cells** with ordinary jitter at 0.72 and seeds **2449003 and 3661019**. Cross both signs and pairs with APIC and filtered FLIP. Keep the nonlinear reference and compare every period with v1.2.2. These 32 cases test for side effects. At each endpoint flag any increase in amplitude error over 0.001, phase error over 0.001 cycle, cumulative normalized RMS error over 0.001 or peak speed over 1%. Require no such flag for a release. Do not use these seeds for tuning. The tests deliberately use different grids from the selection runs.
* Exercise new, independently generated level pools with non-binary lengths, both preconditioners and variable density. Test changes to starting pressure, the dimensional pressure returned to callers, rotation through all signed axes, invalid support and the post-projection velocity field. Check serial and parallel stepping, including a transition out of the short-cut regime.
* Run the release gates with full dam-break and channel-width tests. Repeat the previous pressure and performance controls on the same hardware. Compare solver and packaging tests, existing demo outputs and the public API. Audit any discrepancy. Retain the shipping defaults, formats and caller interfaces.

The validation cases are deterministic. This protocol is a local record, without an external timestamp. Any additional work or change of method belongs in the final run record.
