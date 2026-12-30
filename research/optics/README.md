# Optics · Surface detail and frame time

[Download still comparisons](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Optics.html) · [Download the moving tank](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-Aquarium.html) · [Current frame times](weights/README.md#time-to-a-png) · [Replay](replay/README.md) · [Choosing a setting](#choosing-the-exposure) · [Full-size stills](#full-size-stills) · [Paused camera](orbit/README.md) · [Moving water and camera](motion/README.md) · [Same settings](#what-changed-at-the-same-settings) · [Slowdowns](#what-varied-between-the-two-runs) · [Build the viewer](#reproduce)

Fast is for framing a shot on the Standard surface. Detail spends more rays on the Final surface and applies less smoothing in image space. Both use the same markers, camera and studio as the other settings in each row. Open either image at native size to inspect the bright rim on the right of the crown or the dark bands across the colliding drops.

| Fast · two samples | Detail · 16 to 64 samples |
| --- | --- |
| ![Blue splash crown, Fast](examples/crown-fast.png) | ![Blue splash crown, Detail](examples/crown-detail.png) |
| ![Colliding amber drops, Fast](examples/collision-fast.png) | ![Colliding amber drops, Detail](examples/collision-detail.png) |

**Latest run.** With the [new filter](weights/README.md), Fast saved 42.6% on the crown and 51.2% on the collision compared with Standard. Detail took 2.19× and 2.37× Final respectively. These are medians of paired times to a PNG at 640 × 400 on an M2 Max. The remaining time and memory tables on this page document the earlier implementation. All [image checks](weights/README.md#did-the-images-change) still agree.

## Choosing the exposure

Both [constructors](../../render/settings.blood) return ordinary editable settings. Switching between Fast and Standard, or between Final and Detail, needs no surface or light rebuild as long as those settings and the scene remain unchanged. Switch between those pairs by preparing or refreshing the view. For a fast look at the **Final** silhouette, keep Final geometry, reduce the camera samples and use one spatial pass. Lowering the image size also saves rays without changing the geometry.

```blood
let blocking = optics.RenderSettings.fast(640,400)
let closeup = optics.RenderSettings.detail(1920,1200)
let crisp = optics.RenderSettings.new(.Final,640,400)
crisp.denoise_passes = 1
crisp.denoise_sigma = 1.4
```

The last two lines give the “Final · 1 pass” recipe below. It takes exactly the same samples as Final. In a dimmer scene, inspect the grain before choosing the narrower filter. For repeated frames the [materials demo](../../demos/materials/main.blood) shows how to keep a workspace and use a custom texture with `render_png_parallel_with`.

### Measured at 640 × 400

Seconds include reconstructing the surface and producing the PNG. Error measures the difference from a higher-sample image in 8-bit RGB levels, with smaller values better. Each row uses the [earlier repeat](results/time-repeat.tsv), before the edge weight changed. Frame times and errors use different reductions, described below.

| Setting | Crown, s | Crown error | Collision, s | Collision error |
| --- | ---: | ---: | ---: | ---: |
| Preview | 0.201 | 45.33 | 0.131 | 31.98 |
| Fast | 0.742 | 29.89 | 0.508 | 18.84 |
| Standard | 1.404 | 27.98 | 1.016 | 18.03 |
| Final | 3.972 | 11.95 | 2.960 | 6.49 |
| Final · 1 pass | 3.844 | 9.18 | 2.704 | 5.22 |
| Detail | 8.631 | 6.04 | 6.232 | 3.38 |

Fast finished earlier than Standard in all 24 paired measurements. The median of the paired time ratios was 0.508 for the crown and 0.517 for the collision. Fast had higher error than Standard and lower error than Preview. Detail cost 2.09× and 2.01× Final and reduced mean displayed error by 49% and 48%. Detail also reduced edge error and the discrepancy between successive frames. The same error comparisons held at [240 × 150](results/image-summary.tsv). Settings were chosen at the smaller size on other frames of these same shots.

For a sharper picture on a Final budget, try the single-pass filter above. With the same camera samples the two mean errors fell by 23% and 20%. The median paired times were about 7% shorter in both shots. It finished sooner in 16 of the 24 pairs.

**What the reference can tell us.** Two independent seeds, each with 128 camera samples, no early stopping and no filter, give two estimates on the released Final geometry. The displayed difference between the two estimates averaged 4.36 levels for the crown and 2.36 for the drops at 640 × 400. We average their linear radiances and then develop the mean. This target still has noise. It favours matching Final geometry and shares the same limited transport, lighting and material model. It cannot establish physical accuracy, perceived quality, or the best settings for another shot.

### Full-size stills

These times and peak memory readings predate the change to the filter. At 1920 × 1200 we timed a fresh process from reading the markers through writing both the PFM and PNG. The [plan](STILLS.md) uses the same computer, twelve workers and frame 3. Forward and reverse are the two orders of the entire job list. Peak is the larger of the two resident memory measurements in MiB. These [times](results/stills.tsv) include startup, checksums and disk I/O, so they cannot be compared directly with the warmed times above. The first Preview process lacked permission to query the clock rate. We repeated the full list with access to Darwin’s resource counters.

| Shot · setting | Forward, s | Reverse, s | Peak MiB | RGB | Edge |
| --- | ---: | ---: | ---: | ---: | ---: |
| Crown · Preview | 1.32 | 1.19 | 103 | 44.45 | 34.11 |
| Crown · Fast | 4.76 | 4.54 | 270 | 31.38 | 24.98 |
| Crown · Standard | 9.37 | 6.98 | 270 | 30.85 | 24.69 |
| Crown · Final | 25.94 | 18.68 | 475 | 8.71 | 10.73 |
| Crown · Final · 1 pass | 25.52 | 21.29 | 475 | 6.69 | 8.87 |
| Crown · Detail | 59.20 | 43.01 | 475 | 4.54 | 6.24 |
| Collision · Preview | 0.83 | 0.72 | 92 | 32.25 | 22.22 |
| Collision · Fast | 3.57 | 3.28 | 230 | 20.93 | 14.42 |
| Collision · Standard | 8.21 | 6.38 | 230 | 20.58 | 14.01 |
| Collision · Final | 20.22 | 14.20 | 333 | 4.87 | 6.08 |
| Collision · Final · 1 pass | 17.19 | 14.45 | 333 | 3.97 | 5.23 |
| Collision · Detail | 36.12 | 32.15 | 333 | 2.74 | 3.74 |

Fast took 35–57% less time than Standard in the four order-matched comparisons and added 0.53 and 0.35 levels of displayed error on the two shots. Detail took 1.79–2.30 times as long as Final and reduced displayed error by 48% on the crown and 44% on the collision. The lighter Final filter also reduced error but was slower in both reverse runs. The reverse run was quicker than the forward one for every setting on both shots, so the machine's changing performance matters.

The two high-sample estimates disagreed by 3.28 and 2.02 levels. [Individual error measures](results/quality-1920.tsv) and the [combined table](results/stills-summary.tsv) cover one frame per shot. Each PNG matched the image derived from its linear PFM and both files matched across run orders. There is no test of motion at this size.

### When only the camera moves

Keep the prepared view while orbiting a paused shot. In a [camera sweep](orbit/README.md) at 240 × 150, all 100 cached views matched the rebuilt images in linear and displayed RGB. Median paired savings across the ten shot and setting combinations ranged from 19% to 78% compared with rebuilding the surface and lights. In the [buffer-only comparison](orbit/README.md#does-reusing-the-buffers-alone-help), both paths used exactly the same prepared view. Reusing the output and scratch storage took less time in 87 of 160 pairs. It helps manage allocation but does not consistently make tracing faster.

Fast had lower displayed error than Preview and higher error than Standard at all eight new angles. Detail had lower error than Final at every angle.

### When the camera and water both move

In the [glass tank](motion/README.md) we rebuilt the surface and both lighting maps on each frame. The camera moves while two drops hit the pool. Across 12 frames at 320 × 200, Detail reduced mean displayed error from 2.29 to 0.91 levels compared with Final. Fast averaged 6.11 against 5.71 for Standard and 15.29 for Preview. The same ordering held for changes between all eleven adjacent pairs of frames. In the original run on a busy machine, Fast took [30% less time overall](motion/README.md#time-to-a-png) than Standard and Detail took 2.03 times as long as Final, by median paired ratio. [Build the motion viewer](motion/README.md#reproduce) to inspect two settings side by side.

### Checking the published materials

We kept the two choices fixed and checked the [demo's three liquids](../../demos/materials/main.blood) with its own lighting, floor texture, Clamp tone map and 640 × 400 framing. We had seen the published images before writing the [comparison plan](materials/PLAN.md). Each row is a single pose of the same falling-drop setup. The scene, reference estimates and trial settings came from v1.2.3. The reference uses the same sampling rule as above. A–B gives the two estimates' disagreement in displayed RGB levels.

| Liquid | A–B | Preview | Fast | Standard | Final | Final · 1 pass | Detail |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Water | 2.05 | 39.30 | 20.25 | 19.00 | 5.53 | 4.03 | 2.51 |
| Amber | 0.93 | 19.69 | 5.89 | 5.64 | 2.17 | 1.62 | 1.20 |
| Oil | 0.64 | 16.56 | 5.76 | 5.73 | 1.52 | 1.23 | 0.89 |

Again, Fast landed between Preview and Standard for all three. Detail reduced displayed error relative to Final by 55%, 45% and 42% respectively. [Linear and edge errors](results/materials.tsv) followed the same directions. All nine Fast, Final and Detail PNGs from the current public demo and pooled encoder matched the corresponding historical recipes byte for byte. The three Final images also matched the distributed examples. This check gives no timing or motion results.

### How portable were the pixels?

On this Mac, [changing the native toolchain](versions/README.md) from Blood 0.0.22 to 0.0.26 changed 2,758 of 10,512,000 displayed pixels in a 72-frame comparison with identical input particles. Within each toolchain the current code matched the v1.2.3 recipes on every one of those images. Keep the compiler fixed for a sequence.

We spot-checked the [optional WebAssembly export](../../extras/cabi/lib.blood) on the same two sets of frame 3 markers. The export has its own camera, scene and Preview-based transport. We used a liquid with index 1.333, roughness 0.04, extinction (1.5, 0.4, 0.2) and zero return colour. These runs exercise the existing RGB8 interface separately from the new preset comparisons.

| Image | Camera samples | Samples per cell edge | Sky | Tone map | Filter passes |
| --- | ---: | ---: | --- | --- | ---: |
| 87 × 53 | 1 | 1 | Flat | Clamp | 0 |
| 131 × 79 | 2 | 1.25 | Sunset | ACES | 1 |
| 143 × 89 | 2 | 2 | Studio | AgX | 2 |
| 195 × 111 | 4 | 2.5 | Overcast | Reinhard | 0 |

All [eight RGB checksums](results/wasm.sha256) matched between v1.2.3 on Blood 0.0.22 and this checkout on Blood 0.0.22 and 0.0.26. We used optimisation level 3 and the compiler and linker from [WASI SDK 33](https://github.com/WebAssembly/wasi-sdk/releases/tag/wasi-sdk-33) for the standalone SIMD modules. A temporary arm64 Blood 0.0.22 client calling the same function body directly also matched all 295,992 colour bytes. For that native comparison we removed the export annotation in the temporary copy so the host could make a direct Blood call. The checksum filenames identify the shot and image width. These are local checks of a narrow set of inputs. The project compiler pin stays at 0.0.22.

## What changed at the same settings?

We rendered the same 12 snapshots at two sizes using three existing settings. All 72 pairs matched v1.2.3 byte for byte in **both** the linear floating-point images and the developed PNGs. Six additional pairs matched at 1920 × 1200. These comparisons cover the shots here. The [unit tests](../../render/visibility_tests.blood) also check ray distances near silhouettes, clipping, light cards and the object index.

| Shot · setting | v1.2.3, s | Earlier, s | Median paired time saved | v1.2.3 peak MiB | Earlier peak MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Crown · Preview | 0.269 | 0.201 | 23.5% | 135 | 103 |
| Crown · Standard | 1.911 | 1.404 | 23.4% | 449 | 267 |
| Crown · Final | 5.552 | 3.972 | 27.5% | 660 | 475 |
| Collision · Preview | 0.190 | 0.131 | 27.1% | 121 | 90 |
| Collision · Standard | 1.187 | 1.016 | 15.3% | 405 | 228 |
| Collision · Final | 3.639 | 2.960 | 16.2% | 518 | 333 |

These are the [earlier repeat timings](results/time-repeat.tsv), collected without other project jobs, before the filter change. Total time fell in 70 of 72 pairs. The largest saving came from preparing the surface and lights. For example, the median for Final on the crown fell from 1.83 s to 0.46 s. Two individual collision measurements took longer overall, one on Standard and one on Final. Peak memory used a separate measurement at 1920 × 1200.

### What varied between the two runs?

The [first run](results/time-summary.tsv) overlapped compilation. It also showed 70 of 72 pairs finishing sooner overall, with median paired savings of 7.7–24.7% across the six comparisons. Fast took 0.528 and 0.594 times Standard, and Detail took 1.97 and 1.91 times Final. The [planned repeat](REPEAT.md) retained all 432 jobs, even the warm-ups. The job order, worker counts, marker and voxel counts, and the PFM and PNG checksums all matched. An isolated project workload still leaves other system activity and temperature uncontrolled. For example, the crown on Detail ranged from 3.36 to 10.31 s on the first run and 5.51 to 11.10 s on the repeat.

**The camera alone sometimes slowed down.** This stage includes tracing and spatial filtering. On the first run its median time on the collision rose from 67 to 73 ms on Preview and from 2.15 to 2.43 s on Final. On the repeat, the median rose from 1.13 to 1.18 s on Standard for the crown and 0.87 to 0.89 s on Standard for the collision. That matters for a changing camera with fixed geometry.

Pairing individual observations before taking medians gives the [camera ratios](results/camera-ratios.tsv) below. The numerator is the camera time before the new filter and the denominator is v1.2.3. A value above one means slower. On the repeat, Standard was slower on both shots in both orders. The collision on Final had a slightly higher paired ratio even though the unpaired median decreased. These small samples and changing loads limit the comparisons.

| Shot · setting | First | Repeat | Repeat, forward | Repeat, reverse | Faster on repeat |
| --- | ---: | ---: | ---: | ---: | ---: |
| Crown · Preview | 0.815 | 0.847 | 0.842 | 0.850 | 11/12 |
| Crown · Standard | 1.003 | 1.085 | 1.057 | 1.103 | 2/12 |
| Crown · Final | 0.972 | 0.967 | 0.967 | 0.961 | 8/12 |
| Collision · Preview | 1.071 | 0.892 | 1.042 | 0.873 | 8/12 |
| Collision · Standard | 0.978 | 1.062 | 1.062 | 1.065 | 3/12 |
| Collision · Final | 1.112 | 1.016 | 1.041 | 0.950 | 6/12 |

### Would small tiles speed up Standard?

We compared the current 128-pixel runs with an [experimental 16 × 8 tile](tiles/order.blood.in). [Physically Based Rendering](https://pbr-book.org/4ed/Introduction/pbrt_System_Overview) describes grouping nearby camera rays in tiles. Both implementations here use the same prepared view, sample positions, 128-pixel tasks and storage cap. The test includes tracing and filtering. It omits reconstruction, tone mapping and file operations.

The [plan](tiles/PLAN.md) required at least 5% median paired savings and four wins out of six on **both** shots to continue. [All 12 measured pairs](tiles/results/screen.tsv) matched in linear RGB. The tiled version took 1.3% longer on the crown with three wins and 2.6% less time on the collision with four wins. It [missed the threshold](tiles/results/tile-time.tsv) on both shots, so we kept the original runs and skipped the second stage. This test leaves the cause of the camera slowdown open.

### How the renderer saves work

* [Surface fitting](../../fluid/surface.blood) processes up to four markers from the same spatial bin together. Each fit visits its neighbours in the original order. [Fairing](../../fluid/fairing.blood) reuses workspace storage, processes independent regions in parallel and sums cut volumes in order. A scalar path covers cases that cannot use this storage.
* The [camera](../../render/camera.blood) writes disjoint runs directly into RGB. When guide images are needed, [temporary storage](../../render/aov.blood) holds up to 131,072 pixels at a time. Full-frame beauty, normal, depth, albedo, variance and sample-count buffers still scale with resolution. The [spatial filter](../../render/denoise.blood) uses scratch storage across passes. For animation, [render into an existing linear buffer](../../API.md#reusable-animation-buffers) to avoid a new return vector and guide images on each frame. The [viewer](../../demos/viewer/main.blood) also reuses the display image and keeps geometry across camera changes.
* The [spatial filters](../../render/denoise.blood) use five double-precision squarings for the default normal weight. [A separate experiment](weights/README.md#isolating-the-filter) measures how much this saves during filtering and over a full camera exposure.
* [Occlusion and internal chord queries](../../render/volume.blood) use the same first intersection as shading and skip reconstruction of unused normals. [Transport](../../render/light.blood) can defer an occluded opaque background shader. Glass, meshes, instances and visible reflection cards need their full visibility rules. An earlier trial doing more work to defer card shading was dropped.

The distinction between visibility and a complete surface interaction is described in [Physically Based Rendering, 4th ed.](https://pbr-book.org/4ed/Shapes/Basic_Shape_Interface). [Ray Tracing of Signed Distance Function Grids](https://jcgt.org/published/0011/03/06/) discusses trilinear voxel intersections. Here the scalar lattice stores density and the renderer checks extrema of the ray cubic. [Schied et al.](https://research.nvidia.com/labs/rtr/publication/schied2017spatiotemporal/) describe variance-guided reconstruction. This comparison uses **spatial** passes only. Every time, error and setting above comes from these local runs.

## Measurement details

The tables use `break` for the crown, `twist` for the collision, `before` for v1.2.3 and `shutter` for the working renderer in each test. `fine` means Final with the single lighter filter pass. A–B is the difference between the two high-sample estimates.

* The [v1.2.3 solver](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.2.3) generated the [positions](shoot/frames.blood) once at 8 mm spacing, six times per shot, 7 ms apart. The crown has 249,292 markers, the collision 179,852. [Studio lighting and material](shoot/studio.blood) are art directed. The main sequence has a fixed camera and uses neither secondary droplets nor temporal reuse. Fast and Standard share one surface. Detail and Final share another. All settings use the same radius and centring overrides, shadow floor and shot-specific gain. Apart from Preview we set five surface smoothing passes. See [the complete parameters](shoot/main.blood).
* We set out the [plan](PLAN.md), froze the inputs and examined [19 settings](results/development.tsv) at 240 × 150 on frames 0, 2 and 4. We recorded the [choices](CHOICES.md) before scoring 1, 3 and 5. The initial framing used the whole sequence. These are neighbouring frames of two development shots, a limited test of generalisation.
* [Scoring](judge/main.blood) computes one RMS per frame across all RGB components and pixels, then averages over 1, 3 and 5. Linear RMS uses radiance after gain. Display RMS uses the same ACES-style transform and 8-bit encoding throughout. Edge RMS compares horizontal and vertical differences. `large_pct` counts components off by at least 16 levels. Change RMS compares the change in displayed error at each pixel across all five adjacent pairs including development frames. This includes moving shape differences and cannot isolate flicker. The [240](results/quality-240.tsv) and [640](results/quality-640.tsv) tables give each frame, including error against each reference separately.
* The [first run](results/timing.tsv) and [repeat](results/timing-repeat.tsv) use Blood 0.0.22 at optimisation level 3 on an Apple M2 Max with 12 workers. Per shot, setting and build we measured three frames in forward and reverse job order. Each process renders four times. The first uses a prepared view. The second grows refresh storage. We keep the last two, giving 12 measurements per row. The total includes surface refresh, light-grid construction, camera, spatial filtering, tone mapping and PNG encoding. It excludes simulation, disk I/O, PFM encoding and checksums. Both builds use the same public calls. The separate pooled PNG convenience method is tested independently.
* Time columns are medians. Ratios pair the same shot, frame, order and repetition before taking the median. Subtracting the displayed medians gives a different statistic. These are descriptive observations on one machine. There is no wall-clock assertion in the tests.
* [Memory](results/memory.tsv) is a separate 1920 × 1200 run of frame 3 for each original setting. Each number is a fresh process's maximum resident set, reported by Darwin `time -l` in bytes, rounded here to MiB. This includes the program, inputs and files being encoded. It does not measure the filter in isolation or a warmed sequence.

## Reproduce

From the repository root with [the pinned toolchain](../../API.md#installing-in-a-blood-project) and the v1.2.3 commit available locally, choose a fresh scratch directory. The first command after setup checks the saved tables alone, even in a shallow checkout. The remaining commands build isolated clients, rerender the shots and collect local measurements. Run the timing commands separately from other project jobs.

```sh
r=research/optics
out=$(mktemp -d)
export BLOOD_THREADS=12
sh "$r/report.sh" "$out/tables"
sh "$r/build.sh" "$out/bin"
mkdir "$out/frames"
for shot in break twist
do
    "$out/bin/before" sim "$out/frames" "$shot"
done
(cd "$out/frames" && shasum -a 256 -c "$OLDPWD/$r/FRAMES.sha256")
sh "$r/compare.sh" "$out/bin" "$out/frames" "$out/pictures"
for w in 240 640
do
    cmp "$out/pictures/quality-$w.tsv" "$r/results/quality-$w.tsv"
done
cmp "$r/results/references.tsv" "$out/pictures/references.tsv"
sh "$r/guide.sh" "$out/pictures/current" "$out/optics.html"
sh "$r/materials.sh" "$out/materials"
cmp "$r/results/materials.tsv" "$out/materials/measurements.tsv"
sh "$r/calibrate.sh" "$out/bin" "$out/frames" "$out/pictures/baseline" "$out/choices"
cmp "$r/results/development.tsv" "$out/choices/development.tsv"
sh "$r/orbit/build.sh" "$out/orbit-bin"
sh "$r/orbit/run.sh" "$out/orbit-bin" "$out/frames" quality "$out/orbit-q"
sh "$r/orbit/run.sh" "$out/orbit-bin" "$out/frames" timing "$out/orbit-t"
sh "$r/timing.sh" "$out/bin" "$out/frames" "$out/timing.tsv"
sh "$r/orbit/run.sh" "$out/orbit-bin" "$out/frames" buffers "$out/orbit-b"
sh "$r/orbit/build.sh" "$out/tile-bin" tiles
sh "$r/tiles/run.sh" "$out/tile-bin" "$out/frames" screen "$out/screen.tsv"
sh "$r/report.sh" "$out/local-tables" "$out"
# Peak memory and cold process timing use macOS time -l.
sh "$r/memory.sh" "$out/bin" "$out/frames" "$out/peak"
sh "$r/stills.sh" "$out/bin" "$out/frames" references "$out/high-sample"
sh "$r/stills.sh" "$out/bin" "$out/frames" timing "$out/full-size"
"$out/bin/measure" stills "$out/high-sample" "$out/full-size/up" > "$out/quality-1920.tsv"
cmp "$out/quality-1920.tsv" "$r/results/quality-1920.tsv"
```

The offline viewer embeds the 36 scored PNGs, the six [reference means](results/references.tsv) and the **recorded** timing, memory and error tables. It checks each image against its recorded checksum. In **Timing**, choose **Earlier** for the original repeat, **Replay** for a second run of that renderer or **New filter** for the latest build. **Stage** switches both tables between frame, setup and camera times. Images, errors and earlier memory measurements stay fixed. Switch between frames 1, 3 and 5, or toggle Reference to see the higher-sample image at the same scale. The local report separately calculates your machine's 640 × 400 and camera timings and checks the ten central camera images against your fixed shots. The full-size examples are in `$out/full-size/up`. The [review of stills](STILLS.md) explains why those timings include file I/O.

Use `sha256sum` in place of `shasum -a 256` on Linux. Across compiler versions and architectures, first check the positions and compare both builds on that host. A change in the last bit can alter a later stochastic path. The study keeps data tables and seven example images in the tree. All other frames, binaries and the offline viewer can be regenerated.
