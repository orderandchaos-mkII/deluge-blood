# Repeat the timing without competing tests

The first [timings](results/timing.tsv) had substantial variation including compilation during part of the run. In the collision shot the median camera time alone was longer for two settings. Before recommending settings based on these numbers, repeat the entire job list after our other builds, benchmarks and reference renders have exited.

Use the same M2 Max, 12 workers, Blood 0.0.22 at optimisation level 3, v1.2.3 and the current tree. Run the [same script](timing.sh) and [same reduction](summary/main.blood) in the same order once. Compare all 432 marker counts, voxel counts and PFM and PNG checksums against the first pass. Both builds use the same returning interface, including the original test's surface and PNG workspace reuse. The [separate camera sweep](orbit/PLAN.md) tests caller-owned image buffers. Do not include its timings here.

Use this repeat for the standalone viewer because it avoids competing project work. Keep both sets of times and their full ranges. Report any case in which the median paired total gets slower, the relative speeds of Fast and Standard or Detail and Final change direction, or camera time regresses. Other system activity and thermal limits remain uncontrolled. This is a local throughput comparison, with no claim of significance across machines.
