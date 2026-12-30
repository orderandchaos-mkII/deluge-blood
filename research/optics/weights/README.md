# A faster edge weight for the spatial filter

[Paired test](#isolating-the-filter) · [Image checks](#did-the-images-change) · [Frame times](#time-to-a-png) · [Previous runs](../replay/README.md) · [Reproduce](#reproduce)

**The filter took less time in all 48 confirmation pairs.** Its median cost fell by 43.5–59.4% across the eight combinations of setting and shot. Counting ray tracing too, the camera took less time in 39 pairs. Standard saved 6.4% on the splash crown and 10.1% on the colliding drops by median paired camera time. For the crown on Detail the difference was only 0.1%.

The [spatial filter](../../../render/denoise.blood) compares neighbouring surface directions. This helps avoid smoothing across a sharp edge. The built-in settings raise their clamped dot product to the 32nd power. A profile of the Standard crown identified the general power function as a cost worth testing. When the exponent is 32 we now square five times in binary64 and round once to binary32. Other exponents still use the general power function. The change applies to the normal guide in both the auxiliary-image and variance-guided filters. The timings below exercise the variance-guided one. Camera samples, geometry and pass counts are unchanged.

## Isolating the filter

We set the [acceptance criteria](PLAN.md) before timing. Build both versions in the same executable, prepare the view once and trace twice, varying which filter goes first. Include tracing in the decision so a faster filter has to matter to a camera using it. Exclude scene setup, output conversion, file access and comparisons. Both paths must match the reference linear PFM byte for byte. We used an Apple M2 Max, Blood 0.0.22, optimisation level 3, 12 workers and 640 × 400 pixels.

* [Development](results/screen.tsv) used frames 0, 2 and 4. Standard had to reduce the median paired camera time by at least 5%, win at least four of six pairs and reduce the median paired filter time on **each** shot.
* [Confirmation](results/check.tsv) used frames 1, 3 and 5. Standard had to pass again. The other settings could slow down by at most 5% on median paired camera time. All met the criteria. These are additional frames of the same two shots. They are correlated and share materials, lighting and camera placement.
* At each frame and setting we warmed up each path once and then measured both orders once. Each row below summarises six pairs. The times are separate medians. Each ratio is a median of new divided by original **within each pair**, so it can differ from dividing the two displayed medians. A smaller ratio is better.

| Set | Shot | Setting | Original filter, ms | New filter, ms | Filter ratio | Trace ratio | Camera ratio | Faster camera |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Development | Crown | Standard | 133.9 | 72.2 | 0.527 | 0.981 | 0.884 | 5/6 |
| Development | Collision | Standard | 132.9 | 79.5 | 0.632 | 1.038 | 0.919 | 5/6 |
| Check | Crown | Fast | 68.8 | 37.4 | 0.538 | 1.015 | 0.922 | 6/6 |
| Check | Crown | Standard | 135.5 | 68.1 | 0.490 | 1.049 | 0.936 | 4/6 |
| Check | Crown | Final | 197.1 | 86.6 | 0.406 | 0.941 | 0.892 | 4/6 |
| Check | Crown | Detail | 68.3 | 37.5 | 0.533 | 1.006 | 0.999 | 3/6 |
| Check | Collision | Fast | 62.4 | 36.4 | 0.537 | 1.007 | 0.843 | 6/6 |
| Check | Collision | Standard | 114.5 | 69.6 | 0.565 | 0.998 | 0.899 | 6/6 |
| Check | Collision | Final | 200.8 | 106.3 | 0.536 | 1.032 | 0.965 | 5/6 |
| Check | Collision | Detail | 61.3 | 33.6 | 0.548 | 0.947 | 0.940 | 5/6 |

The [individual durations](results/check.tsv) also show the exceptions. On the crown, two Standard camera measurements were slower, by up to 6.0%. Final on the crown won four pairs and lost two, one by 17.2%. Detail on the crown only won three pairs. The tracer uses the same code on both paths, and its variation affects the combined result. The [summary](results/weights.tsv) separates the two stages. Fast and Detail use one filter pass, Standard two and Final three.

## Did the images change?

All 180 linear images in the paired filter test matched the saved pixels, including the 60 warm-up images. We then followed the [integration plan](REPLAY.md) using the public renderer.

* At 240 × 150 and 640 × 400, all 144 fixed-camera renders across six settings matched the previous code in both PFM and PNG. The [scores](../results/image-summary.tsv) and reference checksums held. We also re-rendered all 12 [full-size examples](../README.md#full-size-stills) at 1920 × 1200 with six workers. Their PNG files matched byte for byte and their linear checksums matched the [saved rows](../results/stills.tsv).
* The 72 comparisons against v1.2.3 with equivalent settings matched within each native build. This held for Blood 0.0.22 and 0.0.26 on macOS and 0.0.22 in Ubuntu 24.04 on ARM64. The [differences between compilers](../versions/README.md) still apply. We also rechecked the [eight RGB8 outputs](../results/wasm.sha256) of the standalone WebAssembly export. That export uses the colour-only filter and exercises a separate path.
* The [arithmetic scan](results/scan.tsv) compared the two implementations on all 1,065,353,217 nonnegative binary32 encodings from positive zero through one, inclusive. On each of the three native builds, all output bits agreed and 39,914,190 inputs yielded nonzero weights. The scan covers the exponent 32 on those particular builds. Both operating systems ran on the same processor. Other machines, compilers and maths libraries can round differently.

## Time to a PNG

The **New filter** session repeats the [previous procedure](../replay/PLAN.md) with the integrated renderer. All 432 [fixed](results/timing.tsv) and 156 [moving](results/moving.tsv) jobs retained their inputs, order and checksums, including warm-ups. All 144 measured aquarium renders matched their original recipes in linear and display bytes. The [frame scores](../motion/results/motion-image.tsv) are unchanged. Use these measurements for a budget on these scenes, and the [paired test](#isolating-the-filter) to estimate the effect of the code change itself.

Median seconds with minimum and maximum in parentheses. The crown and collision use 640 × 400. The [moving glass tank](../motion/README.md) uses 320 × 200. Surface refresh, lighting, camera, filtering, tone mapping and PNG encoding are included. Simulation, reading markers, writing files and checks are excluded.

| Setting | Crown (s) | Collision (s) | Aquarium (s) |
| --- | ---: | ---: | ---: |
| Preview | 0.092 (0.081–0.134) | 0.059 (0.049–0.085) | 0.134 (0.096–0.332) |
| Fast | 0.307 (0.247–0.623) | 0.229 (0.153–0.314) | 0.183 (0.152–0.402) |
| Standard | 0.538 (0.472–0.680) | 0.427 (0.319–0.680) | 0.291 (0.211–0.553) |
| Final | 1.586 (1.216–3.043) | 1.065 (0.723–2.233) | 0.636 (0.491–1.226) |
| Final · 1 pass | 1.940 (1.357–2.885) | 1.184 (0.813–2.158) | 0.585 (0.543–0.826) |
| Detail | 3.637 (2.885–6.793) | 2.279 (1.795–6.112) | 1.370 (1.046–2.749) |

### Comparing settings

Each entry compares two settings on the same frame in the same job order. The [Replay session](../replay/README.md) used the previous implementation. Forward, reverse and win counts refer to the new run. Ratios below one indicate a saving. These are medians of paired ratios and can differ from ratios of the medians above. The fixed shots have three frames and two measured repeats per frame per order. The glass tank has 12 frames and one measurement per frame per order.

| Comparison | Replay frame | New filter frame | Forward | Reverse | Faster frames | Replay camera | New filter camera |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Crown · Fast / Standard | 0.546 | 0.574 | 0.610 | 0.562 | 11/12 | 0.451 | 0.465 |
| Crown · Final · 1 pass / Final | 0.992 | 1.066 | 1.078 | 1.034 | 4/12 | 0.983 | 1.074 |
| Crown · Detail / Final | 2.238 | 2.186 | 2.186 | 2.272 | 0/12 | 2.422 | 2.329 |
| Collision · Fast / Standard | 0.522 | 0.488 | 0.514 | 0.444 | 12/12 | 0.448 | 0.420 |
| Collision · Final · 1 pass / Final | 1.072 | 0.978 | 1.228 | 0.963 | 7/12 | 1.019 | 0.999 |
| Collision · Detail / Final | 2.314 | 2.372 | 2.470 | 2.096 | 0/12 | 2.400 | 2.505 |
| Aquarium · Preview / Standard | 0.411 | 0.442 | 0.444 | 0.411 | 24/24 | 0.114 | 0.123 |
| Aquarium · Fast / Standard | 0.707 | 0.704 | 0.714 | 0.487 | 24/24 | 0.434 | 0.427 |
| Aquarium · Final · 1 pass / Final | 1.256 | 0.951 | 1.100 | 0.723 | 13/24 | 1.334 | 0.949 |
| Aquarium · Detail / Final | 2.465 | 1.998 | 2.981 | 1.634 | 1/24 | 2.927 | 2.416 |

Fast saved **42.6%, 51.2% and 29.6%** of paired frame time relative to Standard on the crown, collision and glass tank. Its camera took less time in all 48 pairs and the full frame in 47. Its [displayed errors](../README.md#measured-at-640--400) were higher than Standard's in all three scenes. On Detail the corresponding costs were **2.19×, 2.37× and 2.00×** Final. Detail reduced the mean RGB error by 48–49% on the two fixed shots and by 60% in the tank, compared with higher-sample estimates on the Final surface.

Order still matters. The tank on Detail cost 2.98× Final going forward through the settings and 1.63× going backwards. The single-pass variant of Final changed from slower to faster when reversing the order on both the collision and the tank. The [moving-camera table](results/motion-time.tsv) separates the cost of rebuilding the surface and lights. The aquarium measurements play the entire trajectory per setting, so two paired observations can be minutes apart.

### Comparing with v1.2.3

For each row, divide the time to render with the indicated implementation by the time for the same setting on v1.2.3, within that session. The first set of Forward and Reverse columns is for the new build's whole frame. The last two are for its camera stage. These [frame measurements](results/time-summary.tsv) include other changes to surface preparation, visibility and storage since the release. [Camera](results/camera-ratios.tsv) includes tracing and filtering.

| Setting | Replay frame | New filter frame | Forward | Reverse | Faster frames | Replay camera | New filter camera | Forward | Reverse | Faster camera |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Crown · Preview | 0.810 | 0.763 | 0.763 | 0.781 | 12/12 | 0.934 | 0.814 | 0.799 | 0.853 | 12/12 |
| Crown · Standard | 0.745 | 0.636 | 0.678 | 0.618 | 12/12 | 1.012 | 0.872 | 0.901 | 0.843 | 10/12 |
| Crown · Final | 0.730 | 0.673 | 0.647 | 0.695 | 11/12 | 1.008 | 0.869 | 0.803 | 0.910 | 10/12 |
| Collision · Preview | 0.771 | 0.669 | 0.743 | 0.594 | 12/12 | 0.872 | 0.803 | 0.889 | 0.727 | 12/12 |
| Collision · Standard | 0.806 | 0.794 | 0.781 | 0.803 | 11/12 | 0.981 | 0.911 | 0.900 | 0.926 | 9/12 |
| Collision · Final | 0.762 | 0.703 | 0.700 | 0.707 | 12/12 | 0.917 | 0.816 | 0.813 | 0.816 | 12/12 |

Median paired savings were **20.6–36.4%** over v1.2.3 for the full frame. The new renderer won 70 of 72 pairs overall, and 65 of 72 in the camera stage alone. The Standard camera ratio for the crown was 0.872 versus 1.012 in the previous session. It was below one in both orders this time. The changes between sessions include machine variation.

### Frame exceptions

Every tied or slower whole frame at the original settings versus v1.2.3 or on Fast versus Standard appears here. A positive time is the extra cost. Fixed-shot repetitions count from zero. We treat a tie as a failure to improve.

| Comparison | Frame | Order | Rep | Extra ms |
| --- | ---: | --- | ---: | ---: |
| Crown · Fast / Standard | 1 | Forward | 3 | 40.613 |
| Crown · Final | 5 | Reverse | 3 | 497.532 |
| Collision · Standard | 1 | Forward | 2 | 32.765 |

For both losses to v1.2.3, setup was faster and the camera took longer. The biggest was Final on crown frame 5. Setup fell from 969 to 226 ms while the camera rose from 1.57 to 2.81 s. On the one Fast loss against Standard, the camera saved 123 ms but setup cost 165 ms more. These are observations of elapsed time. The logs cannot tell us which other processes were running during a frame.

### Machine load

The [macOS samples](results/load.tsv) cover five one-second intervals per block, with the since-boot average excluded. We stopped other project jobs before this run. At the start, the median sample reported no idle capacity. By the end of the fixed measurements that had changed substantially.

| Sampled | Median idle | Lowest–highest |
| --- | ---: | ---: |
| Before the fixed shots | 0% | 0–6% |
| Between studies | 82% | 78–83% |
| After the aquarium | 17% | 7–50% |

The samples describe the boundaries only. The test did not control other applications, processor frequency or temperature. None of these timings measures the cost of the fluid solver.

## Reproduce

Use the pinned Blood toolchain. From the repository root, use the [fixed-shot recipe](../README.md#reproduce) through the comparison of `references.tsv`. Save that `out` as `fixed`. Follow the [glass tank recipe](../motion/README.md#reproduce) through the comparison of `quality.tsv` and save its separate `out` as `moving`. A fresh rendering run takes substantially longer than reducing the saved data.

```sh
r=research/optics
work=$(mktemp -d)
# Recompute and compare all saved tables without rendering.
sh "$r/report.sh" "$work/tables"
# Check the production weight on this toolchain.
sh "$r/weights/build.sh" scan "$work/scan"
"$work/scan"
# For a new experiment keep the two versions together in one client.
sh "$r/weights/build.sh" pair "$work/pair"
export BLOOD_THREADS=12
"$work/pair" "$fixed" screen > "$work/screen.tsv"
"$work/pair" "$fixed" check > "$work/check.tsv"
sh "$r/report.sh" "$work/comparison" weights "$work"
# Run both end-to-end comparisons with other project jobs stopped.
sh "$r/replay/run.sh" "$fixed" "$moving" "$work/integrated"
```

Only the first command after setup is needed to check the saved summaries. The [build script](build.sh) extracts the current weight and restores the original version **in a temporary copy** for the paired test. It checks the [client sources](CLIENT.sha256) before compiling. For the scan, `OPTICS_BLOOD` can point to another compiler by absolute path. Prefix the final command with `SAMPLE_CPU=1` on macOS to include the three sets of aggregate CPU samples. Keep machine-specific measurements separate from the saved results.
