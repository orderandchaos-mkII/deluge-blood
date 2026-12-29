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
sed -E '/^(\.blood\/pkgs\/|terminal\.|verify\.|abi\.|fuzzy\.).*: advice lint\[/d' "$stage/lint" > "$stage/findings"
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
reject_transfer() {
    field=$1
    shift
    if "$stage/waves" transfer "$@" > "$stage/invalid" 2>&1; then
        echo "Unexpectedly accepted transfer $*" >&2
        exit 1
    fi
    grep -Fq "blood failure: { at: $field }" "$stage/invalid" || { cat "$stage/invalid" >&2; exit 1; }
}
reject_transfer 1 24 1 0 1 1
reject_transfer 2 16 17 0 1 1 192 0.02 capillary
reject_transfer 4 16 1 0 -0.5 0
reject_transfer 5 16 1 0 apic 1
reject_transfer 5 16 1 0 0 1
reject_transfer 5 16 1 0 1 1.1
reject_transfer 5 16 1 0 1 nan
reject_transfer 6 16 1 0 1 0 22
reject_transfer 7 16 1 0 1 1 96 0.2
reject_transfer 8 16 1 0 1 1 96 0.02 mixed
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

echo "=== 3. Unpacked Blood libraries and README examples ==="
tools/package.sh "$stage"
unzip -q "$stage"/deluge-blood-*.zip -d "$stage/unpacked"
(
    cd "$stage"/unpacked/deluge-blood-*
    test ! -d .blood && test ! -d extras && test ! -d demos || exit 1
    test -s docs/FREE_SURFACE.md && test -s docs/gravity.svg || exit 1
    test -s docs/STABILITY.md && test -s docs/stability.svg || exit 1
    test -s docs/TRANSFER.md && test -s docs/transfer.svg || exit 1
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
        ' README.md
    }
    solver='### Use the solver independently'
    render='### Render a particle cloud'
    snippet "$solver" 1 > tank/package.blood
    snippet "$solver" 2 > tank/main.blood
    printf 'Workspace { members: ["fluid", "tank"] }\n' > workspace.blood
    tools/blood run --release tank.main
    sed '/^pub fn main()/,$d' tank/main.blood > tank/simulate.blood
    snippet "$render" 1 > tank/package.blood
    printf 'namespace tank\n\n' > tank/main.blood
    snippet "$render" 2 >> tank/main.blood
    printf 'Workspace { members: ["fluid", "render", "tank"] }\n' > workspace.blood
    tools/blood run --release tank.main
    test -s tank.png
)

echo "=== 4. Optional Blood exports and Python SDK ==="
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
