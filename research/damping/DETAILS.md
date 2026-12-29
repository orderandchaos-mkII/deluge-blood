# How the result changes with the test

[Research note](../../docs/DAMPING.md) · [Definitions](METHODS.md) · [Individual runs](README.md#reading-the-columns) · [Paired results](results/summary.tsv)

Each table gives the median over matched runs, with ranges and counts where indicated. For changes we first take a difference within each pair. The same seeds appear in several comparisons. A pair consists of two simulations starting from the same marker state. We follow each for 40 linear periods. Changing one option can change the inputs to all subsequent operations.

Harmonic amplitudes and half-ranges are in percentage points of the target. Phase is in cycles. Peak speed uses $A\omega$ as its unit. The three error measures compare with the [fine nonlinear reference](results/reference.tsv). In a column reporting an **error or speed change**, the count in parentheses gives the number of decreases. For errors this means closer to the reference.

## Where the changes accumulate

Each height uses the 12 scan pairs at that height. Differences are current minus prior. The range spans all 12 cases. Rows 2 and 3 give the one-step comparison summed over each path. Their mean plus the history term gives the observed change in $J$ within each pair. The four terms from transfer through position correction make a second, independent split of the same change. The next two rows check sensitivity to [when and how the signal is sampled](METHODS.md#sensitivity-to-sampling-time).

| Difference of cumulative contributions | 0.48 median | Range | 0.72 median | Range |
| --- | ---: | ---: | ---: | ---: |
| Observed change in $J$ | −0.2580 | −0.3647 to −0.1582 | −0.0502 | −0.0813 to −0.0045 |
| One-step contrast on prior path | +0.0048 | 0.0025 to 0.0099 | +0.0041 | 0.0019 to 0.0085 |
| One-step contrast on current path | +0.0299 | 0.0193 to 0.0483 | +0.0142 | 0.0060 to 0.0300 |
| Their average | +0.0173 | 0.0109 to 0.0291 | +0.0091 | 0.0042 to 0.0193 |
| History | −0.2758 | −0.3920 to −0.1693 | −0.0608 | −0.0889 to −0.0154 |
| Transfer | +0.0009 | −0.000005 to 0.0103 | +0.0003 | −0.0001 to 0.0037 |
| Pressure projection | −0.2609 | −0.3437 to −0.1675 | −0.0353 | −0.0875 to 0.0148 |
| Travel | −0.0216 | −0.0544 to −0.0042 | −0.0129 | −0.0512 to 0.0124 |
| Position correction | +0.0197 | 0.0117 to 0.0335 | +0.0079 | 0.0037 to 0.0136 |
| With staggering adjustment | −0.2585 | −0.3676 to −0.1573 | −0.0502 | −0.0813 to −0.0057 |
| Squared window harmonic | −0.2531 | −0.3621 to −0.1525 | −0.0486 | −0.0779 to −0.0084 |
| Total energy change | −0.3600 | −0.4689 to −0.2504 | −0.0841 | −0.1140 to 0.0011 |
| Scatter | +0.1997 | 0.0031 to 0.9201 | +0.0862 | 0.0013 to 0.9641 |
| Forces and projection | −0.2608 | −0.3606 to −0.1632 | −0.0865 | −0.2154 to 0.0043 |
| Gather | −0.1951 | −0.9176 to 0.0117 | −0.0426 | −0.9420 to 0.1080 |
| Affine change on travel | +0.00001 | 0 to 0.00033 | 0 | −0.00026 to 0.00241 |
| Height change on travel | +0.0297 | 0.0093 to 0.0634 | −0.0007 | −0.0146 to 0.0454 |
| Motion from repositioning | 0 | −0.0000021 to 0.0000010 | 0 | −0.0000331 to 0.0000663 |
| Height change on repositioning | −0.1322 | −0.1909 to −0.1019 | −0.0344 | −0.1381 to −0.0036 |

The last seven rows sum to the total energy change within each pair. All energy terms are in units of the initial translational kinetic energy. The [accounting convention](METHODS.md#kinetic-and-gravitational-accounting) keeps deposited masses on the grid while forces and pressure act. Several large opposing contributions cancel within a step. Even at fixed particle velocity, moving a marker can change the affine energy because the second moment of a trilinear stencil depends on position.

Here is the [operation split](METHODS.md#an-independent-split-by-operation) for each transfer, six pairs per row. Only the first numeric column uses percentage points. The other columns measure contributions to $J$. Medians need not add.

| $A/h$ | Transfer | Amplitude | Observed $J$ | Transfer term | Projection | Travel | Shift |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.48 | APIC | −14.22 | −0.2821 | +0.00002 | −0.2747 | −0.0306 | +0.0245 |
| 0.48 | Filtered FLIP | −11.79 | −0.2225 | +0.0059 | −0.2295 | −0.0174 | +0.0178 |
| 0.72 | APIC | −1.61 | −0.0299 | +0.00002 | +0.0066 | −0.0431 | +0.0074 |
| 0.72 | Filtered FLIP | −3.47 | −0.0707 | +0.0020 | −0.0860 | −0.0002 | +0.0087 |

## Timestep and initial placement

There are six jittered 32-cell comparisons per interval count, using three seeds and two transfers. Regular placements use four comparisons at 192 intervals, covering both resolutions and both transfers. Each pair still changes only the position rule. At different step sizes both the dynamics and the piecewise-linear measurement change. The [sampling calculation](METHODS.md#measurements) gives the attenuation of a pure sine.

| $A/h$ | Setting | Amplitude | Observed $J$ | Immediate | History | Amplitude error | Phase error |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.48 | 96 intervals | −18.25 | −0.344 | +0.019 | −0.363 | +12.18 (0) | −0.0111 (6) |
| 0.48 | 192 intervals | −15.87 | −0.303 | +0.025 | −0.327 | +10.17 (1) | +0.0012 (2) |
| 0.48 | 384 intervals | −12.28 | −0.231 | +0.022 | −0.254 | +7.43 (1) | +0.0046 (0) |
| 0.48 | Regular | −13.37 | −0.278 | +0.011 | −0.294 | −4.11 (2) | +0.0137 (0) |
| 0.72 | 96 intervals | −1.86 | −0.031 | +0.011 | −0.041 | +1.86 (2) | −0.0109 (3) |
| 0.72 | 192 intervals | −2.22 | −0.042 | +0.015 | −0.058 | +0.79 (1) | −0.0004 (3) |
| 0.72 | 384 intervals | −2.21 | −0.044 | +0.015 | −0.059 | +0.99 (2) | +0.0017 (3) |
| 0.72 | Regular | −5.88 | −0.115 | +0.012 | −0.129 | −2.07 (3) | −0.0025 (3) |

## Does an intervention reduce the gap?

Here the gap is the absolute difference in final harmonic amplitude between the two position rules. The change is the gap with the intervention minus the gap without it on the same case. Parentheses count smaller gaps. The velocity test uses the scan and regular layouts. The pressure tests use the two new seeds described in the [pressure experiment](HEIGHT.md). Their baseline differs from the one in the velocity test.

| Change | Pairs per height | Gap at 0.48 | Change | Gap at 0.72 | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| Velocity update | 12 | 13.62 | −0.09 (7) | 2.57 | −0.06 (7) |
| Velocity on regular layouts | 4 | 11.91 | −1.46 (3) | 5.75 | −0.41 (2) |
| One mode, unit gain | 8 | 0.77 | −12.41 (8) | 0.72 | −1.92 (7) |
| One mode, nominal gain | 8 | 0.76 | −12.45 (8) | 0.70 | −1.92 (7) |
| Whole column | 8 | 0.69 | −12.44 (8) | 0.62 | −1.86 (7) |

## Changes against the reference

The remaining tables compare each variant against its own unmodified baseline with the **same position rule**. The first three numeric columns are changes in absolute errors. The last one is the change in maximum speed over the whole run. A smaller gap above can occur even when one or both solutions move farther from the reference.

### Velocity update

The [transport test](TRANSPORT.md) has six jittered pairs per transfer, rule and height. Each regular row pools four pairs across both transfers. The nominal amplitude, grid, timestep and initial marker order are fixed within each comparison.

| $A/h$ | Layout or transfer | Rule | Harmonic | Half-range | Phase | Peak speed |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 0.48 | APIC | prior | −0.34 (6) | −0.33 (6) | +0.0002 (3) | −0.0030 (3) |
| 0.48 | APIC | current | +0.05 (2) | +0.05 (2) | +0.0006 (2) | −0.0006 (5) |
| 0.48 | Filtered FLIP | prior | +0.21 (1) | +0.21 (1) | +0.0008 (0) | −0.0001 (4) |
| 0.48 | Filtered FLIP | current | +0.11 (3) | +0.11 (3) | +0.0005 (1) | −0.0003 (6) |
| 0.48 | Regular | prior | −1.65 (3) | −1.63 (3) | +0.0010 (2) | −0.0036 (2) |
| 0.48 | Regular | current | −0.08 (3) | −0.05 (3) | +0.0028 (0) | +0.0166 (1) |
| 0.72 | APIC | prior | +0.08 (2) | +0.09 (2) | −0.0004 (4) | +0.0032 (0) |
| 0.72 | APIC | current | +0.11 (2) | +0.11 (2) | +0.0004 (1) | −0.0002 (4) |
| 0.72 | Filtered FLIP | prior | −0.03 (4) | −0.03 (4) | −0.0002 (4) | +0.00003 (3) |
| 0.72 | Filtered FLIP | current | −0.01 (3) | −0.01 (3) | +0.0003 (0) | +0.0002 (2) |
| 0.72 | Regular | prior | −0.64 (3) | −0.63 (3) | +0.0010 (1) | +0.0372 (2) |
| 0.72 | Regular | current | +0.11 (2) | +0.13 (2) | +0.0020 (1) | +0.0089 (2) |

### Pressure height

The [one-mode targets](HEIGHT.md) use unit gain or nominal gain. The [whole-column test](COLUMN.md) uses no prescribed mode. Each row has eight pairs except for regular placements, which have four. The ordinary pressure height is measured by the unchanged trace on the jittered cases and by the main diagnostic on regular placements.

| $A/h$ | Change | Rule | Harmonic | Half-range | Phase | Peak speed |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 0.48 | Unit | prior | +2.21 (3) | +2.32 (3) | +0.0335 (0) | −0.0107 (7) |
| 0.48 | Unit | current | −3.55 (7) | −3.55 (7) | +0.0322 (1) | +0.0042 (2) |
| 0.48 | Nominal | prior | +2.35 (3) | +2.41 (3) | −0.0126 (8) | −0.0119 (6) |
| 0.48 | Nominal | current | −3.43 (7) | −3.48 (7) | −0.0154 (8) | +0.0033 (2) |
| 0.48 | Column | prior | +2.56 (3) | +2.62 (3) | −0.0121 (7) | +0.0008 (4) |
| 0.48 | Column | current | −3.17 (7) | −3.21 (7) | −0.0107 (6) | +0.0154 (4) |
| 0.48 | Regular column | prior | −8.02 (4) | −7.96 (4) | −0.0508 (4) | −0.1589 (4) |
| 0.48 | Regular column | current | −4.39 (3) | −4.40 (3) | −0.0623 (4) | −0.1254 (3) |
| 0.72 | Unit | prior | +1.26 (3) | +1.31 (3) | +0.0165 (3) | −0.0038 (6) |
| 0.72 | Unit | current | +1.21 (2) | +1.19 (2) | +0.0159 (1) | +0.0004 (4) |
| 0.72 | Nominal | prior | +1.30 (3) | +1.30 (3) | −0.0295 (8) | +0.0043 (4) |
| 0.72 | Nominal | current | +1.26 (2) | +1.21 (2) | −0.0238 (8) | +0.0142 (1) |
| 0.72 | Column | prior | +0.91 (2) | +0.97 (2) | −0.0218 (8) | −0.1131 (8) |
| 0.72 | Column | current | −0.56 (4) | −0.55 (4) | −0.0213 (7) | −0.1261 (8) |
| 0.72 | Regular column | prior | −1.76 (3) | −1.67 (3) | −0.0363 (4) | −0.0929 (4) |
| 0.72 | Regular column | current | −1.47 (3) | −1.50 (3) | −0.0300 (4) | −0.0524 (4) |

### Pressure coverage

The solver can resolve an upward pressure cut only on suitable parts of the surface. The intervention leaves fallback cuts alone. An unresolved or clipped cut here counts once per column per step. Clipping limits a proposed cut to the permitted interval. The first count is how many trajectories clipped at least once. The table pools both position rules for the one-mode tests. Column rows also include regular layouts and the reserved runs.

| $A/h$ | Height | Runs with clipping | Unresolved | Clipped | Peak change | Peak discrepancy |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 0.48 | Unchanged | 0/16 | 41 | 0 | 0 | 9.38e-9 |
| 0.48 | Unit | 16/16 | 41 | 1,006 | 0.0106 | 0.000295 |
| 0.48 | Nominal | 16/16 | 38 | 831 | 0.0092 | 0.000152 |
| 0.48 | Column | 28/32 | 102 | 2,826 | 0.0706 | 0.001327 |
| 0.72 | Unchanged | 0/16 | 9,949 | 0 | 0 | 1.01e-8 |
| 0.72 | Unit | 16/16 | 9,670 | 41,610 | 0.0108 | 0.000370 |
| 0.72 | Nominal | 16/16 | 9,501 | 46,825 | 0.0091 | 0.000568 |
| 0.72 | Column | 32/32 | 23,606 | 276,548 | 0.1580 | 0.002106 |

Peak change is the largest adjustment of one cut in cells. For the unchanged, unit-gain and nominal-gain rows, the discrepancy is the largest absolute error in the target cosine coefficient. In the unchanged rows we compare with the value before the heights are converted to pressure weights. Inverting a rounded weight can leave a small residual. For whole columns it is the largest absolute change in the plane mean, which would stay fixed without clipping and rounding. Both are measured in cells. The [mode table](results/surface.tsv) and [column table](results/column.tsv) give the total count and resolved subset for each trajectory.

### Reserved channels

Only the whole-column estimate and current position rule are used here. The two [reserved seeds](reserved.txt) give four pairs per grid and eight when pooled. The combined median uses all eight differences.

| $A/h$ | Grid | Harmonic | Half-range | Phase | Peak speed |
| --- | --- | ---: | ---: | ---: | ---: |
| 0.48 | 32 | −4.62 (4) | −4.64 (4) | −0.0034 (3) | −0.0128 (2) |
| 0.48 | 48 | −1.80 (3) | −1.84 (3) | −0.0203 (4) | +0.0725 (0) |
| 0.48 | Both | −3.27 (7) | −3.30 (7) | −0.0090 (7) | +0.0451 (2) |
| 0.72 | 32 | −0.98 (3) | −1.04 (3) | −0.0182 (4) | −0.0949 (4) |
| 0.72 | 48 | −0.04 (2) | −0.04 (2) | −0.0164 (4) | −0.0631 (3) |
| 0.72 | Both | −0.33 (5) | −0.33 (5) | −0.0164 (8) | −0.0823 (7) |

See the [independent square tanks](results/square.tsv), [still-water trials](results/balance.tsv) and [sampling experiment](NOISE.md#results) for checks outside the long channel. The square tanks compare to a linear target over two periods. Their error magnitudes have a different meaning.
