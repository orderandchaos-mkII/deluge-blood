# Deluge demos

Run these commands from the repository root with Blood 0.0.22 and Clang. The demos are independent clients of the packages in `fluid/` and `render/`. Generated files stay outside the source tree in ignored output directories.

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

Measure a collapsing column against the experiment described in the [validation section](../README.md#3-validation-against-a-collapsing-column). The arguments are cells per base width, sample count and transfer mode. Use a numeric FLIP fraction, `0` for PIC, or `apic`.

```sh
mkdir -p .work/dam
tools/blood build dam.main --opt 3 -o .work/dam/measure
for transfer in 0.98 apic
do
    for n in 12 24 48
    do
        .work/dam/measure "$n" 120 "$transfer" summary > ".work/dam/$transfer-$n.csv"
    done
done
```

The `summary` flag prints a validation row to standard error while standard output carries the full CSV. Add `pool` for parallel particle updates. Each CSV includes the leading marker position, column height, volume, energy and pressure residuals. Elapsed time is machine dependent.

## Elevator

A slow-motion surge drives a pivoting chair, airborne droplets and wall deposits. The default render writes a silent 24-second movie to `output/Deluge.mp4`. Install FFmpeg with libx264 or set `FFMPEG` to its executable path.

```sh
demos/elevator/render.sh
```

The set renders from geometry. To project a local background, supply `demos/elevator/reference/01.png`. To add audio, pass a local WAV as the first argument to the script. The background plate and audio are excluded from the repository.

```sh
WIDTH=480 SAMPLES=1 DETAIL=1.2 demos/elevator/render.sh
```

The defaults are `WIDTH=960`, `SAMPLES=6` per pixel and `DETAIL=2.14` surface samples per cell. Choose a width divisible by 32 for even 16∶9 dimensions. Set `KEEP_CACHE=1` to keep the simulation and frame sequence under the take directory printed at startup. The optional `demos/elevator/contact.sh` command uses FFmpeg with drawtext and a monospace font to extract a contact sheet from the local movie.

## Showcase clips

Four scenes exercising 6-DOF rigid-body splash coupling, non-Newtonian Carreau vs. Bingham rheology, surface-tension capillary crowns, and HDR sunset `SkyMap` + tonemap (`Clamp`/`Reinhard`/`ACES`/`AgX`) wipes (plus 16-bit PNG & HDR `.pfm` export).

```sh
mkdir -p .work .work/showcase_frames output/showcase
tools/blood build showcase.main --opt 3 -o .work/showcase
.work/showcase hero output/showcase/hero 96 960 540 2
.work/showcase rigid    .work/showcase_frames/01-rigid    96 960 540 6
.work/showcase rheology .work/showcase_frames/02-rheology 96 960 540 6
.work/showcase tension  .work/showcase_frames/03-tension  96 960 540 6
.work/showcase hdr      .work/showcase_frames/04-hdr      96 960 540 6
demos/showcase/encode.sh .work/showcase_frames output/showcase
```

## Interactive terminal viewer

Live truecolor half-block (`▀`) Deluge + Optics studio powered by Blood's `pkg/tui` (zero C sources). Use `Space` to step, `m` to cycle liquids, `t` to cycle tonemappers, `a`/`d` to orbit, `r` to reset and `q` to quit.

```sh
tools/blood build viewer.main --opt 3 -o .work/viewer
.work/viewer
```

## C11 shared library & GPU shaders

Build a self-contained native C shared library with auto-generated C11/C++11 header (static size/alignment assertions included):

```sh
tools/blood build deluge.cabi --emit cdylib --emit-header .work/deluge.h -o .work/libdeluge.dylib
```

See [`extras/gpu/`](../extras/gpu/) for single-source `@derive(abi.C, abi.Metal, abi.Wgsl, abi.Hlsl)` shader structs and linear-handle `gpu.Gpu` compute dispatch.
