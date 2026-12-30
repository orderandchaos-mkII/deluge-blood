#!/bin/sh
# Called by report.sh after checking the unaltered measurements.
# Exercise the Blood input checks independently of the checksum check.
set -eu
export LC_ALL=C
test "$#" -eq 3 && test -x "$1" && test -d "$2" && test -d "$3"
program=$1
cases=$2
data=$3
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir "$scratch/in" "$scratch/out"
cp "$data"/*.tsv "$scratch/in/"
check_one() {
    name=$1
    input=$data/$2.tsv
    changed=$scratch/in/$2.tsv
    awk -F '\t' -v OFS='\t' -v row="$3" -v col="$4" -v value="$5" '
        NR==row && col<=NF { $col=value; changed=1 }
        { print }
        END { if (!changed) exit 1 }
    ' "$input" > "$changed"
    if cmp -s "$input" "$changed"; then echo "No change for $name" >&2; exit 1; fi
    if "$program" "$cases" "$scratch/in" "$scratch/out" yes yes yes yes >"$scratch/status" 2>&1; then
        echo "Accepted damaged input for $name" >&2
        exit 1
    fi
    if ! grep -Eq 'blood failure: \{ at: [0-9]+ \}|Malformed' "$scratch/status"; then
        cat "$scratch/status" >&2
        exit 1
    fi
    cp "$input" "$changed"
}
check_one nonfinite_speed reserved 2 12 NaN
check_one wrong_energy_target reserved 4 19 0.20
check_one repeated_timing_slot timing 3 4 1
check_one inadequate_reference reference 9 9 1.1e-7
check_one wrong_cube_seed cube 2 2 67489
check_one bad_interpolated_error blend 2 7 0.015
check_one passive_dye_affecting_solver dye 4 9 0.002345
check_one reversed_wave_sign waves 67 6 1
check_one wrong_frequency clock 32 10 200
check_one different_repeat steps-rotation 3 12 0.01
check_one inconsistent_step_count steps-water 194 7 192
check_one different_launch_speed steps-water 194 20 0.007
check_one wrong_marker_count refinement 2 10 17
check_one negative_memory rss 2 4 -8
check_one wrong_timed_step steps-cost 2 5 16
"$program" "$cases" "$scratch/in" "$scratch/out" yes yes yes yes
for file in "$scratch/out/"*; do cmp "$file" "out/${file##*/}"; done
echo "Rejected 15 altered observations and reproduced the report after restoring them"
