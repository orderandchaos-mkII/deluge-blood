#!/bin/sh
# Build from the tagged solver without writing into the checkout.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 1 || { echo "Usage: sh $0 NEW_BINARY_DIRECTORY" >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
cd "$here/../.."
test "$(git rev-parse v1.2.1^{commit})" = 9da4b756ff0fbac4ce547fc2a93025d01415a5b2
test "$(git rev-parse v1.2.0^{commit})" = 12e8f06b4102c54589eca3ff5d5b6410df01572f
mkdir "$1"
bin=$(CDPATH='' cd "$1" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
git archive v1.2.1 fluid demos/waves tools/blood tools/clang-darwin > "$stage/input.tar"
tar -xf "$stage/input.tar" -C "$stage"
git show v1.2.0:fluid/volume.blood > "$stage/prior.txt"
cp "$here/package.lock" "$stage/"
printf '%s\n' 'Workspace { members: ["fluid","demos/waves"] }' > "$stage/workspace.blood"
digest=$(awk -F'"' '/hash: "blake3:/ {print substr($2,8)}' "$here/package.lock")
test -n "$digest"
if test -d ".blood/pkgs/$digest"; then
    mkdir -p "$stage/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$stage/.blood/pkgs/"
else
    (cd "$stage" && tools/blood pkg fetch)
fi
cd "$stage"
tools/blood --version
tools/blood check
cmp package.lock "$here/package.lock"
tools/blood --frozen build waves.main --opt 3 -o "$bin/waves"

check_lint() {
    tools/blood --frozen lint > lint.log 2>&1 || { cat lint.log; exit 1; }
    sed '/^verify\..*: advice lint\[/d; /^\.blood\/pkgs\/[a-z0-9]*\/.*: advice lint\[.*(verify\./d' lint.log > findings.log
    if test -s findings.log; then cat findings.log; exit 1; fi
}

# Reflect horizontal offsets once, immediately after seeding a motionless
# channel. Restore both files before building any other variant.
build_paired_balance() {
    cp "$here/pairing.blood" fluid/
    mv demos/waves/balance.blood balance-source.txt
    sed '/^    s\.seed /a\
    s.pair_horizontal_offsets()
' balance-source.txt > demos/waves/balance.blood
    test "$(grep -c '^    s\.pair_horizontal_offsets()$' demos/waves/balance.blood)" -eq 1
    tools/blood check
    check_lint
    tools/blood --frozen build waves.main --opt 3 -o "$bin/paired-$1"
    mv balance-source.txt demos/waves/balance.blood
    mv fluid/pairing.blood "pairing-$1.used"
}
build_paired_balance original

# The moving layout changes the samples of the initial velocity too.
cp "$here/pairing.blood" "$here/paired_wave.blood" fluid/
sed 's/^    s\.seed {/    s.seed_paired_wave {/' demos/waves/main.blood > main-paired.blood
test "$(grep -c '^    s\.seed_paired_wave {' main-paired.blood)" -eq 1
mv main-paired.blood demos/waves/main.blood
tools/blood check
check_lint
tools/blood --frozen test --engine native --guard --release -k "paired wave markers"
tools/blood --frozen build waves.main --opt 3 -o "$bin/seeded-current"
tar -xf input.tar demos/waves/main.blood
mv fluid/pairing.blood pairing-wave.used
mv fluid/paired_wave.blood paired_wave.used

# A separate pressure-depth probe that sees only instantaneous columns.
cp "$here/column.blood" fluid/
patch -s -p1 < "$here/column.patch"
build_paired_balance column
for rule in current prior; do
    if test "$rule" = prior; then cp prior.txt fluid/volume.blood; fi
    tools/blood check
    check_lint
    tools/blood --frozen test --engine native --guard --release -k "column experiment"
    tools/blood --frozen build waves.main --opt 3 -o "$bin/column-$rule"
done

# The noise probe records the initial pressure assembly on fresh layouts.
# Build it separately to keep the long-run driver unchanged.
tar -xf input.tar fluid/volume.blood
cp "$here/noise.blood" "$here/pairing.blood" fluid/
cp "$here/static.blood" demos/waves/
sed '/^    let args = std.os.args()$/a\
    if !args.is_empty() && (args[0] == "noise" || args[0] == "paired") { static_probe(args[0] == "paired")?; return }
' demos/waves/main.blood > main-noise.blood
mv main-noise.blood demos/waves/main.blood
tools/blood check
check_lint
tools/blood --frozen test --engine native --guard --release -k "paired static markers"
tools/blood --frozen build waves.main --opt 3 -o "$bin/static"
mv fluid/noise.blood noise.blood.used
mv fluid/pairing.blood pairing-static.used
mv demos/waves/static.blood static.blood.used
mv fluid/column.blood column.blood.used
tar -xf input.tar fluid demos/waves

# Single-mode surface experiment in a second, isolated workspace copy.
# Compare to a clean binary for each choice of position correction.
cp prior.txt fluid/volume.blood
tools/blood check
tools/blood --frozen build waves.main --opt 3 -o "$bin/plain-prior"
cp "$here/cut.blood" fluid/
patch -s -p1 < "$here/cut.patch"
for rule in prior current; do
    if test "$rule" = current; then tar -xf input.tar fluid/volume.blood; fi
    tools/blood check
    check_lint
    tools/blood --frozen test --engine native --guard --release -k "surface coefficient intervention"
    tools/blood --frozen build waves.main --opt 3 -o "$bin/cut-$rule"
done
mv fluid/cut.blood cut.blood.used
tar -xf input.tar fluid demos/waves

# Separate study of velocity transport. Build the two position policies
# with the same velocity correction and the unmodified pressure solver.
cp "$here/transport.blood" fluid/
patch -s -p1 < "$here/transport.patch"
for rule in current prior; do
    if test "$rule" = prior; then cp prior.txt fluid/volume.blood; fi
    tools/blood check
    check_lint
    tools/blood --frozen test --engine native --guard --release -k "velocity transport applies"
    tools/blood --frozen build waves.main --opt 3 -o "$bin/transport-$rule"
done
mv fluid/transport.blood transport.blood.used
tar -xf input.tar demos/waves fluid/volume.blood

# Derive the monitored grid step from the release. Retain an untouched
# step function for the equivalence tests. No source patch in the checkout.
cp "$here/observe.blood" "$here/interior.blood" "$here/diagnostic_tests.blood" fluid/
(
    printf '%s\n' 'namespace deluge' '@overflow(wrap)'
    sed -n '/^priv fn volume_defect(/,/^}/p' prior.txt |
        sed 's/^priv fn volume_defect(/priv fn prior_defect(/'
    sed -n '/^priv fn solve_grid(/,/^}/p' fluid/solver.blood |
        awk '
            /^priv fn solve_grid\(/ {
                print "priv fn measured_grid(mut s: Solver,dt: f32,mut q: Study) {"
                next
            }
            /^    faces\(/ {
                print "    q.deposited = grid_square(s,true)"
                print "    std.slice.copy_from(mut q.shape.raw,s.occupied)"
                count++
            }
            {print}
            /^    assemble_pressure\(/ {
                print "    before_projection(s,mut q)"
                count++
            }
            END {if (count!=2) exit 1}'
) > fluid/stages.blood
patch -s -p1 < "$here/instrument.patch"
tools/blood check
check_lint
tools/blood --frozen test --engine native --guard --release -k "damping diagnostic"
tools/blood --frozen build waves.main --opt 3 -o "$bin/observe"
