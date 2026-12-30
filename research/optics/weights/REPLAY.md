# Check the integrated normal weight

The [development and confirmation frames](PLAN.md) passed the combined tracing and filtering screen. The two filters used the same ray tracer. This is a separate check of the integrated code, including the costs outside the camera. Preserve both earlier sessions.

Use the [replay procedure](../replay/PLAN.md) once on the same Mac with the new filter, Blood 0.0.22 at optimisation level 3 and 12 workers. First check every current fixed-camera PFM and PNG against the earlier build at both resolutions. Use the previous reference renders and particle files. Recheck the scores. Include both job orders, all warm-ups and all measured images for each study. Stop the other project jobs and retain the three CPU snapshots. Compare ratios within each session. Time differences between sessions do not isolate the filter.

Check both compilers on macOS and Blood 0.0.22 on Linux ARM64 against the equivalent v1.2.3 settings. Report failures or differences. Also compare every nonnegative binary32 encoding from zero through one against the general power operation on each build. The result applies to the sampled platforms and compilers. It cannot guarantee identical arithmetic on every target.
