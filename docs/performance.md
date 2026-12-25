# What changes when the work is expressed in Blood?

This measurement isolates the first data-layout and scheduling revision relative to [ff5414e](https://github.com/orderandchaos-mkII/shinning-elevator-scene-in-blood/tree/ff5414e). Both builds use Blood 0.0.22 at `--opt 3` on the same Apple arm64 machine running macOS 14.6.1. The native pool reported 12 workers. The results describe these two builds and workloads. Later images use more shading and exposure samples.

## Particle transfer

The initial kernel indexed seven floats per particle and carried a redundant ID. The revised kernel borrows a vector of six-float `Particle` records. The append index is the ID. The `Transfer` enum selects one of PIC, FLIP with a fraction, or APIC. A choice of APIC cannot silently discard a user-specified blend fraction.

After the pressure solve, the grid becomes read-only. Each `par_for_chunks_mut` worker owns up to 4,096 particles. APIC computes its nine gradient entries per marker in a separate pass, before advancing any position. The serial path provides a numerical control.

Elapsed time in ms for the 24-cell dam break through sample 64, including measurements. Each case starts with 73,728 markers and takes 104 substeps. Odd runs use the table order, even runs reverse it.

| Trial | Packed serial | Typed serial | Typed pool |
| ---: | ---: | ---: | ---: |
| 1 | 1244 | 1101 | 991 |
| 2 | 1055 | 1086 | 926 |
| 3 | 1051 | 1104 | 862 |
| 4 | 1111 | 1103 | 879 |
| 5 | 1089 | 1086 | 892 |
| 6 | 1085 | 1100 | 871 |
| 7 | 1088 | 1149 | 884 |
| **Median** | **1088** | **1101** | **884** |

The type change saves four bytes per marker and shows no timing advantage by itself. Pooling cut median elapsed time by 19.7% relative to typed serial. All non-timing CSV columns agreed across all runs. [The equivalence test](../fluid/concurrency_tests.blood) additionally compares each position and velocity bit after three steps, including the one-particle final work item. It covers all three transfers. A second test uses `@budget` to reject allocations and implicit copies in a warmed serial APIC step with diffusion enabled. Changing active-set capacity or running task services can allocate.

## Reconstruction and traversal

The rendering experiment fixes frame 86 of the 26 mm inlet simulation, 1,477,000 markers, 409 × 521 × 353 scalar samples, 960 × 540 pixels and four primary samples per pixel. The plate was present for both builds. A worker fits each covariance kernel once. Destination slabs clip overlapping kernels and accumulate in the same sorted order. Four-lane SIMD classifies voxels with both wet and dry corners. The final 0–3 cells of each row use scalar comparisons.

| Trial | Initial load + field | Pooled load + field | Initial index | SIMD + pool index | Initial total | Revised total |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 2330 | 387 | 426 | 29 | 4147 | 1799 |
| 2 | 2302 | 379 | 420 | 29 | 4123 | 1788 |
| 3 | 2289 | 382 | 422 | 28 | 4124 | 1791 |
| 4 | 2281 | 383 | 423 | 28 | 4102 | 1803 |
| 5 | 2300 | 379 | 423 | 28 | 4116 | 1803 |
| **Median ms** | **2300** | **382** | **423** | **28** | **4123** | **1799** |

Frame time includes loading, tracing and writing the PNG. Both versions already traced camera rays in parallel. Total elapsed time improved by a factor of 2.29. Index construction changed both the instruction stream and scheduling, so this comparison cannot attribute the entire gain to SIMD. Each trial produced byte-identical PNGs. The [mask test](../render/volume_tests.blood) compares the accelerated classification with the eight-corner scalar definition. The [field test](../fluid/field_tests.blood) also checks the exact density bits for irregular work partitions.

## Repeating the experiments

Build once per revision and alternate executables. Keep the machine, working directory, plate, cache, solver parameters, image settings and number of workers fixed. The baseline dam command always runs serially.

```sh
mkdir -p .work/bin
tools/blood build dam.main --opt 3 -o .work/bin/dam
tools/blood build elevator.main --opt 3 -o .work/bin/elevator
.work/bin/dam 24 64 0.98 > .work/serial.csv
BLOOD_THREADS=12 .work/bin/dam 24 64 0.98 pool > .work/pool.csv
cut -d, -f1-15,17 .work/serial.csv > .work/expected
cut -d, -f1-15,17 .work/pool.csv | cmp .work/expected -
.work/bin/elevator simulate .work/shot 26 86
.work/bin/elevator look .work/shot 86 .work/frame.png 960 4 2.2
tools/blood bench -k bench_ --samples 11
tools/blood profile dam.main --release --no-checksum -- 24 64 0.98
```

The allocation and time measurements follow the installed [Blood toolchain](https://github.com/anomalyco/blood) guides `perf`, `ownership` and `concurrency`. Use `tools/blood guide perf` to inspect the profiler options. The CSV contains elapsed wall time, hence the profiler's `--no-checksum`. The explicit CSV comparison keeps the numerical check separate.
