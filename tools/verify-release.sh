#!/bin/sh
# End-to-end release verification gate: checks, zero repo lint, full native tests,
# standalone library archive verification, and C11 shared library + Python SDK test.
set -eu
cd "$(dirname "$0")/.."

echo "=== 1. Workspace fetch, check, lint and native tests ==="
mkdir -p .work
tools/blood pkg fetch
tools/blood check
lint_out=$(tools/blood lint 2>&1 | grep -vE '^(\.blood/pkgs/|terminal\.|verify\.|abi\.|fuzzy\.)' || true)
if [ -n "$lint_out" ]; then
    echo "Unexpected repo lint findings:" >&2
    printf '%s\n' "$lint_out" >&2
    exit 1
fi
echo "ok: lint (0 repo findings)"
tools/blood test --engine native

echo "=== 2. Standalone library verification (fluid + render only) ==="
stage=$(mktemp -d .work/verify-standalone.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/fluid" "$stage/render" "$stage/tools"
cp fluid/*.blood "$stage/fluid/"
cp render/*.blood "$stage/render/"
cp tools/blood tools/clang-darwin "$stage/tools/"
cp LICENSE README.md API.md ROADMAP.md CHANGELOG.md "$stage/"
printf 'Workspace {\n    members: ["fluid", "render"]\n}\n' > "$stage/workspace.blood"
(
    cd "$stage"
    ./tools/blood pkg lock
    ./tools/blood check
    ./tools/blood test --engine native
)

echo "=== 3. Native C11 cdylib + header + Python ctypes SDK ==="
case "$(uname -s)" in
    Darwin) lib_ext=dylib ;;
    *) lib_ext=so ;;
esac
lib_path=".work/libdeluge.$lib_ext"
tools/blood build deluge.cabi --emit cdylib --emit-header .work/deluge.h -o "$lib_path"
python3 - "$lib_path" <<'PY'
import sys
sys.path.insert(0, "extras/cabi")
from deluge import DelugeSolver

sim = DelugeSolver(sys.argv[1], width=0.4, depth=0.4, height=0.4, cell_h=0.08)
assert sim.abi_version == 0x01000000
xyz = sim.step(steps=3)
assert len(xyz) > 0 and len(xyz) % 3 == 0
ply = sim.extract_ply(xyz, samples_per_cell=1.0)
assert ply.startswith(b"ply\n") and len(ply) > 64
rgb = sim.render_rgb8(xyz, width=16, height=12, samples=1, tonemap=3, sky_preset=2, denoise_passes=1)
assert len(rgb) == 16 * 12 * 3
print(f"Python C ABI OK: version=0x{sim.abi_version:08x} pts={len(xyz)//3} ply={len(ply)}B rgb={len(rgb)}B")
PY

echo "=== All release gates passed ==="
