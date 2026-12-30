#!/bin/sh
# Self-contained research supplement, with the tagged library and a frozen client.
set -eu
export LC_ALL=C TZ=UTC COPYFILE_DISABLE=1
umask 022
test "$#" -eq 1 && test -d "$1" || { echo 'Usage: sh research/vortex/package.sh OUTPUT_DIRECTORY' >&2; exit 2; }
name=Deluge-v1.2.3-Vortex-Accuracy
dst=$(CDPATH='' cd "$1" && pwd)/$name.zip
test ! -e "$dst" || { echo "$dst already exists" >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
cd "$here/../.."
rev=a8f4591673dee9df46d514628acce81c1624a735
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
root=$stage/$name
study=$root/research/vortex
mkdir "$root"
sh "$here/report.sh" tables "$stage/report"
sh "$here/source.sh" "$root"
mv "$root/in.tar" "$stage/tag.tar"
git ls-tree -r --name-only "$rev" fluid tools/blood tools/clang-darwin research/damping/package.lock > "$stage/list"
hash_entries() {
    if command -v sha256sum >/dev/null; then xargs sha256sum; else xargs shasum -a 256; fi
}
mkdir -p "$study"
(cd "$root" && hash_entries < "$stage/list" > "$study/ARCHIVE-SOURCE.sha256")
# Include the historical accuracy note as context. Send its other links to the tag.
git archive "$rev" LICENSE docs/ACCURACY.md docs/accuracy.svg > "$stage/background.tar"
tar -xf "$stage/background.tar" -C "$root"
url="https://github.com/orderandchaos-mkII/deluge-blood/tree/$rev"
sed -E "s%\\]\\(\\.\\./(demos|research|tools|extras|render|README|API)%]($url/\\1%g; s%\\]\\(([A-Za-z_-]+[.]md|depth-noise[.]svg)%]($url/docs/\\1%g" "$root/docs/ACCURACY.md" > "$stage/background"
mv "$stage/background" "$root/docs/ACCURACY.md"
# Explicitly limit the supplement to source, plans, tables and controls.
cp "$here"/*.blood "$here"/*.diff "$here"/*.sha256 "$study/"
for doc in PLAN DEVELOPMENT CONFIRMATION REFINEMENT SETTINGS README METHODS REPRODUCE RECORD; do cp "$here/$doc.md" "$study/"; done
for script in build compare guide inputs negative refine report run source timing; do cp "$here/$script.sh" "$study/"; done
for dir in analysis driver cube/probe cube/reference paths paths/dye waves guide nonlinear; do
    mkdir -p "$study/$dir"
    cp "$here/$dir"/*.blood "$study/$dir/"
done
mkdir -p "$study/cases" "$study/results/observations"
for file in cases/header cases/development cases/reserved cases/refinement cube/cases cube/header cube/blend-header cube/blend.diff cube/blend.sh \
            paths/cases paths/header paths/control paths/dye/header waves/cases waves/clock waves/header \
            steps/rotation steps/water steps/half.diff steps/run.sh steps/time.sh guide/index.html.in; do
    mkdir -p "$study/$(dirname "$file")"
    cp "$here/$file" "$study/$file"
done
for dir in cube paths paths/dye waves steps nonlinear; do
    cp "$here/$dir"/*.md "$here/$dir"/*.sha256 "$study/$dir/"
done
for dir in paths paths/dye waves; do cp "$here/$dir"/*.diff "$study/$dir/"; done
mkdir "$study/nonlinear/results"
cp "$here/nonlinear/report.sh" "$study/nonlinear/"
for file in resolution signals pairs summary harmonic; do
    cp "$here/nonlinear/results/$file.tsv" "$study/nonlinear/results/"
done
cp "$stage/report"/* "$study/results/"
cp "$here"/results/observations/*.tsv "$here"/results/observations/*.tsv.gz "$here/results/observations/SHA256SUMS" "$study/results/observations/"
cp "$here/PACKET.md.in" "$root/README.md"
sh "$study/guide.sh" "$stage/report" "$root/Accuracy.html"
(
    cd "$root"
    sh research/vortex/inputs.sh > /dev/null
    find . -type f -print | sed 's|^./||' | sort > "$stage/entries"
    hash_entries < "$stage/entries" > SHA256SUMS
    cd "$stage"
    find "$name" -type f -print | sort > ordered
    while IFS= read -r file; do touch -t 198001010000.00 "$file"; done < ordered
    zip -X -q -9 packet.zip -@ < ordered
    unzip -tq packet.zip
    mv packet.zip "$dst"
)
echo "$dst"
