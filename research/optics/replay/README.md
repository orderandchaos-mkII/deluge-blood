# How stable are the render times?

[Latest measurements](../weights/README.md) · [Plan](PLAN.md) · [Fixed shots](../README.md) · [Glass tank](../motion/README.md) · [CPU measurements](results/load.tsv) · [Reproduce](#reproduce)

Both sessions here used the same general power calculation in the spatial filter. They give a baseline for the [subsequent optimisation](../weights/README.md). The third session in the viewers, **New filter**, is reported separately.

**Fast saved time in 47 of 48 comparisons with Standard.** In this replay, paired frame time fell by 45.4% on the splash crown, 47.8% on the colliding drops and 29.3% in the moving aquarium. Detail cost 2.24×, 2.31× and 2.47× Final respectively. The trade-off stayed the same across sessions. Fast gave up some fine detail. Detail reduced displayed RGB error on all three scenes, measured against two higher-sample estimates on the Final surface. The [image scores](../results/image-summary.tsv) and [aquarium scores](../motion/results/motion-image.tsv) matched the earlier study exactly.

## What a frame cost

The numbers below are replay medians in seconds, with the minimum and maximum in parentheses. The two fixed shots use 640 × 400 pixels. The aquarium uses 320 × 200 and rebuilds the light focused onto the floor as the water moves. All three include the surface update, lighting, camera, spatial filtering, tone mapping and PNG encoding. They exclude simulation, reading the marker files, writing frames and checking results.

| Setting | Crown (s) | Collision (s) | Aquarium (s) |
| --- | ---: | ---: | ---: |
| Preview | 0.081 (0.063–0.088) | 0.067 (0.045–0.091) | 0.107 (0.081–0.229) |
| Fast | 0.267 (0.207–0.301) | 0.269 (0.134–0.330) | 0.212 (0.136–0.379) |
| Standard | 0.492 (0.361–0.978) | 0.469 (0.250–0.610) | 0.269 (0.192–0.485) |
| Final | 1.395 (0.975–2.954) | 1.205 (0.835–1.845) | 0.628 (0.443–1.112) |
| Final · 1 pass | 1.466 (0.951–3.871) | 1.473 (0.647–1.659) | 0.880 (0.593–1.083) |
| Detail | 3.323 (2.132–6.030) | 3.100 (2.012–4.195) | 1.692 (1.199–2.251) |

**Earlier** in the offline viewers refers to the [previous fixed repeat](../results/timing-repeat.tsv) and the [first aquarium run](../motion/results/timing.tsv). **Replay** uses the [fixed](results/timing.tsv) and [moving](results/moving.tsv) observations on the same M2 Max, with Blood 0.0.22, optimisation level 3 and 12 workers. The timing selector leaves the images and scores alone. In the fixed viewer, switch **Stage** to separate setup from the camera. The aquarium shows all stage medians under each image. Each median uses its own observations, so the stages need not add up to the median frame time.

## Comparing settings

We divide one duration by its control on the same frame and in the same order, then take the median of those ratios. Below one means faster. A comparison of two separate medians can give a different answer. The camera includes tracing and filtering. Forward and reverse give replay frame ratios for each job order. Faster frames count strict wins on the replay.

| Comparison | Earlier frame | Replay frame | Forward | Reverse | Faster frames | Earlier camera | Replay camera |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Crown · Fast / Standard | 0.508 | 0.546 | 0.549 | 0.541 | 12/12 | 0.423 | 0.451 |
| Crown · Final · 1 pass / Final | 0.930 | 0.992 | 1.028 | 0.957 | 6/12 | 0.924 | 0.983 |
| Crown · Detail / Final | 2.089 | 2.238 | 2.383 | 2.058 | 0/12 | 2.239 | 2.422 |
| Collision · Fast / Standard | 0.517 | 0.522 | 0.532 | 0.508 | 12/12 | 0.444 | 0.448 |
| Collision · Final · 1 pass / Final | 0.927 | 1.072 | 1.087 | 0.938 | 5/12 | 0.930 | 1.019 |
| Collision · Detail / Final | 2.010 | 2.314 | 2.319 | 2.314 | 0/12 | 2.090 | 2.400 |
| Aquarium · Preview / Standard | 0.360 | 0.411 | 0.413 | 0.406 | 24/24 | 0.079 | 0.114 |
| Aquarium · Fast / Standard | 0.699 | 0.707 | 0.687 | 0.747 | 23/24 | 0.434 | 0.434 |
| Aquarium · Final · 1 pass / Final | 0.975 | 1.256 | 1.576 | 0.917 | 8/24 | 0.946 | 1.334 |
| Aquarium · Detail / Final | 2.030 | 2.465 | 3.582 | 1.697 | 0/24 | 2.351 | 2.927 |

Fast cut camera time by more than half in all three comparisons. In the aquarium, the camera won all 24 pairs. The complete frame lost once, on frame 6 in reverse order, by 44 ms. In the earlier run the single loss occurred on frame 15 in forward order. The build and lighting stages matter when budgeting the whole shot.

The single-pass Final recipe has a clear [image error result](../README.md#measured-at-640--400) on these scenes and an uncertain speed benefit. In the aquarium it took 1.58× Final in forward order and 0.92× in reverse. Detail cost 3.58× in forward order and 1.70× in reverse. Each setting plays a whole sequence, so the pairs can be separated in time. We would keep some margin when estimating a long render.

## Holding settings fixed against v1.2.3

The following comparisons keep the recipe unchanged. The numerator uses the working library before the filter change and the denominator uses v1.2.3. Whole frame times fell by 19–27% on the six paired medians. Setup accounted for most of that. For example, in the [frame summaries](results/time-summary.tsv), the median setup for Final on the crown fell from 705 to 187 ms.

| Setting | Earlier frame | Replay frame | Forward | Reverse | Faster frames | Earlier camera | Replay camera | Forward | Reverse | Faster camera |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Crown · Preview | 0.765 | 0.810 | 0.804 | 0.845 | 12/12 | 0.847 | 0.934 | 0.884 | 0.960 | 11/12 |
| Crown · Standard | 0.766 | 0.745 | 0.721 | 0.752 | 11/12 | 1.085 | 1.012 | 0.989 | 1.035 | 3/12 |
| Crown · Final | 0.725 | 0.730 | 0.697 | 0.741 | 12/12 | 0.967 | 1.008 | 0.950 | 1.021 | 5/12 |
| Collision · Preview | 0.729 | 0.771 | 0.790 | 0.755 | 12/12 | 0.892 | 0.872 | 0.934 | 0.845 | 10/12 |
| Collision · Standard | 0.847 | 0.806 | 0.791 | 0.841 | 11/12 | 1.062 | 0.981 | 0.956 | 1.025 | 8/12 |
| Collision · Final | 0.838 | 0.762 | 0.740 | 0.771 | 12/12 | 1.016 | 0.917 | 0.886 | 0.934 | 10/12 |

The [camera comparison](results/camera-ratios.tsv) is less consistent. On the previous repeat, Standard took 8.5% longer on the crown and 6.2% longer on the collision. Here the paired differences were 1.2% slower and 1.9% faster. Both reversed sign with job order. The unpaired collision medians rose from 399 to 410 ms even though the median paired ratio was below one. Final on the crown also showed a small camera slowdown. We could reproduce an improvement in total cost across these shots, with much less evidence for a general camera advantage.

Across these six settings and shots, **70 of 72** replay frames were faster. Both exceptions were Standard in the reverse order on repetition 3, counting from zero. The crown on frame 5 took 241 ms longer, and the collision on frame 1 took about 4 microseconds longer. We counted the latter as a loss despite the tiny difference.

## Machine load

We waited for other project jobs to finish and saved all three blocks of five one-second [macOS CPU samples](results/load.tsv). The first line from each invocation of `iostat` covers the time since boot and is discarded.

| Sampled | Median idle | Lowest–highest |
| --- | ---: | ---: |
| Before the fixed shots | 84% | 82–84% |
| Between studies | 83% | 77–87% |
| After the aquarium | 18% | 16–44% |

The [earlier aquarium run](../motion/README.md#time-to-a-png) recorded about 97% CPU use before and 94% after using a different tool, `ps`. The two sampling methods and the host activity differ. No boundary measurement tells us how much CPU time other processes used during any particular frame. Temperature and clock frequency also varied outside our control. The two sessions timed the same renderer. They show how much absolute times can vary with the same code and images.

## Reproduce

To reproduce the general power calculation, make a separate copy of the source that still has access to the v1.2.3 Git object. Run `patch -p1 < research/optics/weights/before.diff` at the root of that **copy**. Omit the patch for the [new filter](../weights/README.md#reproduce).

Use [the fixed-shot instructions](../README.md#reproduce) through the comparison of `references.tsv` and keep that directory as `fixed`. Use a second directory for [the aquarium](../motion/README.md#reproduce) through the comparison of `quality.tsv` and keep it as `moving`. Both sets of clients must be built against the same source used for the study. From the repository root, use a new destination.

```sh
root=$(mktemp -d)
sh research/optics/replay/run.sh "$fixed" "$moving" "$root/run"
```

On macOS, prefix the last command with `SAMPLE_CPU=1` to include CPU snapshots. To review the saved results without a rendering job, run `sh research/optics/report.sh "$root/tables"`. The [Blood code](../summary/replay.blood) rejects a changed warm-up checksum, worker count or job order, checks stage totals and recomputes all three tables. There is no wall-clock pass threshold.

The fixed script uses four captures per job. The first uses an already prepared surface, the second grows its buffers and the last two give 12 observations per shot and setting across two orders and three frames. All 432 rows matched the previous repeat on job identity, marker and voxel counts and both image checksums. The moving script warms up on frame 5, then measures frames 6–17 in order for six settings in both orders. The 156 job records matched on all non-timing fields. The 144 measured images matched the equivalent v1.2.3 recipes byte for byte in both linear PFM and PNG.
