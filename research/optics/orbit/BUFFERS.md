# Do reusable buffers make the camera faster?

The [first camera comparison](PLAN.md) showed a faster full update when we retained a prepared view. The part after the refresh was often faster than the entire cached exposure. That comparison used different copies of the scene, and one path had just rebuilt its data. We cannot infer the effect of buffer reuse alone.

Keep one prepared view per setting and image size. Compare the public returning and caller-owned methods on that very same view, including their usual validation. Develop the first into a new image, the second into the same reusable image. Time from exposure through development. Keep the actual inputs, lighting, settings, host and task count from the paused camera test. Encode and compare PFM and RGB bytes after each pair, outside timing. Compare checksums to the earlier camera sweep at 240 × 150 and to the repeated render timings at 640 × 400.

Warm both paths twice at the central pose. Alternate the order of calls every pair. At 240 × 150 use the same five camera positions in both directions so each pose gets both call orders. At 640 × 400 fix the view at the centre and run three pairs in each order. In total this gives 160 pairs across two sizes, five settings and two shots. Run without competing project jobs.

Report each median time, the median of the paired time ratios, paired wins and ratios split by order. If the directions differ, report that. The return and reuse calls include development, buffer ownership and any differences between the public interfaces. They do not isolate the allocator. Use the [budget tests](../../../render/workspace_tests.blood) for evidence about allocations. Do not use elapsed time as a pass condition.
