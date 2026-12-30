# Deluge demos

Run these commands from the repository root with Blood 0.0.22 and Clang. The demos are independent clients of the packages in `fluid/` and `render/`. Generated files stay outside the source tree in ignored output directories.

## Reproduce the measurements

Run [`tools/measure.sh`](../tools/measure.sh) with a new directory to measure the current checkout. The `transfer` option saves 75 CSV files for the [fixed-width study](../docs/TRANSFER.md), including filter settings, marker placement, time steps, wave amplitude and collapsing columns. The `stability` option builds two Blood drivers for the [long wave and pressure study](../docs/STABILITY.md#reproduction) and saves twelve CSV files. The `surface` option saves 38 CSV files for the [earlier tests](../docs/FREE_SURFACE.md#reproduction) on pools, waves, drops and cavities. The full run also records column histories, station plots, square reservoirs, seed trials and moving-image errors. It can take hours. Choose one of the commands below or run an individual experiment.

```sh
tools/measure.sh .work/accuracy-results accuracy
tools/measure.sh .work/transfer-results transfer
tools/measure.sh .work/stability-results stability
tools/measure.sh .work/surface-results surface
tools/measure.sh .work/results
```

The `accuracy` group generates 56 nonlinear reference runs and 96 channel and square-tank files from the [accuracy study](../docs/ACCURACY.md). The `full` run includes them under `accuracy/`. Download the [v1.2.1 measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip) for both solver revisions, the vortex tests and the alternative methods, or open the [offline comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Comparison.html) locally to explore the waves and splash renders.

The [v1.1.2 measurements](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Measurements.zip) compare v1.1.1 and v1.1.2 using the same drivers. Download the [interactive charts](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.2/Deluge-v1.1.2-Comparison.html) and open them locally to compare wave amplitude, peak speeds and pressure errors. The [v1.1.1 measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.1/Deluge-v1.1.1-Measurements.zip) contains paired results for both solver versions, including the additional column seeds. The [v1.1.0 measurement archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Measurements.zip) covers the [release audit](../docs/AUDIT.md), including the 1.0.1 controls and the release elevator logs. Repeating the current library measurements does not require a background image or video encoder. Elapsed times depend on the machine and its workload.

## Materials

A falling drop lands in a shallow pool. Three runs use the same initial velocities, camera and 1 cm grid with different kinematic viscosities. The optional `matrix` argument renders each simulation with all three optical materials. File names give the motion first and the appearance second.

```sh
mkdir -p .work
tools/blood build materials.main --opt 3 -o .work/materials
.work/materials preview output/preview
.work/materials fast output/fast
.work/materials standard output/standard
.work/materials final output/materials matrix
.work/materials detail output/detail
```

All five choices render 640 × 400 pixels with the same simulation. `preview` uses one ray and a coarse surface. `fast` traces two rays on Standard geometry. `detail` uses the Final surface and spends more rays on reflections. Add `matrix` to any command to render all nine combinations of motion and material. The `final` matrix includes the three README stills. The render timer includes the floor lights, camera, development and PNG encoding. It stops before disk I/O. See the [render comparisons](../research/optics/README.md). This demo needs no external assets.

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

Use `.work/dam/measure filtered 12` for a water column with FLIP fraction and filter strength both set to one. The command accepts 12, 24 or 48 cells per base length and reports both the eight-cell slice and the square reservoir. The last column records whether all five measurements lie within the [existing bands](dam_break/verify.blood).

## Standing waves

Compare [hydrostatic balance and wave periods](../docs/FREE_SURFACE.md) against their analytical values. `pool` samples the centre, edge and corner of the surface layer in a tank at rest. `drift` tracks jittered water at three levels for five seeds.

`verify` checks 2% waves at 24 cells with gravity, surface tension and both together. It also checks a 16-cell capillary wave, a 48-cell gravity wave and a 3% capillary wave at 24 cells. The 32-cell gravity checks cover 32 periods with regular APIC markers, 16 with jittered APIC markers and eight with regular 98% FLIP markers. The capillary checks with regular APIC markers cover eight periods at 24 cells and sixteen at both 32 and 48 cells. Two filtered FLIP checks run for 40 periods at 32 cells, one with regular and one with jittered markers. They also bound phase, amplitude, mean height change and transverse motion. Every case checks the fastest marker.

A cell count runs all three modes at two amplitudes and writes a CSV. The default is 24. Use `amplitudes` for capillary waves at 1%, 3%, 4% and 6% of the channel length on grids with 24, 32 and 40 cells along the channel. The channel holds half a wavelength.

```sh
mkdir -p .work/waves
tools/blood build waves.main --opt 3 -o .work/waves/measure
.work/waves/measure verify
.work/waves/measure pool > .work/waves/pool.csv
.work/waves/measure drift > .work/waves/drift.csv
.work/waves/measure amplitudes > .work/waves/amplitudes.csv
for n in 8 12 16 24 32 48 64
do
    .work/waves/measure "$n" > ".work/waves/waves-$n.csv"
done
```

The [local speed check](../docs/FREE_SURFACE.md#standing-waves) repeats the 2% gravity wave with four limits on the time step. It measures how many markers simultaneously exceed twice the reference speed. Use `32`, `48` or `64` cells.

```sh
.work/waves/measure speeds 64 > .work/waves/speeds-64.csv
```

Use `cycles [cells] [periods] [mode]` to track [sustained motion](../docs/FREE_SURFACE.md#sustained-motion) at 2% amplitude. Each row reports the trough, crest and fastest marker over one theoretical period. Choose a multiple of eight from 16 to 64 cells, 1–16 periods and `gravity`, `capillary` or `combined`. The defaults are 24 cells, eight periods and all three modes.

```sh
.work/waves/measure cycles 32 > .work/waves/cycles-32.csv
.work/waves/measure cycles 32 16 capillary > .work/waves/capillary-32.csv
.work/waves/measure cycles 64 12 gravity > .work/waves/gravity-64.csv
```

The [sampling experiment](../docs/FREE_SURFACE.md#transfer-and-marker-placement) changes the transfer method, marker placement or both. Run `.work/waves/measure sampling > .work/waves/sampling.csv` for the nine additional eight-period cases. The regular APIC references are in `cycles 24` and `cycles 32`.

Use `sustained [cells] [periods]` for [long gravity waves](../docs/STABILITY.md#standing-waves). Choose 24, 32, 48 or 64 cells and up to 100 periods. The defaults are 32 cells and 40 periods. Each run compares APIC and 98% FLIP on a regular lattice and with jitter. Each row includes the number and depth of fast markers, transverse speed and an energy diagnostic. The `controls` command repeats 40 periods at 32 cells with additional seeds, amplitudes, channel widths and step limits.

```sh
.work/waves/measure sustained 32 100 > .work/waves/sustained-32.csv
.work/waves/measure controls > .work/waves/controls.csv
```

### Fixed-width transfer comparison

Use `transfer CELLS PERIODS SEED (apic|FLIP_FRACTION) FILTER [INTERVALS [A/L [MODE]]]` to vary marker placement and transfer independently. The channel width is one eighth of its length, so each refinement keeps the same physical tank.

- Choose 16, 32, 48 or 64 cells along the channel. Use 1–100 periods for `gravity` (default) or 1–16 for `capillary` and `combined`.
- Seed 0 gives a regular lattice. Any other unsigned seed selects stratified markers with jitter 0.72.
- Both the FLIP fraction and the filter strength range from 0 to 1. Set the filter to zero for APIC and for pure PIC (fraction 0).
- The time step is at most one period divided by `INTERVALS` (48–768, default 192). The solver may take smaller steps. The amplitude ratio ranges from 0.005 to 0.03 and defaults to 0.02.

```sh
.work/waves/measure transfer 32 100 0 apic 0 > .work/waves/apic.csv
.work/waves/measure transfer 32 100 0 0.98 0 > .work/waves/flip.csv
.work/waves/measure transfer 32 100 0 1 1 > .work/waves/filtered.csv
.work/waves/measure transfer 32 16 0 1 1 192 0.02 combined > .work/waves/combined.csv
```

The first 18 columns match `sustained`. The last seven give the FLIP fraction, filter strength, maximum RMS transverse speed, minimum and maximum change in mean marker height, harmonic amplitude and wrapped phase in cycles. Peak and RMS speeds use the reference surface speed. Height is in cells. A positive phase means a lead. Read [how to interpret the measurements](../docs/TRANSFER.md) before comparing runs.

### Still water, a nonlinear reference and square tanks

Use the same executable built above. The initial surface is level. The first example starts with zero velocity. In the others the standing wave starts with its maximum linear velocity.

```sh
.work/waves/measure balance 32 93871 filtered
.work/waves/measure reference 24 100 768 0.02 > .work/waves/reference.csv
.work/waves/measure modes 32 2 6791 apic
```

* `balance CELLS SEED METHOD` follows the channel for one gravity period. It reports the initial pressure-head error in cells and peak, RMS and final motion in m/s. Use 16, 32, 48 or 64 cells.
* `reference NODES PERIODS INTERVALS A/L` solves a two-dimensional gravity wave in double precision. Use 8–32 nodes, 1–100 periods, 96–1536 RK4 steps per period and a relative amplitude between 0.0001 and 0.03. Compare the same window and amplitude in `transfer`. The [derivation and convergence checks](../docs/ACCURACY.md#how-much-lag-is-physical) describe the scope of the reference.
* `modes CELLS DEPTH_QUARTERS SEED METHOD` runs four modes in a 16- or 32-cell square tank, with depth 1, 2 or 3 quarters of its side. The period ratio uses the first and third crossings. A zero indicates missing crossings. The harmonic amplitude and phase cover the second period. The speed ratio uses the fastest point of the corresponding linear solution.

For `balance` and `modes` use `apic`, `flip` (98%) or `filtered` (100% FLIP and full filter). A seed of zero selects a regular lattice. Nonzero seeds use stratified jitter of 0.72. See the [study](../docs/ACCURACY.md) for the measured limits.

## Free drops

Measure [surface pressure and spurious motion](../docs/FREE_SURFACE.md#drops-and-cavities) on a sphere and compare the oscillation period of a stretched drop with the small-amplitude prediction. `verify` checks 24 pressure jumps, 48 shape trials, twelve cavities at 96, 128 and 192 cells per radius, eight pairs of cylinders, a drop initially at rest and a stretched drop. `jump`, `rest` and `oscillate` write CSV data. `shapes` tests all four placements of a sphere and a cylinder, each filled with liquid or cut out of it. The cavity reverses the pressure difference. The cylinder has just one curved direction. Omit the optional radius in cells for the full sweep. The standard sweep ends at 24 cells per radius and can take several minutes.

`offsets` repeats the pressure measurement with two new translations and a different random seed. Radii 7, 10, 14, 18 and 20 include both shapes. Radii 28, 32, 40, 64, 80, 96, 128 and 160 use cylinders alone to limit memory use. Pass a radius to isolate one case or omit it for all 144 trials.

`fine` measures cylindrical cavities with the same four marker placements as `offsets`. Choose a radius of 192, 224, 256, 320 or 384 cells, or omit it for all 20 trials. The largest grids require considerably more memory. The physical span of the cylinder shrinks with the cell size.

Use `width` for [cylindrical cavities](../docs/STABILITY.md#fixed-size-cavities) in the same physical box at every resolution. Choose 16, 24, 32, 48, 64, 96, 128, 160, 192 or 256 cells per radius, or omit the argument to run all 40 trials. Use `pair` for [neighbouring cylinders](../docs/STABILITY.md#neighbouring-cylinders) separated by 2–48 cells of air. Choose 32, 64 or 96 cells per larger radius, or run all three. Each pair yields a row for each cylinder. The peak speed covers the whole pair.

```sh
mkdir -p .work/drops
tools/blood build drops.main --opt 3 -o .work/drops/measure
.work/drops/measure verify
.work/drops/measure jump > .work/drops/jump.csv
.work/drops/measure shapes 8 > .work/drops/shapes.csv
.work/drops/measure offsets > .work/drops/offsets.csv
.work/drops/measure fine 192 > .work/drops/fine-192.csv
.work/drops/measure width 96 > .work/drops/width-96.csv
.work/drops/measure pair 32 > .work/drops/pair-32.csv
.work/drops/measure rest 12 > .work/drops/rest.csv
.work/drops/measure oscillate 12 > .work/drops/period.csv
```

## Elevator

The published elevator footage, stills and technical showreel use v1.1.0. The v1.3.0 edit corrects the film title, chapter and captions while preserving the shot and soundtrack. New renders use the current solver. Set `OUTPUT` to a fresh path when keeping a downloaded film beside your own edit.

[*The Shining Elevator*](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-v1.3.0-Elevator.mp4) opens with a four-second silent title. The brass dial turns and the doors open onto a 24-second slow-motion shot. The solver moves the chair about a pivot. Spray hits the walls and leaves a film. The render measures the wave’s approach to the camera to time the final wash. The default set uses [procedural architecture and materials](elevator/lobby.blood). The release uses a local background plate and a recording supplied for the elevator sequence. The source plate and audio tracks stay outside the repository. To project your own plate, place it at `demos/elevator/reference/01.png`.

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

The shot holds for 1.5 seconds. All times in the simulation logs start after the four-second title. The [camera gate](elevator/time.blood) measures how much of a 96 × 54 ray grid the wave covers near a shield 24 cm from the lens. It aligns the 1.2% crossing with 21 seconds into the shot (0:25 in the titled film) and keeps enough states to finish the remaining three seconds. The script captures 176–216 states at 192 Hz. A late or missing impact beyond that budget stops the take.

In the 32 mm release solve, the crossing came at sample 134.6367, about 0.701 seconds into the simulation. The last displayed exposure uses sample 154.9107. The full 176-state cache took 709 substeps and ended with 2,223,271 markers, representing 9.107 m³. The deposition pass logged 261,306 primary contacts and 4,095 spray impacts.

The script prints the take directory. Set `take` below to that directory. Each take contains the timing, measurement, deposition and camera cue files. [`frontpiece.sh`](elevator/frontpiece.sh) checks for 12 distinct images and writes the desktop and mobile layouts under `docs/`. The optional second argument saves the 12 unchanged PNGs in a ZIP. To produce just the layouts, omit the second argument and supply the frames directory, the 24-second shot or the 28-second film. The script detects the title from the frame count.

```sh
take=.work/your-take
demos/elevator/frontpiece.sh "$take/frames" output/stills.zip
```

To rebuild the README layouts without rendering the scene, extract the [twelve release stills](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Stills.zip) and pass the extracted `elevator/` directory to `demos/elevator/frontpiece.sh`. Keep the original frame numbers.

To assemble the titled film, use the 1920 × 1080 frames from the take. The [Blood title](reel/cards.blood) opens onto the held lobby frame. The final red wash fades to black. The optional English [visual descriptions](reel/elevator.vtt) follow the shot. The release recording fades over the last 1.25 seconds.

```sh
demos/reel/encode.sh elevator "$take/frames"
```

## Showreel

[Watch the 40-second technical reel](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.0/Deluge-v1.1.0-Showreel.mp4). It runs independently of the elevator film. Two crossing waves animate the [title graphics](reel/technical.blood). The first study starts at 0:04 and the closing card at 0:36. Each study has a short on-screen note. Select the English subtitle track for [visual descriptions](reel/description.vtt).

The four-second title plays in silence. An original electronic score generated with Sound pairs muted plucked strings with a soft bass pulse. Deluge and Optics produce no audio.

| Start | Study | What to watch |
| --- | --- | --- |
| 0:04 | Surface tension | The edge of the rising crown pulls into beads. |
| 0:08 | Buoyancy | Uneven pressure across the submerged faces lifts and turns the crate. |
| 0:12 | Viscosity | The red Carreau fluid thins under shear. The amber model approximates a yield stress with a [capped Bingham law](../API.md#viscosity-and-shear). |
| 0:16 | Two liquids | Blue has a density of 1,350 kg/m³ and gold 680 kg/m³. Both carry their own pigment. |
| 0:20 | Whitewater | Spray returns to the surface as foam or plunges below as bubbles. |
| 0:24 | Caustics | The moving surface focuses light onto the tiled floor. |
| 0:28 | Dynamic range | Compare bright reflections under Clamp, Reinhard, the ACES fit and AgX. |
| 0:32 | Denoising | Compare the normal and depth guides, the raw exposure and the filtered result. |

[Download the side-by-side comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.1.1/Deluge-v1.1.1-Comparison.html) and open the HTML file in a browser to switch between v1.1.0 and v1.1.1 at five points in the surface-tension study.

Build the studies and render a single test image. The last argument `still` traces just the scene’s selected pose. A positive integer instead renders at that frame stride while advancing the full simulation.

```sh
mkdir -p .work
tools/blood build showcase.main --opt 3 -o .work/showcase
.work/showcase tension output/stills 96 960 540 6 still
```

To reproduce the [splash comparison](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Comparison.html), hold the camera, seed, material, sample count and time step limits fixed. Each command writes frames 1, 29, 57, 85 and 96. In order, the transfers are APIC, 98% FLIP and fully filtered FLIP. The 96 frames cover 200 ms of simulated time. Each run reports the minimum marker clearance from the sides and ceiling in cells and the largest number of marker centres outside the frame. These measurements include skipped frames.

```sh
for scene in tension tension-flip tension-filtered
do
    .work/showcase "$scene" ".work/renders/$scene" 96 960 540 12 28
done
```

For the full technical reel, render 96 frames at 1920 × 1080 for each study. The [Blood editor](reel/) draws the graphics, adds notes and animates the transitions. FFmpeg rasterizes text and encodes both films. It needs `drawtext`, libx264, WebVTT and the `mov_text` encoder. Set `FONT_SERIF`, `FONT_SANS`, `FONT_BODY` and `FONT_LABEL` to installed font paths if the macOS or DejaVu defaults are unavailable.

```sh
for scene in tension rigid rheology multiphase whitewater caustics hdr aov
do
    .work/showcase "$scene" ".work/studies/$scene" 96 1920 1080 20
done
demos/reel/encode.sh studies .work/studies
```

Both edits start with four seconds of silence. To add sound, pass a local WAV as a third argument. Its first sample lands at 0:04. Supply 24 seconds for `elevator` or 36 seconds for `studies`. The encoder pads a shorter recording with silence and trims a longer one. Omit the WAV to make a silent film.

| Edit | Default file under `output/showcase/` | Frames | Chapters | Description cues |
| --- | --- | ---: | ---: | ---: |
| `elevator` | `Deluge-v1.3.0-Elevator.mp4` | 672 | 2 | 7 |
| `studies` | `Deluge-v1.3.0-Showreel.mp4` | 960 | 10 | 10 |

Set `OUTPUT` to change the destination. Blood streams the edit to FFmpeg. Set `KEEP_CACHE=1` to keep a second set of PNGs with the graphics baked in. Before installing the film, the encoder checks the frame sequence, decodes the visual descriptions and verifies the audio timing when present.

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

Open `.work/preview/index.html` in a WebGPU browser on a secure origin such as localhost. You can also [download a self-contained example](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.3.0/Deluge-WebGPU.html). Drag or focus the canvas and use the arrow keys. Orbit starts and pauses automatic rotation. Reset returns to the opening view. The CPU has already simulated 180 ms of a collapse. The GPU renders the captured density field from the selected angle. The exporter writes the individual shaders alongside the page for inspection.

## Interactive terminal viewer

The terminal viewer uses Blood’s `pkg/tui` and truecolour half-blocks. Use `p` to play or pause, `Space` to advance two substeps, `m` to cycle liquids, `t` to cycle tone curves, `a`/`d` to orbit, `r` to reset and `q` to quit. The viewer has its own illustrative material settings.

Pause and press `v` or select the quality button to cycle through Preview, Fast, Standard, Final and Detail on the same frame. This viewer starts at 1.25 surface samples per cell edge for Preview. [Fast and Detail](../research/optics/README.md) share the Standard and Final surfaces respectively. Within each pair the viewer can retrace without reconstructing. Orbiting, resizing and changing the liquid also reuse the paused surface. A tone change uses the existing linear image. Advancing or resetting builds a new surface.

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
