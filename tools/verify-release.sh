#!/bin/sh
# Run the release checks on the workspace and the actual, unpacked ZIP.
set -eu
cd "$(dirname "$0")/.."
mkdir -p .work
stage=$(mktemp -d .work/verify.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
export BLOOD_NO_VERDICT_CACHE=1

echo "=== 1. Workspace, lint and guarded native tests ==="
cp package.lock "$stage/pinned"
tools/blood pkg fetch
tools/blood check
cmp package.lock "$stage/pinned"
if ! tools/blood --frozen lint > "$stage/lint" 2>&1; then
    cat "$stage/lint" >&2
    exit 1
fi
# These advisories come from the pinned Blood packages. Compiler failures
# and diagnostics from the repository must still fail the check.
sed -E '/^(\.blood\/pkgs\/|terminal\.|verify\.|abi\.|fuzzy\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' "$stage/lint" > "$stage/findings"
if [ -s "$stage/findings" ]; then
    cat "$stage/findings" >&2
    exit 1
fi
tools/blood --frozen test --engine native --release --guard

echo "=== 2. Free drops, standing waves, dam break, moving image, GPU preview and viewer ==="
tools/blood --frozen build drops.main --opt 3 -o "$stage/drops"
"$stage/drops" verify
"$stage/drops" width 16 > "$stage/width.csv"
test "$(wc -l < "$stage/width.csv")" -eq 5
"$stage/drops" pair 32 > "$stage/pair.csv"
test "$(wc -l < "$stage/pair.csv")" -eq 145
tools/blood --frozen build waves.main --opt 3 -o "$stage/waves"
"$stage/waves" verify
"$stage/waves" sustained 24 1 > "$stage/sustained.csv"
test "$(wc -l < "$stage/sustained.csv")" -eq 5
"$stage/waves" speeds 32 > "$stage/speeds.csv"
test "$(wc -l < "$stage/speeds.csv")" -eq 5
"$stage/waves" transfer 16 1 519 1 1 96 0.01 gravity > "$stage/transfer.csv"
awk -F, 'NR==1 && $24=="harmonic_amplitude" && $25=="phase_cycles" { header=1 }
    NR==2 && NF==25 && $1=="FLIP" && $3==519 && $4==2 && $5==96 && $6==16 &&
    $7=="gravity" && $8==0.01 && $9==1 && $19==1 && $20==1 && $24>0.8 && $24<1.2 { data=1 }
    END { exit !(NR==2 && header && data) }' "$stage/transfer.csv"
"$stage/waves" transfer 16 1 0 0 0 > "$stage/pic.csv"
awk -F, 'NR==2 && $1=="PIC" && $19==0 && $20==0 { ok=1 } END { exit !(NR==2 && ok) }' "$stage/pic.csv"
"$stage/waves" reference 12 4 192 0.02 > "$stage/reference.csv"
awk -F, 'NR==1 && $8=="phase_cycles" && $10=="energy_ratio" { header=1 }
    NR>1 && NF==10 && $1==12 && $2==192 && $3==0.02 && $4==NR-1 &&
    $7>0.999 && $7<1.001 && $9>-1e-12 && $9<1e-12 && $10>0.9999999 && $10<1.0000001 { good++ }
    END { exit !(NR==5 && header && good==4 && $8 > -0.0014 && $8 < -0.0013) }' "$stage/reference.csv"
for method in apic filtered; do
    "$stage/waves" balance 32 93871 "$method" > "$stage/balance.csv"
    awk -F, -v kind="$method" 'NR==1 && $6=="head_rms_cells" && $9=="peak_speed" && $12=="peak_rms" { header=1 }
        NR==2 && NF==14 && $1==kind && $2==32 && $3==93871 && $4==16384 && $5>=192 && $5<=193 &&
        $6>0 && $6<0.011 && $7<$6*5 && $8>0 && $9>=$8 && $9<0.0026 &&
        $10>0 && $10<=$5 && $12>0 && $12<0.0002 && $13>0 && $13<=$12 && $14<=$12 { data=1 }
        END { exit !(NR==2 && header && data) }' "$stage/balance.csv"
done
# Keep the phase gain without accepting a vanishing wave. Compare each
# Fourier window to the independent nonlinear solution at the same A/L.
"$stage/waves" reference 16 8 384 0.02 > "$stage/target.csv"
# In the 48-cell case the first height filter passed both error limits
# yet produced fast markers in window five. Check the local speeds too.
for method in apic filtered blend; do
    cells=32
    case "$method" in
        apic) fraction=apic; fit=0 ;;
        filtered) fraction=1; fit=1 ;;
        blend) cells=48; fraction=0.98; fit=0 ;;
    esac
    "$stage/waves" transfer "$cells" 8 93871 "$fraction" "$fit" > "$stage/phase.csv"
    awk -F, -v method="$method" -v cells="$cells" -v fraction="$fraction" -v fit="$fit" '
        function number(v) { return v ~ /^-?[0-9]+([.][0-9]+)?([eE][+-]?[0-9]+)?$/ }
        FNR==1 {
            if (FNR==NR && (NF!=10 || $7!="harmonic_amplitude" || $8!="phase_cycles")) bad++
            if (FNR!=NR && (NF!=25 || $14!="max_fast_count" || $24!="harmonic_amplitude" || $25!="phase_cycles")) bad++
            next
        }
        FNR==NR {
            if (NF==10 && $4==FNR-1 && number($7) && $7>0.99 && $7<1.01 &&
                number($8) && $8<0 && $8>-0.005) { a[FNR]=$7; p[FNR]=$8 }
            next
        }
        {
            limit=(method=="blend" ? 2.0 : 1.5)
            if (!(FNR in a) || NF!=25 || !number($2) || $2!=0.72 || $3!=93871 || $4!=cells/8 || $5!=192 || $6!=cells ||
                $7!="gravity" || $8!=0.02 || $9!=FNR-1 || !number($13) || $13<0.9 || $13>=limit ||
                $14!~/^0$/ || !number($19) || !number($20) || $20!=fit ||
                !number($24) || !number($25) || $24-a[FNR]<=-0.05 || $24-a[FNR]>=0.05 ||
                $25-p[FNR]<=-0.01 || $25-p[FNR]>=0.01 ||
                (method=="apic" ? ($1!="APIC" || $19!=0) : ($1!="FLIP" || $19!=fraction))) {
                print method, "wave regression at window", FNR-1, "amplitude", $24, "phase", $25, "peak", $13
                bad++
            }
        }
        END { exit !(NR==18 && FNR==9 && !bad) }' "$stage/target.csv" "$stage/phase.csv"
done
"$stage/waves" balance 32 0 apic > "$stage/level.csv"
awk -F, 'NR==2 && $3==0 && $7<0.00001 && $9<0.000001 { data=1 }
    END { exit !(NR==2 && data) }' "$stage/level.csv"
"$stage/waves" modes 16 2 0 flip > "$stage/modes.csv"
awk -F, 'NR==1 && $11=="period_ratio" && $14=="max_speed_ratio" { header=1 }
    NR>1 && NF==14 && $1=="flip" && $2==16 && $3==2 && $4==0 && $7==16384 &&
    $8>=384 && $8<=385 && $10==3 && $11>0.95 && $11<1.12 && $12>0.7 && $12<1.2 && $14>0.8 && $14<1.5 { good++ }
    NR==4 && $5==2 && $6==1 { ratio=$11 }
    END { exit !(NR==5 && header && good==4 && $5==1 && $6==2 && $11-ratio<0.0001 && $11-ratio>-0.0001) }' "$stage/modes.csv"
sh tools/verify-wave-inputs.sh "$stage/waves"
tools/blood --frozen build dam.main --opt 3 -o "$stage/dam"
if [ "${FULL_DAM:-0}" = 1 ]; then "$stage/dam" verify full; else "$stage/dam" verify; fi
if [ "${FULL_SPAN:-0}" = 1 ]; then "$stage/dam" span; else "$stage/dam" span 12; fi
if ! "$stage/dam" compare 12 "$stage/column.svg" > "$stage/probes.csv" 2> "$stage/errors.csv"; then
    cat "$stage/errors.csv" >&2
    exit 1
fi
test "$(wc -l < "$stage/probes.csv")" -eq 113
test "$(wc -l < "$stage/errors.csv")" -eq 13
grep -q '</svg>' "$stage/column.svg"
"$stage/dam" filtered 12 > "$stage/filtered.csv"
awk -F, 'NR>1 && $1==12 && $2==(NR==2 ? 8 : 12) && $8=="true" { good++ }
    END { exit !(NR==3 && good==2) }' "$stage/filtered.csv"
"$stage/dam" factors 12 > "$stage/factors.csv"
test "$(wc -l < "$stage/factors.csv")" -eq 17
tools/blood --frozen build showcase.main --opt 3 -o "$stage/showcase"
"$stage/showcase" quality > "$stage/quality.csv"
test "$(wc -l < "$stage/quality.csv")" -eq 9
for scene in tension-flip tension-filtered; do
    "$stage/showcase" "$scene" "$stage/$scene" 1 32 18 1
    test -s "$stage/$scene/0001.png"
done
tools/blood --frozen build preview.main --opt 3 -o "$stage/preview"
"$stage/preview" "$stage/gpu"
for source in classify.wgsl p2g.wgsl preview.wgsl preview.metal index.html; do
    test -s "$stage/gpu/$source"
done
tools/blood --frozen build viewer.main --opt 3 -o "$stage/viewer"
"$stage/viewer" </dev/null >/dev/null

echo "=== 3. Standing-wave analysis from the saved observations ==="
# These checks also work in a shallow checkout without the historical solver tags.
study=research/damping
sh "$study/report.sh" tables "$stage/report"
for table in summary controls noise paired-noise layout; do
    cmp "$study/results/$table.tsv" "$stage/report/$table.tsv"
done
for plot in damping depth-noise; do
    cmp "docs/$plot.svg" "$stage/report/$plot.svg"
done

# A partial job list must fail before the reader touches any trajectory.
mkdir -p "$stage/incomplete/data"
cat "$study/cases.txt" "$study/height.txt" "$study/reserved.txt" |
    sed '$d' > "$stage/incomplete/cases.txt"
if sh "$study/report.sh" "$stage/incomplete" "$stage/partial" 2> "$stage/rejection"; then
    echo 'Accepted a truncated standing-wave study' >&2
    exit 1
fi
grep -Fxq 'Expected the full study or the sample manifest' "$stage/rejection"
test ! -e "$stage/partial"

echo "=== 4. Surface pressure, rotation and mixed waves ==="
study=research/balance
# Exercise the checkout's solver on both sides of the crossing, then
# regenerate the historical summaries and figures from the fixed tables.
sh "$study/report.sh" release "$stage/balance"
cmp "$study/results/summary.tsv" "$stage/balance/summary.tsv"
for plot in balance mixed-waves; do
    cmp "docs/$plot.svg" "$stage/balance/$plot.svg"
done
sh "$study/offsets.sh" tables "$stage/offset-summary"
cmp "$study/results/offsets/summary.tsv" "$stage/offset-summary/summary.tsv"
sh "$study/offsets.sh" run "$stage/offsets"
# Validate the order and paired reduction of the timing data without
# imposing a machine-dependent limit on the CI runners.
sh "$study/cost.sh" "$study/results/times.tsv" "$stage/cost"
cmp "$study/results/cost.tsv" "$stage/cost/cost.tsv"
sh "$study/cost.sh" "$study/results/times-repeat.tsv" "$stage/repeat"
cmp "$study/results/cost-repeat.tsv" "$stage/repeat/cost.tsv"
sh "$study/cost.sh" "$study/results/counters.tsv" "$stage/instructions"
cmp "$study/results/counter-cost.tsv" "$stage/instructions/cost.tsv"

# Check the saved observations and recompute first-step predictions. The
# full historical simulation replay is separate from the release check.
echo "=== 4b. Still water, opposite launches, capillary response and dam-break scores ==="
sh research/water/report.sh tables "$stage/water"
sh research/column/report.sh tables "$stage/column-scores"

echo "=== 4c. Vortex, tracking and small-wave comparisons ==="
sh research/vortex/report.sh tables "$stage/vortex"
sh research/enclosed/compare.sh research/enclosed/results
sh research/enclosed/energy.sh tables "$stage/kinetic"

echo "=== 4d. Wave components and step size ==="
sh research/wave-components/report.sh tables "$stage/wave-components"

echo "=== 4e. Surface detail, image error and render time ==="
sh research/optics/report.sh "$stage/optics"

echo "=== 5. Unpacked Blood libraries and README examples ==="
tools/package.sh "$stage"
unzip -q "$stage"/deluge-blood-*.zip -d "$stage/unpacked"
(
    cd "$stage"/unpacked/deluge-blood-*
    test ! -d .blood && test ! -d extras && test ! -d demos && test ! -d research || exit 1
    test -s docs/FREE_SURFACE.md && test -s docs/gravity.svg || exit 1
    test -s docs/STABILITY.md && test -s docs/stability.svg || exit 1
    test -s docs/TRANSFER.md && test -s docs/transfer.svg || exit 1
    test -s docs/ACCURACY.md && test -s docs/accuracy.svg || exit 1
    test -s docs/DAMPING.md && test -s docs/damping.svg && test -s docs/depth-noise.svg || exit 1
    test -s docs/BALANCE.md && test -s docs/balance.svg && test -s docs/mixed-waves.svg || exit 1
    cp package.lock ../pinned
    tools/blood pkg fetch
    tools/blood check
    cmp package.lock ../pinned
    tools/blood --frozen test --engine native
    # Compile the actual excerpts in the archive. The second example keeps
    # the simulation and replaces the entry point and package manifest.
    mkdir tank
    snippet() {
        awk -v section="$1" -v n="$2" '
            /^### / { active=($0==section); k=0 }
            active && /^```blood$/ { k++; body=1; next }
            /^```$/ { body=0 }
            active && body && k==n { print }
        ' "${3:-README.md}"
    }
    solver='### Use the solver independently'
    render='### Render a particle cloud'
    snippet "$solver" 1 > tank/package.blood
    snippet "$solver" 2 > tank/main.blood
    printf 'Workspace { members: ["fluid", "tank"] }\n' > workspace.blood
    tools/blood run --release tank.main
    sed '/^pub fn main()/,$d' tank/main.blood > tank/simulate.blood
    snippet '### Fully filled tanks' 1 API.md > tank/main.blood
    tools/blood run --release tank.main
    snippet "$render" 1 > tank/package.blood
    printf 'namespace tank\n\n' > tank/main.blood
    snippet "$render" 2 >> tank/main.blood
    printf 'Workspace { members: ["fluid", "render", "tank"] }\n' > workspace.blood
    tools/blood run --release tank.main
    test -s tank.png
    # Same surface at two resolutions, using the API's pooled captures.
    sed -e 's/optics.RenderSettings.new(.Standard, 640, 400)/optics.RenderSettings.detail(640, 400)/' \
        -e '/^    let view =/,$d' tank/main.blood > tank/main.tmp
    snippet '### Preview a final surface' 1 API.md >> tank/main.tmp
    printf '}\n' >> tank/main.tmp
    mv tank/main.tmp tank/main.blood
    tools/blood run --release tank.main
    test -s draft.png && test -s detail.png || exit 1
)

echo "=== 6. Optional Blood exports and Python SDK ==="
case "$(uname -s)" in
    Darwin) lib_ext=dylib ;;
    *) lib_ext=so ;;
esac
lib_path="$stage/libdeluge.$lib_ext"
tools/blood --frozen build deluge.cabi --emit cdylib --emit-header "$stage/deluge.h" -o "$lib_path"
python3 -B - "$lib_path" <<'PY'
import sys
sys.path.insert(0, "extras/cabi")
from deluge import DelugeSolver

sim = DelugeSolver(sys.argv[1], width=0.4, depth=0.4, height=0.4, cell_h=0.08)
assert sim.abi_version == 0x01000000
initial = sim._checkpoint
try:
    sim.step(steps=3, max_particles=1)
except BufferError:
    assert initial == sim._checkpoint
else:
    raise AssertionError("A short output buffer must leave the solver intact")
xyz = sim.step(steps=3)
assert len(xyz) > 0 and len(xyz) % 3 == 0
ply = sim.extract_ply(xyz, samples_per_cell=1.0)
assert ply.startswith(b"ply\n") and len(ply) > 64
rgb = sim.render_rgb8(xyz, width=16, height=12, samples=1, tonemap=3, sky_preset=2, denoise_passes=1)
assert len(rgb) == 16 * 12 * 3 and len(set(rgb)) > 8
print(f"Python SDK OK, version=0x{sim.abi_version:08x} pts={len(xyz)//3} ply={len(ply)}B rgb={len(rgb)}B")
PY

if [ -n "${RELEASE_DIR:-}" ]; then
    mkdir -p "$RELEASE_DIR"
    cp "$stage"/deluge-blood-*.zip "$stage/deluge.h" "$RELEASE_DIR/"
    cp "$stage/gpu/index.html" "$RELEASE_DIR/Deluge-WebGPU.html"
fi
echo "=== All release gates passed ==="
