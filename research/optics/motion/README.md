# The glass tank

[Current frame times](../weights/README.md#time-to-a-png) · [Previous replay](../replay/README.md) · [Original demo](../../../demos/showcase/v1_reel.blood) · [Plan](PLAN.md) · [Particle records](results/frames.tsv) · [Frame scores](results/quality.tsv) · [Timings](#time-to-a-png) · [Reproduce](#reproduce)

A camera moves around two drops falling into a glass tank. Follow the light across the tiled floor behind the impact. Fast resolves the two hollows at low cost. Detail retains more fine variation in the refracted tiles and in the light focused onto them. Compare both with the reference in the last column.

| Fast | Detail | Mean of two unfiltered estimates |
| --- | --- | --- |
| ![Glass tank on frame 12, two camera samples](../examples/aquarium-fast.png) | ![The same frame with a finer surface and a narrower filter](../examples/aquarium-detail.png) | ![The same frame averaged from two independent estimates](../examples/aquarium-mean.png) |

The [latest run](../weights/README.md#time-to-a-png) with the new filter produced the same pixels. Fast saved 29.6% of the median paired time to a PNG versus Standard and 57.3% of camera time. Detail cost 2.00× Final. Compare within a run because the workload on the host varied.

## What changed with motion?

These are **twelve consecutive frames** at 320 × 200. In the [paused orbit](../orbit/README.md) we could hold the surface still. Here the surface, camera, floor lighting and caustics change on every frame. Positions and the camera programme are the same across the settings on any one frame.

| Setting | RGB error | Edge error | Change error | Channels off by at least 16 levels |
| --- | ---: | ---: | ---: | ---: |
| Preview | 15.29 | 14.40 | 13.05 | 13.86% |
| Fast | 6.11 | 6.90 | 6.08 | 3.13% |
| Standard | 5.71 | 6.29 | 5.03 | 2.65% |
| Final | 2.29 | 2.91 | 2.40 | 0.26% |
| Final · 1 pass | 1.58 | 2.14 | 1.94 | 0.07% |
| Detail | 0.91 | 1.27 | 1.21 | 0.01% |
| Disagreement between the two estimates | 0.51 | 0.72 | 0.71 | 0.004% |

Fast reduced displayed RGB error by 60% against Preview. Its error was 0.40 levels higher than Standard. Using just the lighter filter on Final reduced error by 31%. Detail reduced it by 60%. All four directions held on **all 12 frames** in linear RGB, displayed RGB and edge error. The same pattern held for all 11 changes between frames.

[The scorer](measure.blood.in) averages per-frame RMS differences in AgX output on a 0–255 scale. Edge error compares horizontal and vertical differences. Change error measures how much the displayed error at each pixel changes between two adjacent frames. It includes refraction, newly visible surfaces and movement of the light on the floor. It cannot isolate flicker. The [reference](reference.blood.in) averages two linear-light renders before development. Each uses 128 samples per pixel, its own sampling seed and no filter. They share the same Final surface, photon map and approximate transport. A closer match can reflect that shared geometry. The scores do not measure realism or accuracy of the fluid equations.

## Time to a PNG

The table below gives the original timings before the filter change. The [12-worker run](results/timing.tsv) used Blood 0.0.22 on an M2 Max. We ran the settings in table order, then in reverse. The frames always played forwards. We warmed up on frame 5 and measured frames 6 through 17. Times below are **milliseconds**. Each column gives an independent median across 24 measurements, so stage medians need not add to the total. The last column gives the smallest and largest total.

| Setting | Scene and surface | Lighting | Camera and filter | AgX and PNG | Total | Range |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Preview | 255 | 215 | 68 | 18 | 570 | 502–678 |
| Fast | 456 | 236 | 402 | 13 | 1120 | 985–1761 |
| Standard | 403 | 224 | 952 | 11 | 1619 | 1347–1842 |
| Final | 660 | 207 | 2716 | 9 | 3638 | 3132–4208 |
| Final · 1 pass | 683 | 246 | 2736 | 11 | 3632 | 3181–5588 |
| Detail | 724 | 255 | 6273 | 9 | 7298 | 6110–11378 |

Each [time ratio](results/motion-time.tsv) is the median of paired observations. We divided the time for one setting by its control on the same frame in the same run. Values below 1 mean faster. Forward and reverse give total time ratios for the two orders separately.

| Comparison | Camera ratio | Total ratio | Forward | Reverse | Faster overall |
| --- | ---: | ---: | ---: | ---: | ---: |
| Preview / Standard | 0.079 | 0.360 | 0.348 | 0.376 | 24 of 24 |
| Fast / Standard | 0.434 | 0.699 | 0.651 | 0.755 | 23 of 24 |
| Final · 1 pass / Final | 0.946 | 0.975 | 0.941 | 1.180 | 13 of 24 |
| Detail / Final | 2.351 | 2.030 | 1.934 | 2.034 | 0 of 24 |

Fast saved 57% of camera time but only 30% overall. We still rebuilt the surface and lit the floor. On frame 15 in the forward run, Fast lost 0.13 s overall despite saving 0.25 s on tracing and filtering. Lighting alone took 0.46 s against 0.22 s. Detail cost 2.03 times as much as Final. The single lighter pass on Final improved image error at a similar cost. Its timing advantage reversed between orders.

**Machine load matters.** We stopped other project work for this run. Aggregate CPU use reported by `ps` was about 97% of the 12 cores before the run and 94% afterwards. These snapshots do not measure the load during each frame. Compare the settings and the spread here before using these times to budget a shot on another machine.

The [timer](current.blood.in) includes scene setup and surface refresh, floor lighting and caustics, camera and filtering, tone mapping and PNG encoding. It omits simulation, reading the positions, file output, checksums and image comparisons.

At both 3 and 12 workers, all 144 measured renders per run matched the corresponding [v1.2.3 recipes](reference.blood.in) byte for byte in both linear PFM and PNG. The 3-worker run checked correctness only and overlapped other work. The [reference checksums](results/reference.tsv) and [paired image counts](results/motion-image.tsv) are included.

## Reproduce

Use Blood 0.0.22 with v1.2.3 available to Git. Build in a new directory. The [build script](build.sh) takes the original scene functions, launch conditions and material from that tag. The [positions](FRAMES.sha256) come from a single run with 254,241 markers. The test keeps the original 11.5 ms frame spacing, moving lens, 393,216 photons per frame and the smaller proof setting for floor lighting. It takes the spatial resolution, camera exposure and filter from the [six recipes](../README.md#choosing-the-exposure). The demo's own settings use 2.2 surface samples per cell edge and a fixed filter. These numbers apply to the test recipes.

```sh
r=research/optics
out=$(mktemp -d)
mkdir "$out/src"
for client in reference current measure
do
    sh "$r/motion/build.sh" "$client" "$out/$client"
done
printf 'frame\ttick\ttime_s\tmarkers\tcrc\n' > "$out/frames.tsv"
BLOOD_THREADS=5 "$out/reference" simulate "$out/src" >> "$out/frames.tsv"
cmp "$out/frames.tsv" "$r/motion/results/frames.tsv"
BLOOD_THREADS=5 "$out/reference" render "$out/src" > "$out/src/reference.tsv"
"$out/measure" "$out/src" "$out/src" > "$out/quality.tsv"
cmp "$out/quality.tsv" "$r/motion/results/quality.tsv"
BLOOD_THREADS=12 sh "$r/motion/time.sh" "$out" "$out/check"
sh "$r/report.sh" "$out/tables" motion "$out/check"
sh "$r/guide.sh" motion "$out/src" "$out/Deluge-Aquarium.html"
```

Open the last file offline. Choose either exposure independently, use the arrow keys within the frame selector or loop the frames at six per second. The page embeds all 84 PNGs and the recorded measurements. **Earlier** shows the times above. **Replay** shows a second run with the same filter and **New filter** the current implementation. The controls update the frame times, ranges and stage medians for both panels. The images and scores stay fixed. The loop is slowed for inspection. It does not show live rendering speed. The [fresh tables](../summary/motion.blood) under `$out/tables` use the local times. The exact checks of inputs, PNGs, linear images and scores are specific to this build and machine.
