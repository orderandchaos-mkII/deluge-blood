# Deluge demos

Run these commands from the repository root with Blood 0.0.22 and Clang. The demos are independent clients of the packages in `fluid/` and `render/`. Generated files stay outside the source tree in ignored output directories.

## Reproduce the measurements

Run [`tools/measure.sh`](../tools/measure.sh) with a new directory to repeat the [numerical audit](../docs/AUDIT.md) in a single command. It builds the Blood drivers, then records the column histories, station plots, square reservoirs, seed trials, level pools, standing waves, drop tests and moving-image errors. The complete run can take hours. The shorter commands below also work independently.

```sh
tools/measure.sh .work/results
```

The [measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Measurements.zip) also includes the 1.0.1 controls and the release elevator logs. Repeating the current library measurements does not require a background image or video encoder. Elapsed times depend on the machine and its workload.

## Materials

A falling drop lands in a shallow pool. Three runs use the same initial velocities, camera and 1 cm grid with different kinematic viscosities. The optional `matrix` argument renders each simulation with all three optical materials. File names give the motion first and the appearance second.

```sh
mkdir -p .work
tools/blood build materials.main --opt 3 -o .work/materials
.work/materials preview output/preview
.work/materials standard output/standard
.work/materials final output/materials matrix
```

All three presets render 640 × 400 pixels. The preview saves rendering work while keeping the physics identical. The final command reproduces the three README stills and six cross-comparisons. This demo needs no external assets.

## Dam break

Compare the water preset and the original inviscid control with the [measured column](../docs/AUDIT.md#collapsing-column-experiment). The full check runs both transfers at 12, 24 and 48 cells per base width. It compares serial and pooled output at every sample and checks the final checkpoint. Omit `full` for just the two coarser grids.

```sh
mkdir -p .work/dam
tools/blood build dam.main --opt 3 -o .work/dam/measure
.work/dam/measure verify full
```

To write all twelve CSV histories, run this loop. The first three arguments are cells per base width, intervals and transfer. A numeric transfer is the FLIP fraction, so `0` selects PIC. The `water` flag selects the preset. Omitting it runs the inviscid control. Add `pool` to enable parallel updates.

```sh
for transfer in 0.98 apic
do
    for n in 12 24 48
    do
        .work/dam/measure "$n" 120 "$transfer" summary > ".work/dam/inviscid-$transfer-$n.csv"
        .work/dam/measure "$n" 120 "$transfer" water summary > ".work/dam/water-$transfer-$n.csv"
    done
done
```

The `summary` flag prints a row to standard error. Standard output carries the full CSV, including front and height estimates, marker count, nominal volume, energy, solver residuals and elapsed time.

Use `.work/dam/measure span > .work/dam/square.csv` to repeat the [fixed-width experiment](../docs/AUDIT.md#square-reservoir). The water preset runs in a square reservoir at each resolution. Append `12`, `24` or `48` after `span` to run just that grid. The largest case advances 1,769,472 markers. This study also records the median front across twelve equally wide strips and local counts in sixteen fixed cubes.

The [station comparison](../docs/AUDIT.md#station-by-station-comparison) uses the thin slice. It writes observed and predicted values to standard output and signed bias, mean absolute error, root mean square error and maximum absolute error to standard error. The optional path saves a chart.

The [inviscid comparison](../docs/AUDIT.md#inviscid-control-settings) runs all eight combinations of lattice or stratified placement, Euler or midpoint advection and cell-centred or subcell pressure boundaries for each transfer. The [seed study](../docs/AUDIT.md#sensitivity-to-marker-placement) repeats the square water cases for eight seeds and writes per-run measurements and summary statistics separately. Each command accepts `12`, `24` or `48`. With no resolution, `compare` uses 24 and `ensemble` runs all three. Specify a resolution for `factors`.

```sh
.work/dam/measure compare 48 .work/dam/column.svg > .work/dam/probes.csv 2> .work/dam/errors.csv
.work/dam/measure factors 24 > .work/dam/factors.csv
.work/dam/measure ensemble 12 > .work/dam/trials.csv 2> .work/dam/stats.csv
```

## Standing waves

Compare [hydrostatic balance and wave periods](../docs/AUDIT.md#level-pool-and-standing-waves) against their analytical values. `pool` samples the centre, edge and corner of the surface layer in a tank at rest. `verify` checks a standing wave at 24 cells with gravity, surface tension and both together. A cell count runs all three cases at two amplitudes and writes a CSV. The default is 24.

```sh
mkdir -p .work/waves
tools/blood build waves.main --opt 3 -o .work/waves/measure
.work/waves/measure verify
.work/waves/measure pool > .work/waves/pool.csv
for n in 8 12 16 24 32 48 64
do
    .work/waves/measure "$n" > ".work/waves/waves-$n.csv"
done
```

The [local speed check](../docs/AUDIT.md#local-wave-speeds) repeats the 2% gravity wave with four limits on the time step. It measures how many markers simultaneously exceed twice the reference speed. Use `32`, `48` or `64` cells.

```sh
.work/waves/measure speeds 64 > .work/waves/speeds-64.csv
```

## Free drops

Measure [surface pressure and spurious motion](../docs/AUDIT.md#free-drops) on a sphere and compare the oscillation period of a stretched drop with the small-amplitude prediction. `verify` is the fast regression check. `jump`, `rest` and `oscillate` write CSV data. `shapes` tests all four placements of a sphere and a cylinder, each filled with liquid or cut out of it. The cavity reverses the pressure difference. The cylinder has just one curved direction. Omit the optional radius in cells for the full sweep. The largest case has a 24-cell radius and can take several minutes.

```sh
mkdir -p .work/drops
tools/blood build drops.main --opt 3 -o .work/drops/measure
.work/drops/measure verify
.work/drops/measure jump > .work/drops/jump.csv
.work/drops/measure shapes 8 > .work/drops/shapes.csv
.work/drops/measure rest 12 > .work/drops/rest.csv
.work/drops/measure oscillate 12 > .work/drops/period.csv
```

## Elevator

[*The Shinning Elevator*](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Elevator.mp4) is a 24-second slow-motion shot. The solver moves the chair about a pivot. Spray hits the walls and leaves a film. The render measures the wave’s approach to the camera to time the final wash. The default set uses [procedural architecture and materials](elevator/lobby.blood). The release uses a local background plate and a recording supplied for the elevator sequence. The source plate and audio tracks stay outside the repository. To project your own plate, place it at `demos/elevator/reference/01.png`.

![The geometric set in four stages, from the empty brass and enamel lobby through the incoming wave and spray](elevator/lobby.jpg)

Install FFmpeg with libx264 or set `FFMPEG` to its path. This quick setting writes a silent 480-pixel-wide film. Pass a local WAV as the first argument for sound.

```sh
WIDTH=480 SAMPLES=1 DETAIL=1.2 OUTPUT=output/preview.mp4 demos/elevator/render.sh
```

The defaults are `WIDTH=960`, `SAMPLES=6`, `DETAIL=2.14` surface samples per cell, `CELL_MM=38` and `COAT_PPM=315` pixels per metre. Width must be a multiple of 32. For the settings used in the release, keep the cache and PNGs. This full run can take hours and needs several gigabytes of disk space.

```sh
WIDTH=1920 SAMPLES=28 DETAIL=2.4 CELL_MM=32 COAT_PPM=380 KEEP_CACHE=1 \
  OUTPUT=output/elevator.mp4 demos/elevator/render.sh
```

The [inlets](elevator/inlets.blood) and [floor profile](elevator/floor.blood) are art directed. The shot uses 23.6 m/s² downward acceleration, 99.5% FLIP, zero explicit viscosity and four surface smoothing passes. It illustrates the toolkit and uses no measured blood rheology.

The opening holds for 1.5 seconds. The [camera gate](elevator/time.blood) measures how much of a 96 × 54 ray grid the wave covers near a shield 24 cm from the lens. It aligns the 1.2% crossing with 21 seconds on screen and keeps enough states to finish the remaining three seconds. The script captures 176–216 states at 192 Hz. A late or missing impact beyond that budget stops the take.

In the 32 mm release solve, the crossing came at sample 134.6367, about 0.701 seconds into the simulation. The last displayed exposure uses sample 154.9107. The full 176-state cache took 709 substeps and ended with 2,223,271 markers, representing 9.107 m³. The deposition pass logged 261,306 primary contacts and 4,095 spray impacts.

The script prints the take directory. Set `take` below to that directory. Each take contains the timing, measurement, deposition and camera cue files. [`frontpiece.sh`](elevator/frontpiece.sh) checks for 12 distinct images and writes the desktop and mobile layouts under `docs/`. The optional second argument saves the 12 unchanged PNGs in a ZIP. To produce just the layouts, omit the second argument and supply either the frames directory or a 24-second movie.

```sh
take=.work/your-take
demos/elevator/frontpiece.sh "$take/frames" output/stills.zip
```

To rebuild the README layouts without rendering the scene, extract the [twelve release stills](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Stills.zip) and pass the extracted `elevator/` directory to `demos/elevator/frontpiece.sh`. Keep the original frame numbers.

## Showreel

[Download the 64-second film](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Showreel.mp4). A brass dial opens the title at 0:00, then the full elevator take plays from 0:04. Each study lasts four seconds. The closing card starts at 1:00. Select the optional English subtitle track for [timed visual descriptions](reel/description.vtt).

The title plays in silence. At 0:04 the elevator recording begins. In the standalone film the audio fades over the final 1.25 seconds. In the showreel the red wash fades to black over 18 frame intervals. The image stays black for four frames around 0:28, then the first study fades in. From 0:28 to 0:29.6, the elevator recording fades into low strings. An original orchestral score generated with Sound rises and recedes in four waves across the eight studies. The final chord trails off as the closing card appears. Deluge and Optics produce no audio.

| Start | Study | What to watch |
| --- | --- | --- |
| 0:28 | Surface tension | The edge of the rising crown pulls into beads. |
| 0:32 | Buoyancy | Uneven pressure across the submerged faces lifts and turns the crate. |
| 0:36 | Viscosity | The red Carreau fluid thins under shear. The amber model approximates a yield stress with a [capped Bingham law](../API.md#viscosity-and-shear). |
| 0:40 | Two liquids | Blue has a density of 1,350 kg/m³ and gold 680 kg/m³. Both carry their own pigment. |
| 0:44 | Whitewater | Spray returns to the surface as foam or plunges below as bubbles. |
| 0:48 | Caustics | The moving surface focuses light onto the tiled floor. |
| 0:52 | Dynamic range | Compare bright reflections under Clamp, Reinhard, the ACES fit and AgX. |
| 0:56 | Denoising | Compare the normal and depth guides, the raw exposure and the filtered result. |

Build the studies and render a single test image. The last argument `still` traces just the scene’s selected pose. A positive integer instead renders at that frame stride while advancing the full simulation.

```sh
mkdir -p .work
tools/blood build showcase.main --opt 3 -o .work/showcase
.work/showcase tension output/stills 96 960 540 6 still
```

For the full reel, use the 1920 × 1080 elevator frames retained above. Render 96 matching frames for each study. The [Blood editor](reel/) draws the title, animates the dial, adds the notes and makes the transitions. FFmpeg rasterizes text and encodes the film with eleven chapter marks. It needs `drawtext`, libx264, WebVTT and the `mov_text` encoder. Set `FONT_SERIF`, `FONT_SANS`, `FONT_BODY` and `FONT_LABEL` to installed font paths if the macOS or DejaVu defaults are unavailable.

```sh
for scene in tension rigid rheology multiphase whitewater caustics hdr aov
do
    .work/showcase "$scene" ".work/studies/$scene" 96 1920 1080 20
done
demos/reel/encode.sh "$take/frames" .work/studies
```

The encoder accepts an optional third argument for a local WAV mix. The default output is `output/showcase/Deluge-v1.1.0-Showreel.mp4` at 24 fps. Set `OUTPUT` to change it. Blood streams the edited frames directly to FFmpeg to save disk space. Set `KEEP_CACHE=1` for this command if you need a second set of PNGs with the titles and notes baked in.

The script checks that Blood completed the edit, decodes all 1,536 frames, checks all sixteen subtitle cues and verifies the audio length if present before installing the result.

### Denoising check

Use `showcase quality` for the [eight-frame visibility and noise experiment](../docs/AUDIT.md#temporal-reconstruction). It writes one CSV row per exposure and checks every newly revealed pixel. The change columns are zero on the first frame because it has no previous image.

```sh
mkdir -p .work
tools/blood build showcase.main --opt 3 -o .work/showcase
.work/showcase quality > .work/quality.csv
```

### Earlier studies

The [v1.0 film](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.0.1/Deluge-v1.0-Showreel.mp4) runs for 30.5 seconds at 960 × 540. Its [title and transitions](../docs/v1-showreel-contact.jpg), [glass, whitewater, multiphase and denoising studies](../docs/v1-clips-contact.jpg), [rigid-body, rheology, capillary and HDR studies](../docs/showcase-contact.jpg) and [spray and wetting sequence](../docs/contact-sheet.jpg) are available as contact sheets.

## Interactive WebGPU preview

```sh
mkdir -p .work
tools/blood build preview.main --opt 3 -o .work/preview-export
.work/preview-export .work/preview
```

Open `.work/preview/index.html` in a WebGPU browser on a secure origin such as localhost. You can also [download a self-contained example](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-WebGPU.html). Drag or focus the canvas and use the arrow keys. Orbit starts and pauses automatic rotation. Reset returns to the opening view. The CPU has already simulated 180 ms of a collapse. The GPU renders the captured density field from the selected angle. The exporter writes the individual shaders alongside the page for inspection.

## Interactive terminal viewer

The terminal viewer uses Blood’s `pkg/tui` and truecolour half-blocks. Use `p` to play or pause, `Space` to advance two substeps, `m` to cycle liquids, `t` to cycle tone curves, `a`/`d` to orbit, `r` to reset and `q` to quit. The viewer has its own illustrative material settings.

Press `e` to export a display PNG, linear PFM and surface OBJ at the current step in `.work/viewer-exports/`. The mesh uses the same sampled density field as the image. Exporting the same step again replaces those three files.

```sh
mkdir -p .work
tools/blood build viewer.main --opt 3 -o .work/viewer
.work/viewer
```

## Optional host bindings

[`deluge.cabi`](../extras/cabi/) is implemented in Blood. This command builds a shared library on macOS and generates a header for hosts that use the C11 ABI. Change the file extension to `.so` on Linux. The solver and renderer work independently of these bindings.

```sh
mkdir -p .work
tools/blood build deluge.cabi --emit cdylib --emit-header .work/deluge.h -o .work/libdeluge.dylib
```

To produce the [WebAssembly version](../API.md#optional-packages) on Linux, install Clang and LLD with the WebAssembly target and use the same Blood source. The release module requires SIMD128.

```sh
tools/blood build deluge.cabi --emit cdylib --target wasm32-unknown-unknown -o .work/deluge.wasm
```
