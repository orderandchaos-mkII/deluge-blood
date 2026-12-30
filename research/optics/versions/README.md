# Keep the compiler fixed for a shot

[Frame measurements](../results/compilers.tsv) · [Native comparison](run.sh) · [WebAssembly spot check](../README.md#how-portable-were-the-pixels) · [Migration notes](../../../API.md#blood-0026)

Changing compiler versions can change a finished render, even when the marker positions come from the same file. This matters for distributed rendering, resuming a shot or comparing two versions of the library.

We used Blood 0.0.22 and 0.0.26 at optimisation level 3 on the same M2 Max. The two builds used matching verification packages and three workers. Each build rendered the crown and the collision at frames 1, 3 and 5, with all [six recipes](../README.md#choosing-the-exposure) at two sizes. We held the marker files, camera programme and sampling seeds fixed. These are checks on known images.

| Test | Linear PFM matches | PNG matches |
| --- | ---: | ---: |
| v1.2.3 recipes against current, both on 0.0.22 | 72/72 | 72/72 |
| v1.2.3 recipes against current, both on 0.0.26 | 72/72 | 72/72 |
| Current on 0.0.22, three workers against four | 72/72 | 72/72 |
| Current on 0.0.22 against 0.0.26, both with three workers | 0/72 | 32/72 |
| Current on 0.0.22, macOS against Linux on ARM64 | 72/72 | 72/72 |

For each compiler we rendered Fast, Detail and the lighter Final filter on v1.2.3 by [setting the same parameters](../shoot/tuning.blood). We compared both files byte for byte. We then [read](main.blood) each pair of current PFM files and decoded both PNGs separately. This includes differences introduced during development and avoids recomputing both displays with a single toolchain. Both versions of the scorer returned the same table.

* **240 × 150.** 363 of 1,296,000 pixels changed in the PNGs.
* **640 × 400.** 2,395 of 9,216,000 pixels changed.
* Across both sizes, 2,689,511 of 31,536,000 linear channels differed numerically. After development, 3,862 channels differed. The pooled display RMS difference was 0.0631 on a 0–255 scale. A single channel differed by as much as 145 levels, in frame 5 of the collision at 640 × 400 with the single-pass Final filter. A small average can hide an isolated bright pixel.

**Operating system check.** We repeated the [72 pairs on Linux ARM64](../results/arm64.tsv) using an Ubuntu 24.04 container on this same computer, Clang 18.1.3 and two workers. We checked the compiler archive against the SHA-256 in the [CI workflow](../../../.github/workflows/ci.yml). The Linux build reproduced the corresponding macOS three-worker images byte for byte, and both Linux builds agreed within each recipe. This covers one processor architecture. We did not compare speed across systems.

The comparison between Blood versions changes the toolchain as a whole. It does not identify which compiler or library operation caused a difference, establish that one compiler is more accurate, or cover other machines. Keep the compiler fixed across frames and evaluate code changes within a build.

## Reproduce

Use the [frozen markers](../README.md#reproduce) from v1.2.3 with Blood 0.0.22. Set `out` to that study directory, with the original 12 files under `$out/frames`, and `blood26` to the absolute path of an installed Blood 0.0.26 executable. On Apple silicon with Apple Clang 16, use the same [compiler wrapper](../../../tools/blood) for the second build by exporting `BLOOD_CC="$PWD/tools/clang-darwin"` and `BLOOD_OBJ_CACHE=0`.

```sh
r=research/optics
sh "$r/build.sh" "$out/bin22"
OPTICS_BLOOD="$blood26" sh "$r/build.sh" "$out/bin26"
sh "$r/versions/run.sh" "$out/bin22" "$out/bin26" "$out/frames" "$out/versions"
cmp "$out/versions/compilers.tsv" "$r/results/compilers.tsv"
```

The last comparison requires reproduction of these native images. The script runs the 72 image pairs on each compiler and checks agreement of both scorers. The three versus four worker check also used the [original pictures](../compare.sh), rendered with four workers. The compatibility build uses an [isolated test dependency](verify-0.0.26.lock) and leaves the workspace lock unchanged.

To check a second ARM64 system, copy the exact marker files there and build with 0.0.22 on each host. These are the current images used for the operating system comparison. The Mac images are already under `$out/versions/first` after the run above.

```sh
mkdir "$out/linux"
export BLOOD_THREADS=2
for width in 240 640; do
    for frame in 1 3 5; do
        for shot in break twist; do
            for mode in preview fast standard final fine detail; do
                "$out/bin22/shutter" "$out/frames" "$out/linux" "$shot" "$frame" "$width" "$mode" 1
            done
        done
    done
done
```

Bring both sets of images together and use `"$out/bin22/versions" "$out/versions/first" "$out/linux"` to regenerate the [numeric differences](../results/arm64.tsv). The scorer compares values. We also used `cmp` on every corresponding file for the byte comparisons.
