# Study record

[Findings](../../docs/DAMPING.md) · [Run the study](README.md) · [Sources and equations](METHODS.md)

The 2026-12-29 run used an Apple M2 Max, arm64, macOS 14.6.1, Blood 0.0.22 (compiler `609f4152`) and the repository launcher. [The build](build.sh) fixes the two solver revisions. The particle drivers used optimization level 3 and the report used level 2. These were serial trajectories scheduled concurrently as separate processes. Elapsed times under that load would give a poor estimate of relative solver cost.

## Order of work

1. We read the [v1.2.1 motion study](../../docs/ACCURACY.md#is-the-lost-amplitude-visible-in-velocity) before choosing amplitudes. The [main plan](PLAN.md) separates replays from three fresh scan seeds. The interior divergence check was appended after the ordinary control build had started and before the instrumented runs.
2. The [velocity update](TRANSPORT.md) follows Sato and colleagues. Its protocol came after the main study began and reuses the scan and lattice. It has no separate test set.
3. Early operation budgets motivated a [one-mode intervention](HEIGHT.md) on two further seeds. The first 32-cell trial in turn motivated a [whole-column intervention](COLUMN.md). The latter also tests two reserved seeds, regular placements, still water and square modes. We kept both displacements throughout.
4. After the jittered still-water comparison we formulated the [static noise model](NOISE.md). It uses 128 further layouts and keeps the previously specified operator fixed. Its predictions cover the deposited contribution to the initial height. Its outputs have no role in adjusting the solver.
5. We added mixed space and time refinements, a [time-staggering diagnostic](METHODS.md#sensitivity-to-sampling-time), and the steepest adjacent change per unit amplitude as checks on interpretation. The original comparison uses the change per interval. The two measures can disagree with uneven interval lengths. After inspecting the square tanks we repeated the [release timing control](../../docs/ACCURACY.md#how-much-of-the-amplitude-change-follows-from-timing) on their measured periods.
6. After verifying the 1,536 original static cases, we derived a second noise prediction for [paired offsets](PAIRS.md). It uses the same 128 seeds, holding each lower marker and all vertical coordinates fixed. The mean-level check and the paired still-water follow-up came after seeing the result at initialization. Each still-water test changes the placement once, before the first projection. The original wave trajectories retained their initial seeding method.
7. After the paired still-water comparison we added [16 long trajectories](PAIRS.md#check-on-a-moving-surface) to check the new layout under motion. They reuse the main scan and regular controls at 32 cells. Their data have no role in the estimates of the original position, velocity or pressure effects. The bound for every horizontal mode and the link to Gabrielli and Joyce were added after the static and still-water comparisons.

These records were written locally. They have no independent registration or timestamp. We did not use the outcomes to fit correction coefficients. The interpretation and figures were written after examining the results.

## Handoffs and controls

We ran the groups in stages. The [single command](run.sh) reconstructs the final job list from the three case files. During development we edited a shell worker while earlier copies were still being read. Eight finished CSVs were left with temporary names. We reran all eight cases and compared the complete files before counting each trajectory once. Every repeat was byte-identical. The final runner copies its worker before launching the queue.

| Driver | Grid | Seed | Transfer | $A/L$ | Repeated |
| --- | ---: | ---: | --- | --- | ---: |
| Release | 32 | 32452843 | APIC | 0.0225, 0.025 | 2 |
| Release | 32 | 32452843 | Filtered FLIP | 0.0125 | 1 |
| Prior | 48 | 223607 | APIC | 0.01 | 1 |
| Prior and current | 48 | 244949 | Filtered FLIP | 0.015 | 2 |
| Current and zero | 32 | 1299709 | APIC | 0.0225 | 2 |

An earlier sample run had a similar handoff problem. We replaced it with a clean run, then repeated the build after completing the study. Rerunning the static driver reproduced both sets of 1,536 rows byte for byte.

We verified the checksum of the [release archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip). Each of the 80 archived motion histories matched the first 25 fields in all 40 periods, or 80,000 field comparisons. The 24 archived square-mode files matched byte for byte, covering 96 mode trajectories. These checks establish agreement with the original computation. Accuracy still requires an independent comparison.

After inspecting the scan we checked one smaller displacement from the same [release archive](https://github.com/orderandchaos-mkII/deluge-blood/releases/download/v1.2.1/Deluge-v1.2.1-Measurements.zip). To repeat the contrast, pair `bench/effects/controls/small-*.csv` (prior) with `updated/small-*.csv` (current) by filename. At period 40 take 100 times the difference in `harmonic_amplitude`. For errors use period 40 of `reference/r-24-768-0.005.csv`. All 12 jittered pairs gained 0.416 to 2.876 points and moved closer in amplitude and phase. The two regular histories were identical across policies. We checked all 29 files against the ZIP. These are old observations from the release, separate from the planned replay and the new 0.40 to 0.80 scan.

## Reproduction checks

A dry run of the combined scripts uncovered missing destinations for seven pressure variants. We had created those directories separately when running the experiments. The [runner](run.sh) now derives destinations from the job list. We also added a check against the complete case list so that truncating the list cannot silently produce a smaller study. The [report](report.sh) accepts either the full design or the documented sample. A final dry run checked all 948 commands against the expected driver arguments and output paths.

## Completed data

The complete run produced 948 CSVs with 33,072 data rows. There are 30,880 windows from 772 long particle runs, 1,920 windows from 48 independent reference runs, 80 still-water histories and 192 square-tank modes. Two further tables contain 1,536 initial layouts each. The count of 1,044 particle trajectories includes the controls and every repeat of a layout under a different option. There are 584 channel trajectories in the comparison tables. The other 188 long particle runs supply the release and plain-prior baselines.

The final sample build reproduced all 13 driver binaries on this machine. All ten sample histories and the existing sample tables matched byte for byte. The rebuild included 18 successful driver test executions across the variants and six tests of the analysis. Some tests run once per rule. The short sample exercises the entire build and one channel case. We ran the full panel in batches, then used the same reader on their combined output.

The Blood report compared each current trajectory in the main study with its uninstrumented baseline, plus the unmodified pressure experiments under both position rules. Four regular channel controls and eight regular still-water controls agreed exactly after enabling paired offsets. The [compact tables](README.md#read-the-results-without-running-the-solver) reproduced all five derived tables and both SVGs byte for byte.

We also checked the numerical reductions using separate local Python calculations. All 584 channel rows and 48 reference rows matched the histories. The largest absolute discrepancy among the 1,051 summary rows was $3.56\times10^{-15}$ or less. The corresponding maximum for the 154 short-control rows was below $4.27\times10^{-14}$. Direct integration of the quadratic weights and separate comparisons of the two placements agreed with the reported noise estimates and speed comparisons. Simulation, the nonlinear reference and the analysis distributed with the study are in Blood.

We tested malformed inputs on disposable copies. The reader rejected 16 damaged sample histories, including wrong controls, missing data, a nonfinite field and changes to intermediate energy and mode terms. It rejected 27 single-field changes in the compact inputs and a separate truncation of each of the 11 input tables. The intact inputs regenerated the same results before and after these checks. These checks cover specific faults. For independent verification of file contents, use the digest below.

### Accounting and rounding

The 328 instrumented trajectories checked the two identities at 2,611,528 successive step endpoints. The largest discrepancies, in the normalization of the [energy and mode budgets](METHODS.md#kinetic-and-gravitational-accounting), were $3.95\times10^{-10}$ and $2.97\times10^{-13}$ or less. All 13,120 reported windows agreed with the saved bounds when summed in the driver's order.

A separate check with compensated summation exceeded the recorded energy residual by more than $10^{-12}$ at two windows. The recorded maximum uses left-to-right double-precision addition. Some of the force and projection totals exceed 35,000 in magnitude with opposite signs. At that scale adjacent representable numbers differ by about $7.28\times10^{-12}$.

We rechecked every window by converting the recorded binary64 terms back to exact fractions and adding them without intermediate rounding. The largest absolute residual was below $3.69\times10^{-10}$ for energy and $2.83\times10^{-13}$ for the mode. The exact sum and the driver's ordered sum differed by no more than the sum of half a unit in the last place at each addition. The measured residual bounds apply to the specified order of operations. They do not bound physical energy loss.

### Identifying the raw files

The SHA-256 of the sorted checksum list for the 950 files in `data/` is `98762290e0956bdd41f897e051e21b8e1dbc079c55d0d6e953024f15f57cdaf5`. Run the following from the study output directory or the root of the measurements bundle. Names are relative to that directory. This identifies the original data even if results on another processor differ.

```sh
export LC_ALL=C
find data -type f | sort | xargs -n 40 shasum -a 256 | shasum -a 256
```
