# Run record

[Study](../../docs/BALANCE.md) · [Equations and sources](METHODS.md) · [Reproduce](README.md) · [Summary rows](results/summary.tsv)

## Sequence and scope

We began with the v1.2.2 solver at `34009a1bedb28b2fd2f7a9df506074b8270faeb6`, numerically unchanged from the published v1.2.1 wave study. The [placement plan](PLAN.md) predates the comparisons in this study. A half-layer failure led to a separate [pressure investigation](CENTRES.md). We then [specified additional checks](CHECKS.md) and froze the pressure calculation before running the two reserved seeds. These are local design records, with no independent timestamp. We already knew the results of the earlier study.

| Record | SHA-256 at the checkpoint |
| --- | --- |
| `PLAN.md` | `d3b4aace7760fa9c0b93ea4a9f30a3128d558690c130c2b65bbb90b164054978` |
| `CENTRES.md` | `97974fc4c83450570462b0f6bae650b5e5ff8b9ea698dd473b1e7d4f0c042cf1` |
| `CHECKS.md` | `f7e1e88c53a99acb28cfa666aed465da34ac452b04d0e7d9738788dbb5fccc05` |

The three production files frozen for the reserved trials were [capillary.blood](../../fluid/capillary.blood), [height.blood](../../fluid/height.blood) and [solver.blood](../../fluid/solver.blood).

```text
7dfe2ca7c7dfbb5cdc8f3f89726e2f55e661bf5879235be6e7858ad02567a69c  fluid/capillary.blood
be60862577ab63290b55ab79325a0a465f4772895d08d75bbbb425833860c1b2  fluid/height.blood
5bc79190b1e8aec840da91b34165e377958e3a64492b1251aa358754a636ead2  fluid/solver.blood
```

We used Blood 0.0.22 on an Apple M2 Max. Drivers use `--opt 3`. Guarded tests are separate. Each process advances a serial solver. Worker count changes the order in which independent cases finish. [Assembly](run.sh) restores the manifest order. The particle fields are single precision. The clock, surface reference, signal integration and statistics use double precision.

## Original comparisons

The primary study uses 10 mm tanks with free slip, midpoint advection, gravity 9.81 m/s², no viscosity, no surface tension, no compression and the ghost surface enabled. The multigrid-preconditioned pressure solve uses relative RMS tolerance $10^{-5}$, absolute tolerance $10^{-9}$ and at most 160 iterations. The two transfers are APIC and FLIP with fraction and filter both one. Physical depth and particle weights are fixed within a matched case. Sampling seeds identify layouts. They do not establish statistical independence.

1. **Rest.** Of 2,400 initial states, we followed 448 for 192 steps. Comparing 0.72 jitter at a fixed marker count, mirroring lowered peak speed in every pair, 96 with 8 markers per full cell and 32 with 64. Freezing only the unpaired vertical offsets lowered it in 75 and 30 respectively. The nominal half fills supplied the major exceptions to the otherwise quiet regular and mirrored initial fields. Each of the 96 regular initial conditions occurs once.
2. **Rotation.** The 84 triples contain 252 trajectories. The ceiling is 1/192 of a period. Following the previous demo, we stop at or just beyond two periods and clip the measurement to their endpoint. There were 28 triples at 384 steps and 56 at 385. The 48 common unrotated cases match the earlier data in marker count, step count, period, period ratio, harmonic amplitude, phase and peak-speed ratio. The largest rotated-pair amplitude gap was 0.00113 percentage points, below 0.1. The phase gap was at most 0.00000195 cycle, below 0.001. The rotation passes the placement screen.
3. **Mixed waves.** Modes 1 and 2 use signed nominal amplitudes $0.015L$ and $\pm0.006L$, modes 2 and 3 use $0.010L$ and $\pm0.005L$. The initial surface is flat. At 192 intervals per fundamental there are 16 lattice trajectories and 48 ordinary/mirrored pairs. The 384-interval check keeps the lattice and one fresh seed, for 48 trajectories. Each reference configuration uses all four combinations of 24 or 32 nodes and 768 or 1,536 intervals. The resulting 16 reference runs yield 256 rows. A particle job also recomputes the finest reference for its own comparison.

### Why the placement failed

| At eight fundamental periods | Lower error | Higher error | Median paired change | Above the plan threshold |
| --- | ---: | ---: | ---: | ---: |
| Amplitude, percentage points | 81 | 15 | −2.853 | 6 above 1 point |
| Wrapped phase, cycles | 10 | 86 | +0.02360 | 81 above 0.005 cycle |
| RMS of normalised signal | 15 | 81 | +0.02334 | No threshold |
| Peak marker speed, relative change | 45 | 3 | −4.60% | 0 above 5% |

The last row counts each trajectory once and compares speeds directly. Only six of the 96 component pairs improved both amplitude and phase. All eight medians for phase error increased. At 32 cells, timing worsened in **48 of 48** component pairs. In the finer timestep repeat, timing worsened in 30 of 32. The phase result does not depend on the handful of almost extinguished waves. Restricting both simulations and the reference to amplitude at least 0.5 gave 66 pairs, all with higher phase error under mirroring. This restriction is an exploratory sensitivity check. It played no role in the initial decision.

The placement failed before the reserved test. We did not send it to the reserved seeds or change the public seeder. The pressure defect was reproducible independently through the public lattice seeder. The [pressure follow-up](CENTRES.md) uses a different intervention and decision.

## Pressure investigation

At the nominal crossing in the 4 × 16 × 16 pool, a diagnostic step of 0.6 ms exposed the split in face conductance. The reported sweep uses $0.075\sqrt{h/g}$, about 0.599 ms in that example. The `rest` table uses the depth-dependent linear period divided by 192, about 0.611 ms at 8½ cells. Do not compare their raw speeds without accounting for this change.

The selection cases are development data. The three rejected controls below are executable with [build.sh](build.sh).

* **Shift the wet threshold.** [Move a flat tie to air](variants/threshold.diff) if the deposits agree within $2^{-16}$ of the ideal profile. At this new boundary the largest marker speed increased from $7.09\times10^{-6}$ to $2.08\times10^{-3}$ of a gravity step. This displaces the error.
* **Relax the floor without protecting the jump.** [Remove only the relative pressure transformation](variants/absolute.diff) from the final solver. The measured RMS residual in the 144 non-level tension cases increased in every case relative to the original solver. The median ratio between the field residual and reported residual reached 1,517. Restoring the transformation reduced this ratio to 2.61. The ratio is computed within each case before taking the median.
* **Change general partial layers.** [Blend towards an integrated height](variants/volume.diff) on nearly uniform patches and bound the negative marker-volume correction using the squared departure from the expected profile. This combines an earlier short-distance rule with the volume experiment. It uses zero tension. Among 28 non-half resting controls, the largest centre drift fell from 0.00836 cell to zero at the measurement precision. At $A/L=10^{-5}$, amplitude error increased by over one point in seven of 28 trials. The largest increase was 7.11 points.

Other exploratory builds tried a broader sideways correction, different admission tests for missing neighbours, bounds linear or quadratic in local variation, subtraction of the expected normal volume deficit, direct integrated height, and smooth blends between those estimates. Broadening the sideways rule changed 18 of the 112 original mixed trajectories. An intermediate restriction still changed one. The released version checks the three normal samples in all open columns of the five-column cross and restricts the missing-neighbour fallback to a final height **below** 0.001. The development comparisons motivated the selection. They do not independently validate it.

### Validation and deviations

* **Seed reservation.** Only ordinary placement on seeds 2449003 and 3661019 was used for the reserved comparison. There are 32 cases per solver and 512 component readings per solver covering every endpoint. The channel at 24 cells requests a width of 3 cells, which the grid expands to 4 to keep its centre aligned. The first run hit a particle-count assertion before a 24-cell trajectory could start. We corrected the assertion and repeated the whole group for both solvers. The 16 earlier 48-cell baseline runs matched their repeats byte for byte. They are excluded from the count. No solver parameters changed.
* **Outcome.** The two versions produced identical TSVs for the entire rotation, mixed-wave, doubled-cadence and reserved groups. There were zero reserved flags on amplitude, phase, normalised RMS signal or peak speed. Matching these diagnostics does not imply bitwise equality of every unrecorded field. The reference is independently calculated but targets the same idealised flow. It does not supply experimental validation of the library.
* **Overlaps.** The 48 exact ties in the offset sweep recur in the 432 scale tests. The 224 partial-layer states include 16 repeats of the 120 limit checks, which use the two preconditioners with and without surface tension. We retain these in their original tables. Summaries of the broader partial-layer problem exclude all 28 half-fill rows, leaving 196. The same layouts appear in several groups. The 20,440 rows read by the analysis include repeated windows, control rows and rejected variants.
* **Moving half layers.** The 24 very small waves are sensitive to numerical currents because their launch speed is tiny. At $A/L=0.002$, phase error rose in 16 of 24 cases and amplitude error in ten. The largest increases were 0.00216 cycle and 0.870 point. At $A/L=0.01$ the corresponding counts were eight and 14, with worst increases of 0.000229 cycle and 0.373 point. These comparisons use linear theory over one period. Nonlinear frequency shifts are not separated here.
* **Guard checks.** We ran the new level-pool regression against the unmodified v1.2.2 equations before release. The first failing speed was $6.57\times10^{-6}$ m/s against a limit of $2.94\times10^{-7}$. The patch passes. The existing translated slab test now requires the true distance at 1/1024 cell instead of the previous clamped value 0.001. Its tolerance stays at $10^{-6}$ cell. These tests accompany the finite state model. It creates a fresh solver per transition and assembles the source and destination cases on that same instance.
* **Density and execution.** The level test uses regular and phase-tagged water at ratios 1 and 2. A constructed stencil checks adjacent shifted rows with unequal neighbour densities and a difference smaller than one rounding interval of the absolute pressure. A larger stepped case compares serial and pooled fields, checks actual flux, then removes tension. This exercises density weights. It is not a two-fluid interface convergence study.

## Reproducibility

The original experiments added probes in stages. The final drivers use one code path per measurement in both arms. All five isolated builds passed ten guarded driver tests. We reused the same pinned demo, external test package and Blood version. The [published table checks](report.sh) rebuild the summary and figures from the observations without compiling a solver. The [simulation replay](replay.sh) regenerated all 24 solver tables with five workers. Each matched the initial result and the decompressed release copy byte for byte. With the earlier square-tank table, all 25 digests matched. Analysing the replay yielded the same 697 summary rows and both figures. The Linux arm64 run independently reproduced the 86-row pressure example and a full 16-row mixed trajectory for each solver byte for byte. The summary and both SVG figures also matched the macOS build.

## Release regressions

The [release check](README.md#check-the-solver-in-this-checkout) runs the actual solver on all 2,064 offsets and 336 shelf cases. The numerical limits were set after examining the data. We checked these limits against the archived controls. With v1.2.2 the first rejection was a normalised horizontal velocity of 0.00133. With a displaced threshold it was a head error of 0.000984 cell. With absolute pressures it was a measured RMS of $4.40\times10^{-5}$ m/s. Removing the last row from a good shelf table was also detected. The new solver passed. Both fresh tables on Apple Silicon were byte-identical to the saved inputs.

On the macOS arm64 build Blood's `std.mem.size_of` gave 28 and 36 bytes for the old and new `SurfaceRow`, 40 and 48 for `HeightColumn`. The per-column lookup and work arrays still require four 32-bit indices and two single-precision values. A cell with both records therefore uses 108 bytes in these arrays, up from 92, before spare vector capacity. The fixed `Solver` record grew from 4,424 to 4,432 bytes. The number of arrays is unchanged. These are native working sizes, independent of the checkpoint and host formats.

## Prescribed pressure check

After selecting the patch we added [180 pairs](README.md#impose-a-uniform-boundary-pressure) with a known equilibrium. The control is the **new** distance rule with the relative variable disabled. This isolates the cancellation mechanism. None of these measurements enter the 20,440 primary rows.

| 144 positive offsets | Absolute pressure | Relative pressure |
| --- | ---: | ---: |
| Median of the largest face component, gravity steps | 0.13879 | 0.00000603 |
| Worst face component, gravity steps | 4.44485 | 0.00004823 |
| Median measured RMS, gravity steps | 0.022802 | 0.00000406 |
| Worst head error, cells | 0.00007460 | 0.00007460 |

The peak face speed fell in all 120 pairs that used a shift. For the remaining 24 positive pairs (12½ cells at $h=0.000625$ m) no top-layer sample counted as liquid. There was no short cut. Both sets of diagnostics agreed in those cases and in the 36 zero-offset controls. The [head error](results/offsets/summary.tsv) increased in 45 pairs by up to 0.00001034 cell. In separate tests we corrupted the wet count, number of shifted rows, iteration count and face speed one at a time. The reader rejected all four tables. The experiment checks one step with a constant applied pressure. Dynamic jumps, curved surfaces and long-time stability require separate tests.

## Compiler comparison

The [Blood 0.0.26 release](https://github.com/anomalyco/blood/releases/tag/v0.0.26) and [resolver change](https://github.com/anomalyco/blood/pull/7118) describe a silent change to struct and variant field patterns. We confirmed it with the macOS arm64 releases of 0.0.25 and 0.0.26. For example, here are the two patterns in the constant check.

```blood
priv const ACTIVE: u64 = 7
priv enum Meter { Read { ACTIVE: u64 }, Idle }

priv fn compare(m: Meter) -> [bool;2] {
    let shorthand = if m is .Read { ACTIVE } { true } else { false }
    let explicit = if m is .Read { ACTIVE: ACTIVE } { true } else { false }
    [shorthand,explicit]
}
```

| Value tested | Shorthand on 0.0.25 | Shorthand on 0.0.26 | Explicit on both |
| --- | --- | --- | --- |
| `ACTIVE` field equal to 3 | false | true | false |
| `ACTIVE` field equal to 7 | true | true | true |
| `On` field containing the unit variant `Off` | false | true | false |
| `On` field containing the unit variant `On` | true | true | true |

The last two rows used `.Toggle { On }` and `.Toggle { On: On }`. Both builds accepted the source. The dry run `blood rewrite --to 0.0.26 --from 0.0.25` proposed zero edits to the probe. The constant check on 0.0.22 agreed with 0.0.25.

We reviewed 228 project-owned Blood files, including the studies. We scanned for possible shorthand fields, checked the candidates against declared constants and unit variants, and reviewed the 34 possible collisions. All were expressions or block bodies. We found no affected pattern. A lexical scan and manual review can miss cases. The workspace preview proposed no edits and gave 17 notes covering colour calls, reserved ABI names, test tapes and the viewer environment. The renderer uses its own `Paint.tint`. The reserved prefix is unused, the tape tests do not reject trials and the viewer supplies the environment. A separate `blood check` exposed two missing direct viewer dependencies, `terminal` and `ui.tokens`. Both are now declared.

With matching packages, 0.0.22, 0.0.25 and 0.0.26 each passed all 367 guarded native tests and ran the viewer with closed input on macOS arm64. Upgrading from 0.0.25 produced the same 0.0.26 lockfile and preview as upgrading from 0.0.22. We compared the two endpoint releases directly. The 2,400 live pressure cases, 180 prescribed-pressure pairs, 697 and 42 comparison rows, and both new plots matched byte for byte. In the [previous study](../../docs/DAMPING.md), rebuilding the saved data on 0.0.26 changed floating-point entries in `controls.tsv`, `noise.tsv` and `paired-noise.tsv` by at most $4.27\times10^{-14}$ in absolute value. Counts and both earlier plots agreed. Use 0.0.22 for exact reproduction. This comparison did not rerun every trajectory on the newer compiler.

### Wave commands

The 0.0.26 wave run completed the six standing-wave and eight longer stability checks. A subsequent invalid command returned the correct failure type, but the runtime printed `std.Malformed` without its field. The [wave entry point](../../demos/waves/cli.blood) now catches that type and reports the location before returning status 1. We moved the original demo body into a private function. Both compilers and 0.0.25 rejected the same 21 commands at the expected positions. The old 0.0.26 executable failed the new check. Every saved output of a valid command in the wave checks matched its counterpart before this change on the same compiler.

We compared the 11 distinct particle commands in the [release script](https://github.com/orderandchaos-mkII/deluge-blood/blob/v1.2.3/tools/verify-release.sh) that print CSV files. These cover `sustained`, `speeds`, five transfers, three balance commands and `modes`. We kept each method's file separately where a loop would reuse a filename. **All 41 particle rows were byte-identical on 0.0.25 and 0.0.26.** Two further commands run a separate numerical reference without particles. The largest absolute difference across their 12 rows was below $1.23\times10^{-15}$.

Between 0.0.22 and 0.0.26, however, 38 of the 41 particle rows changed. In the three eight-period runs, the largest absolute difference in harmonic amplitude was 0.00168 percentage points and the largest difference in phase was 0.00000460 cycle. The peak transverse speed ratio differed by up to 0.001055. All three compilers passed the numerical limits. The saved 0.0.22 measurements remain the basis for comparing solver versions.

### Same starting state

The [0.0.24 release](https://github.com/anomalyco/blood/releases/tag/v0.0.24) included a [change to the trigonometric functions](https://github.com/anomalyco/blood/pull/6561). This matters before the first pressure solve. The [wave seeder](../../demos/waves/main.blood) calls `std.f32.sin_cos` to compute two velocity components. To isolate that input we [exchanged initial checkpoints](README.md#compare-compiler-versions) between 0.0.22 and 0.0.26. We chose these five examples after seeing the differences.

| Command | Particles | Sine or cosine differed | Velocity differed | Largest component difference, m/s |
| --- | ---: | ---: | ---: | ---: |
| PIC, 16 cells | 2,048 | 768 | 540 | $1.40\times10^{-9}$ |
| Filtered FLIP, 16 cells | 2,048 | 558 | 454 | $9.31\times10^{-10}$ |
| APIC, 32 cells | 16,384 | 4,581 | 3,769 | $1.86\times10^{-9}$ |
| Filtered FLIP, 32 cells | 16,384 | 4,581 | 3,769 | $1.86\times10^{-9}$ |
| FLIP at 0.98, 48 cells | 55,296 | 15,307 | 12,572 | $1.86\times10^{-9}$ |

For each particle we could reproduce the other build's starting velocities by substituting its sine and cosine into the local velocity calculation. All other initial checkpoint fields matched exactly. With the same input, **all ten final checkpoint payloads matched byte for byte** after decompression. This result covers fields saved in CKP1. It does not establish equality of transient grids at every step.

Each executable still measured the wave with its own maths library. Only trough, crest, harmonic amplitude and phase differed between runs sharing an input. The maximum absolute differences were $3.26\times10^{-7}$, $2.44\times10^{-7}$, $7.88\times10^{-9}$ and $7.31\times10^{-10}$ cycle respectively, rounded up. These small measurement differences coexist with identical saved states. The comparison explains these five cases and provides no general guarantee across hardware or future compilers.

## Timing and instruction counts

We used an Apple M2 Max with 12 CPU cores, 32 GiB of memory, macOS 14.6.1 and Apple Clang 16.0.0. We reused the [full replay executables](README.md#repeat-all-measurements), built with Blood 0.0.22 and `--opt 3`. Each pair compares v1.2.3 with v1.2.2. The [timing design](METHODS.md#timing-design) balances order within a block. Each timing statistic below is a percentage change computed **within** the round before taking the median and range.

The first series ran under variable background load. The one-minute load average fell from 21.74 to 9.69. In round seven at 32 cells, the same filtered command took 6.98 user CPU seconds on the new version and 3.65 on the old. These were the first and last jobs in that round. We retained this observation, collected the hardware counters separately, then repeated the entire schedule once (load averages 9.57 and 9.62). These two extra runs were decided after seeing the first series. We kept all 288 invocations.

| Command | Cells | CPU time, first series (8 pairs) | CPU time, repeat (8 pairs) | Instructions, range (2 pairs) |
| --- | ---: | ---: | ---: | ---: |
| APIC | 32 | −2.86% (−12.90% to +3.42%) | −0.22% (−0.86% to +1.73%) | −0.005% to +0.048% |
| FLIP | 32 | −0.53% (−15.04% to +65.47%) | 0.00% (−1.36% to +0.92%) | −0.015% to +0.013% |
| Filtered FLIP | 32 | +3.34% (−8.21% to +91.23%) | +0.49% (−0.33% to +1.32%) | +0.012% to +0.060% |
| Half layer, APIC | 16 | +2.76% (−3.21% to +58.33%) | −2.86% (−3.51% to −1.77%) | −2.940% to −2.939% |
| APIC | 48 | −0.38% (−3.13% to +2.01%) | +0.63% (−0.75% to +9.27%) | +0.018% to +0.054% |
| FLIP | 48 | −0.40% (−11.56% to +1.86%) | −0.66% (−2.09% to +11.44%) | +0.006% to +0.006% |
| Filtered FLIP | 48 | −0.38% (−1.51% to +0.58%) | +0.39% (−1.68% to +0.96%) | −0.005% to +0.003% |
| Half layer, filtered FLIP | 16 | −1.94% (−3.57% to −0.91%) | −2.12% (−5.76% to −1.21%) | −2.737% to −2.713% |

Median user CPU changes for all six moving-wave commands were below 0.7% in magnitude in the repeat. Their instruction counts changed by less than 0.061% in every pair. We see no consistent speed advantage. For the half-layer commands the repeat showed lower CPU time in all 16 pairs. The corresponding four instruction comparisons fell by 2.71% to 2.94%.

For the ordinary waves the two versions produced byte-identical CSV files in all six cases. The half-layer tests deliberately exercise different pressure calculations and trajectories. They run the same ten initial conditions per command. Their instruction counts include any change in the number of solver iterations. Each executable reproduced its own results in every repetition, including the counter runs. Both the [initial series](results/cost.tsv) and [repeat](results/cost-repeat.tsv) also report elapsed time. The [counter table](results/counter-cost.tsv) includes elapsed cycles and peak memory footprint. These measurements cover whole processes. Memory for the surface arrays is accounted for separately [above](#release-regressions).
