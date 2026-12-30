# How much does the choice of a published mean matter?

[Source check](#what-is-printed) · [Individual scores](scores.tsv) · [Closest transfer](closest.tsv) · [Measurements](measurements/) · [Blood calculation](main.blood) · [Scope recorded during the runs](NOTES.md)

**Keep the benchmark, and avoid choosing a transfer from the coarsest grid.** All 18 water runs passed the existing tolerances using either the published targets or an independent calculation from the printed measurements. The choice of reference changed which transfer came closest to the early arrival time in both 12-cell tests. The 24- and 48-cell comparisons were insensitive to that choice. There is no steady decrease in the early arrival error with refinement.

## What is printed?

[Martin and Moyce's 1952 experiment](https://doi.org/10.1098/rsta.1952.0006) used a collapsing liquid column. We checked the facsimile of [Table 2, page 317](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf#page=7), right-hand group, rectangular section, $n^2=2$ and $a=2\frac14$ inches. The front position is $Z=z/a$ and the clock is $T=t\sqrt{2g/a}$. The table normalizes all nine records to 1.19 at the same station. Use elapsed time from this crossing so the offset cancels.

| Station | Printed observations | Sum | Printed mean | Equal-weight mean | Benchmark interval | Alternative interval |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.44 | 9 | 10.71 | 1.19 | 1.19 | 0 | 0 |
| 3.00 | 9 | 22.76 | 2.51 | 2.52889 | 1.320 | 1.33889 |
| 4.11 | 7 | 23.31 | 3.33 | 3.33 | 2.140 | 2.140 |

At 3.00 the mean of the entries and the published mean differ by 0.01889. Rounding the entries and their arithmetic mean independently to the nearest 0.01 could account for at most 0.01. The scan alone cannot explain the difference. The code records the printed observations in hundredths, ignores the two blanks at 4.11 and performs the sum before converting to floating point.

We also checked [Table 6, page 320](https://www.math.ntu.edu.tw/~shyue/orch08/benchmarks/lowmach/broken-dam/91519.pdf#page=10), central group. Height is relative to the initial column height. Its time is $\tau=t\sqrt{g/a}$. The original comparison uses the [FieldCraft reduction](https://tangency-labs.github.io/fieldcraft/oracle.html) and the [existing Deluge checks](../../demos/dam_break/verify.blood). Linear interpolation between the printed mean times 0.93 and 1.08 at heights 0.83 and 0.78 gives $H(1)=0.80667$. The second height is $H(2)=0.500$. The alternative fall is 0.30667. The original targets are 0.806, 0.500 and 0.306. These alternatives represent different ways to summarize the printed data.

## What changed?

The following times are measured from $Z=1.44$ to $Z=3.00$. The final two columns identify the method with the smallest absolute error at that station only.

| Reservoir | Cells per $a$ | APIC | 98% FLIP | Filtered FLIP | Closest to 1.320 | Closest to 1.33889 |
| --- | ---: | ---: | ---: | ---: | --- | --- |
| Slice | 12 | 1.334751 | 1.342017 | 1.344930 | APIC | 98% FLIP |
| Slice | 24 | 1.446064 | 1.419578 | 1.411641 | Filtered FLIP | Filtered FLIP |
| Slice | 48 | 1.398649 | 1.407889 | 1.401621 | APIC | APIC |
| Square | 12 | 1.337603 | 1.325667 | 1.340366 | 98% FLIP | APIC |
| Square | 24 | 1.420092 | 1.421481 | 1.413464 | Filtered FLIP | Filtered FLIP |
| Square | 48 | 1.396541 | 1.404329 | 1.405208 | APIC | APIC |

The largest absolute early arrival error was **9.550%** against the published value and **8.005%** against the alternative. Both came from the same 24-cell APIC slice. The simulated front arrived late in all 12 of the 24- and 48-cell tests under either calculation. At the later station the largest absolute error was 2.26%. Each height and fall differed by less than 0.85% from either target.

The early front is the more useful target for another experiment. Keep the square geometry fixed, vary the release mechanism or the wall condition one at a time and report the arrival at both stations. Record both the leading marker and the median across strips, as in the [square runs](measurements/square.csv). The current observations cannot tell us how much of the delay came from the detector, the boundary conditions or the solver.

For the first arrival we also omitted each of the nine readings in turn. The resulting target intervals ranged from 1.3225 to 1.3575. The [counts](closest.tsv) show how often a transfer was closest over those nine choices. Both 12-cell comparisons gave at least one vote to each of the three methods. At 24 and 48 cells, all nine choices agreed with the last two columns in each row. This is a sensitivity diagnostic. It provides no confidence interval for the experiment or the solver.

The [individual scores](scores.tsv) show signed percentage error $100(x/r-1)$ for a simulation measurement $x$ and comparison value $r$. Errors are recomputed from six-place output. The original verifier checks its unrounded quantities. Small differences in the last digits are expected. The bands are 16% and 14% for the two arrival intervals and 5% for each height and the fall. They are regression tolerances.

## What did we run?

Use [Deluge v1.2.3](https://github.com/orderandchaos-mkII/deluge-blood/tree/a8f4591673dee9df46d514628acce81c1624a735) with Blood 0.0.22 on macOS arm64. These runs use the released [water preset](../../fluid/error.blood), including its seed, and vary the transfer. The three options are APIC, 98% FLIP and fully filtered 100% FLIP. None uses the [experimental fixed-step solver](../vortex/README.md).

At 12, 24 and 48 cells per base length, the [slice](../../demos/dam_break/verify.blood) has a width of eight cells. The [square reservoir](../../demos/dam_break/span.blood) has width $a$, held constant in physical units. The two geometries differ. Only the water runs enter this comparison. Use the original leading-marker detector and the [published definitions of the measurement positions](../../docs/AUDIT.md#collapsing-column-experiment). The calculation omits the release diaphragm, uses slip walls and fixes the downstream width. Model and detector assumptions can affect the results even at high resolution.

## Reproduction

From the repository root, check the saved inputs and both derived tables without simulating.

~~~sh
mkdir -p .work
sh research/column/report.sh tables .work/column-scores
~~~

For a new simulation run use a fresh output directory. This can take several minutes. With the release dependencies in place, run

~~~sh
mkdir -p .work/column-replay
tools/blood --frozen build dam.main --opt 3 -o .work/column-replay/dam
cd .work/column-replay
./dam verify full > slice.txt
./dam span > square.csv
for n in 12 24 48; do
    ./dam filtered "$n" > "filtered$n.csv"
done
cd ../..
sh research/column/report.sh .work/column-replay .work/column-rescored
~~~

Two separate runs of the full slice check produced identical saved text. Blood 0.0.22 and 0.0.26 produced byte-identical tables from the same five observation files on macOS arm64. The simulation runs used 0.0.22. We bypassed the checksums and tried six damaged inputs with the 0.0.22 scorer. It rejected a wrong reservoir width, a nonfinite height, an inconsistent fall, an altered FLIP fraction, a changed reported error and an incomplete file. Restoring the original data reproduced both tables.

The raw-directory command computes the results from the supplied output. Compare them with [scores.tsv](scores.tsv) and [closest.tsv](closest.tsv). The check in tables mode also verifies checksums and requires exact equality with the stored reductions.
