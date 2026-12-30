# Moving the camera around a still frame

[Plan](PLAN.md) · [Ray tracing and timing](main.blood.in) · [Analysis](../summary/orbit.blood) · [Reproduction](../README.md#reproduce)

Keep the markers fixed, turn the camera and render again. The [viewer](../../../demos/viewer/main.blood) does this when you pause and orbit. It also reuses the surface when you switch from Fast to Standard or Final to Detail. We measured two larger marker clouds with a different studio. A change to the liquid positions or the reconstruction requires a refresh.

## Does caching change the image?

We took frame 3 of each [sequence](../README.md), retained the original target point and rotated the camera by −24°, −12°, 0°, 12° and 24° in azimuth. We kept the original lens exactly at 0°. At all 100 paired exposures the complete linear PFM and displayed RGB matched byte for byte with and without a surface rebuild. On the return trip the checksums matched the outward trip. The ten central PFMs also matched the original 240 × 150 shots.

[Image errors](results/orbit-quality.tsv) below are means over the four new angles, relative to the mean of two unfiltered 128-sample estimates on Final geometry. We used the same seeds as for the fixed camera and made the estimates in the current build. A–B is the disagreement between those estimates. Smaller is better for each column. RGB uses 8-bit levels. Edge compares neighbouring differences. Change compares the change in the displayed error at fixed screen positions over all four adjacent steps, including the central pose. A moving view can expose a new background and shift highlights. This measure mixes both effects with sampling noise.

| Shot · setting | RGB | Edge | Change |
| --- | ---: | ---: | ---: |
| Crown · A–B | 6.16 | 8.74 | 8.74 |
| Crown · Preview | 47.63 | 45.54 | 50.90 |
| Crown · Fast | 30.83 | 31.99 | 37.32 |
| Crown · Standard | 26.80 | 29.10 | 32.86 |
| Crown · Final | 14.31 | 18.56 | 19.68 |
| Crown · Detail | 7.97 | 11.04 | 11.13 |
| Collision · A–B | 3.46 | 4.90 | 4.67 |
| Collision · Preview | 33.15 | 34.16 | 41.47 |
| Collision · Fast | 18.96 | 21.14 | 24.95 |
| Collision · Standard | 17.20 | 19.32 | 22.91 |
| Collision · Final | 9.21 | 11.87 | 12.38 |
| Collision · Detail | 4.89 | 6.75 | 6.56 |

In all eight new views Fast reduced displayed error relative to Preview, but Standard reduced it further. Detail beat Final in all eight. Mean displayed error fell by 44% for the crown and 47% for the collision. The difference between the references is large enough that even a match to the noisy mean would leave uncertainty.

## What is the cost of an orbit?

All values use 240 × 150 pixels, twelve workers, Blood 0.0.22 at optimisation level 3 and one M2 Max. We warmed both paths twice. The first sweep refreshed first, and the reverse sweep used the cache first. Each row covers ten pairs. Camera construction, file encoding, checksums, comparisons, display I/O and simulation were outside the timer. There was no competing project workload.

* **Refresh** rebuilds the surface and light grid from the fixed markers, then traces, filters and develops into new storage.
* **Trace** measures the same run from the start of ray tracing, including filtering and development.
* **Cached** retains the prepared view, traces the new rays and filters and develops into reused storage. It reuses no old pixels.

Times are medians in milliseconds. The two ratios are medians of the paired ratios. A ratio below one favours the cached path. The last column counts pairs where Cached took less time than Trace alone. It helps separate the benefit of retaining geometry from the cost of the rendering call.

| Shot · setting | Refresh | Trace | Cached | Cached / refresh | Cached / trace | Faster than trace |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Crown · Preview | 92.1 | 17.7 | 23.3 | 0.238 | 1.195 | 4/10 |
| Crown · Fast | 269.5 | 64.1 | 76.9 | 0.309 | 1.117 | 3/10 |
| Crown · Standard | 257.9 | 108.4 | 137.5 | 0.516 | 1.221 | 2/10 |
| Crown · Final | 729.7 | 417.9 | 437.9 | 0.635 | 1.080 | 4/10 |
| Crown · Detail | 1285.2 | 937.3 | 962.5 | 0.758 | 1.033 | 1/10 |
| Collision · Preview | 45.2 | 10.9 | 10.3 | 0.222 | 0.914 | 6/10 |
| Collision · Fast | 132.7 | 45.1 | 42.8 | 0.342 | 0.827 | 6/10 |
| Collision · Standard | 202.4 | 111.1 | 127.1 | 0.596 | 1.141 | 3/10 |
| Collision · Final | 529.9 | 329.2 | 342.5 | 0.644 | 1.037 | 2/10 |
| Collision · Detail | 914.3 | 708.4 | 773.5 | 0.815 | 1.053 | 3/10 |

The cached update finished first in all 100 pairs. Across these ten rows, median paired savings relative to a full refresh ranged from 19% to 78%. The result changed when comparing with Trace. Cached won only 34 of 100 pairs and had a higher median paired cost in eight of the ten rows. One view had just been rebuilt and the other occupied different memory. We therefore planned a [separate comparison on a single shared view](BUFFERS.md).

Compared at the same pose and in the same sweep direction, the cached Fast exposure took 0.581 times Standard on the crown and 0.349 times Standard on the collision, using median paired ratios. It was faster in all 20 pairs. Detail took 2.36 times Final on the crown and 2.32 times Final on the collision and was slower in all 20. Each setting used its own sweep. Thermal and scheduling changes can affect these comparisons.

The [per-pose scores](results/quality.tsv), [individual timings](results/timing.tsv) and [paired comparisons](results/orbit-time.tsv) retain both directions. These adjacent views of two familiar shots cannot predict responsiveness on another machine or when the liquid also moves. They do not measure input latency, display refresh or a sustained playback rate.

## Does reusing the buffers alone help?

We [repeated the comparison](BUFFERS.md) with the same prepared view for both [public calls](buffers.blood.in), with no surface refresh. Return produces new linear and display images. Reuse writes into the same caller-owned buffers. Both paths include tracing, filtering and display conversion. We alternated which ran first. Every one of the 160 measured pairs matched in both linear PFM and displayed RGB, and the checksums matched the earlier renders at each size.

The height is five eighths of the width. At 240 × 150 we measured five poses twice. At 640 × 400 we measured the central pose six times. Times are medians in milliseconds. Ratios are the median of reuse time divided by return time in each pair. The two columns marked first use only the pairs with that call order. A value below one favours reuse. The last column counts the individual wins for reuse.

| Shot · setting | Width | Return | Reuse | Ratio | Return first | Reuse first | Wins |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Crown · Preview | 240 | 12.0 | 12.7 | 1.041 | 1.119 | 0.935 | 4/10 |
| Crown · Fast | 240 | 60.3 | 62.3 | 1.000 | 0.965 | 1.097 | 5/10 |
| Crown · Standard | 240 | 143.1 | 137.9 | 0.962 | 0.949 | 0.986 | 8/10 |
| Crown · Final | 240 | 492.1 | 501.2 | 0.990 | 1.003 | 0.976 | 5/10 |
| Crown · Detail | 240 | 977.1 | 1046.6 | 1.053 | 1.066 | 1.040 | 3/10 |
| Crown · Preview | 640 | 129.7 | 123.5 | 0.900 | 0.865 | 0.934 | 5/6 |
| Crown · Fast | 640 | 472.1 | 471.2 | 0.993 | 1.057 | 0.989 | 4/6 |
| Crown · Standard | 640 | 911.8 | 839.0 | 0.969 | 0.958 | 0.980 | 4/6 |
| Crown · Final | 640 | 2257.0 | 2033.7 | 0.980 | 0.891 | 1.023 | 3/6 |
| Crown · Detail | 640 | 4526.5 | 3857.6 | 0.847 | 0.840 | 0.855 | 5/6 |
| Collision · Preview | 240 | 7.4 | 6.4 | 0.902 | 0.980 | 0.882 | 7/10 |
| Collision · Fast | 240 | 30.1 | 28.9 | 0.981 | 1.006 | 0.970 | 6/10 |
| Collision · Standard | 240 | 66.0 | 68.6 | 1.063 | 1.059 | 1.067 | 1/10 |
| Collision · Final | 240 | 222.6 | 229.5 | 0.980 | 0.993 | 0.958 | 7/10 |
| Collision · Detail | 240 | 406.4 | 403.8 | 0.996 | 1.008 | 0.985 | 6/10 |
| Collision · Preview | 640 | 49.9 | 49.8 | 1.024 | 1.098 | 0.914 | 2/6 |
| Collision · Fast | 640 | 214.5 | 214.0 | 1.002 | 1.016 | 0.987 | 3/6 |
| Collision · Standard | 640 | 468.4 | 438.6 | 0.949 | 0.930 | 0.951 | 5/6 |
| Collision · Final | 640 | 1537.6 | 1551.8 | 0.988 | 1.004 | 0.973 | 3/6 |
| Collision · Detail | 640 | 3081.6 | 3254.2 | 1.069 | 1.020 | 1.091 | 1/6 |

Reuse took less time in 87 of 160 pairs. In 10 of the 20 groups the median ratio changed sides of one depending on which call went first. Even the two large Detail shots gave opposite results. The crown took 15% less time with reuse and the collision took 7% more, by median paired ratios. See the [raw observations](results/buffers.tsv) and [summary](results/buffer-time.tsv) for full precision.

Use caller-owned buffers to control allocation and retain storage across frames. [Allocation tests](../../../render/workspace_tests.blood) cover warmed serial calls. Scheduling may still allocate on the parallel path. The most consistent gain here came from keeping the prepared view while the liquid stayed still.
