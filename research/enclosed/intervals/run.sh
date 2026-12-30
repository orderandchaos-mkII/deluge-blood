#!/bin/sh
# Build the client and run all 24 groups in a stable order.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1 BLOOD_THREADS=1
test "$#" -eq 1 && test ! -e "$1" || { echo 'Usage: sh run.sh NEW_RESULTS' >&2; exit 2; }
jobs=${JOBS:-2}
case "$jobs" in 1|2|3|4|5|6|7|8) ;; *) exit 2 ;; esac
mkdir -p "$1"
dst=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../../.." && pwd)
tool=$root/tools/blood
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
stage=$(CDPATH='' cd "$stage" && pwd)
cd "$here"
for file in PLAN.sha256 CLIENT.sha256; do
    if command -v sha256sum >/dev/null; then sha256sum -c "$file"
    else shasum -a 256 -c "$file"; fi
done
cd "$stage"
mkdir fluid intervals
cp "$root"/fluid/*.blood fluid/
cp "$here/probe.blood.in" intervals/main.blood
printf '%s\n' 'Workspace { members: ["fluid","intervals"] }' > workspace.blood
printf '%s\n' 'Package { name: "intervals", entry: "intervals.main", deps: [Dep { name: "deluge", caps: [.Scheduler] }] }' > intervals/package.blood
cp "$root/research/damping/package.lock" package.lock
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' package.lock)
test -n "$digest"
if test -d "$root/.blood/pkgs/$digest"; then
    mkdir -p .blood/pkgs
    cp -R "$root/.blood/pkgs/$digest" .blood/pkgs/
else
    "$tool" pkg fetch
fi
"$tool" --version
"$tool" check
cmp "$root/research/damping/package.lock" package.lock
"$tool" --frozen lint > lint 2>&1 || { cat lint; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' lint > findings
if test -s findings; then cat findings; exit 1; fi
"$tool" --frozen test --release --guard --engine native -k intervals
"$tool" --frozen build intervals.main --opt 3 -o "$stage/probe"
for n in 16 32; do
    for seed in 0 73019 99191; do
        for nu in 0 1 4 8; do echo "$n $seed $nu"; done
    done
done > cases
xargs -P "$jobs" -n 3 /bin/sh -c '
    set -eu
    file="$1-$2-$3.tsv"
    ./probe "$1" "$2" "$3" > "$file"
    test "$(wc -l < "$file")" -eq 20
    echo "Measured $file"
' _ < cases
printf 'n\tseed\tnu\tschedule\tsteps\tstarts\ttime\tmarkers\tinitial\tmeasured\tanalytic_sample\tretained\texact\tmarker_l2\tspeed_l2\tdirection_l2\tface_l2\n' > observations.tsv
while read -r n seed rate; do cat "$n-$seed-$rate.tsv" >> observations.tsv; done < cases
test "$(wc -l < observations.tsv)" -eq 481
cp observations.tsv "$dst/observations.tsv"
echo 'Recorded 480 observations.'
