# Deluge

A slow-motion, single-camera fluid shot built with [Blood](https://blood-lang.org/) and Blender. The solver works in metres and seconds. At 144 simulation frames per second and a 24 fps delivery rate, one second of flow takes six seconds on screen.

## Solver

The native Blood library emits markers from a moving gate and two side returns, transfers momentum to a staggered grid, solves a pressure equation against the set and moves the markers with a FLIP/PIC blend. The surfacer uses the local covariance of neighbouring markers to resolve thin sheets. OpenVDB extracts the contour, and a second Blood pass transfers motion to its vertices.

Build with Blood 0.0.22 and Python 3. The local launcher handles the Apple Clang 16 stack probe incompatibility on Apple Silicon without modifying the installed toolchain.

```sh
python3 tools/build.py
(cd fluid && ../tools/blood test)
```

The numeric tools use NumPy, zstandard, OpenVDB and OpenImageIO, all present in the Python distribution bundled with Blender 5.3. On a Mac with that installation, try a coarse camera test in the project root.

```sh
PY=/Applications/Blender.app/Contents/Resources/5.3/python/bin/python3.13
"$PY" tools/simulate.py --h .06 --out .work/preview
"$PY" tools/inspect_take.py .work/preview
"$PY" tools/surface.py .work/preview 72
```

Open `.work/preview/blocking.png` to check timing. The diagnostic shows projected marker coverage and omits foreground occluders. The solver runs independently of the local reference frames. No film frames, music, binary toolchains or baked caches are distributed here.
