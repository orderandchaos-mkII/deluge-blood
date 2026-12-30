#!/bin/sh
# Small standalone packet with the tagged sources and the observations.
set -eu
export LC_ALL=C TZ=UTC COPYFILE_DISABLE=1
test "$#" -eq 1 && test -d "$1" || { echo 'Usage: sh research/water/package.sh OUTPUT_DIRECTORY' >&2; exit 2; }
name=Deluge-v1.2.3-Water-Response
out=$(CDPATH='' cd "$1" && pwd)/$name.zip
test ! -e "$out" || { echo "$out exists" >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
cd "$here/../.."
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
root=$stage/$name
study=$root/research/water
rev=a8f4591673dee9df46d514628acce81c1624a735
mkdir "$root"
sh "$here/source.sh" "$root"
if test -f "$root/in.tar"; then mv "$root/in.tar" "$stage/source.tar"; fi
# Source paths from the pinned revision are all plain ASCII without spaces.
git ls-tree -r --name-only "$rev" fluid demos/waves tools/blood tools/clang-darwin research/damping/package.lock research/balance/driver > "$stage/files"
hash_files() {
    if command -v sha256sum >/dev/null; then xargs sha256sum; else xargs shasum -a 256; fi
}
mkdir -p "$study/results/observations" "$study/driver" "$study/variants" "$study/analysis" "$study/impulse" "$study/public/results"
(cd "$root" && hash_files < "$stage/files" > "$study/ARCHIVE-SOURCE.sha256")
git archive "$rev" LICENSE research/balance/analysis/package.blood research/balance/analysis/stats.blood \
    research/balance/README.md 'docs/*.md' 'docs/*.svg' > "$stage/docs.tar"
tar -xf "$stage/docs.tar" -C "$root"
cp "$here/CHECKPOINTS.sha256" "$here"/*.md "$here"/*.blood "$here"/build.sh "$here"/source.sh "$here"/replay.sh "$here"/report.sh "$here"/measure.sh "$study/"
cp "$here"/driver/*.blood "$study/driver/"
cp "$here"/analysis/*.blood "$study/analysis/"
cp "$here"/impulse/*.md "$here"/impulse/*.blood "$here"/impulse/*.diff "$here"/impulse/run.sh "$study/impulse/"
cp "$here"/public/*.md "$here"/public/*.blood "$here"/public/run.sh "$study/public/"
cp "$here"/public/results/*.tsv "$here"/public/results/*.tsv.gz "$here"/public/results/*.svg "$here"/public/results/SHA256SUMS "$here"/public/results/MOTION.sha256 "$study/public/results/"
cp "$here"/variants/*.diff "$study/variants/"
cp "$here"/results/*.tsv "$here"/results/*.svg "$here"/results/SHA256SUMS "$study/results/"
cp "$here"/results/observations/*.tsv.gz "$study/results/observations/"
cat > "$root/README.md" <<'EOF'
# Deluge v1.2.3 · Still water and the first pressure jump

[Read the study](research/water/README.md) · [Check the prediction](research/water/impulse/README.md) · [Public water preset](research/water/public/README.md) · [Reproduce](research/water/REPRODUCE.md) · [Source revision](https://github.com/orderandchaos-mkII/deluge-blood/tree/a8f4591673dee9df46d514628acce81c1624a735)

This is a research supplement. The solver sources come from v1.2.3. The experimental sampler was rejected. The pressure calculation tests the first impulse of small capillary waves. The [trajectory comparison](research/water/public/CROSSING.md) shows when this response persisted.

From the top of this directory, verify the files with `shasum -a 256 -c SHA256SUMS` on macOS or `sha256sum -c SHA256SUMS` on Linux. You can read the results, figures and methods without a compiler.

With Blood 0.0.22 and its native tools installed, run the following commands in fresh directories.

```sh
sh research/water/report.sh predict prediction
sh research/water/report.sh tables report
```

The prediction uses no measurements. The second command checks the saved observations and regenerates the study. See the [instructions for a full replay](research/water/REPRODUCE.md#full-replay) for the separate simulations. The [public client](research/water/REPRODUCE.md#public-api-addendum) tests the first face velocity using the original fluid package. The [first crossing](research/water/public/CROSSING.md) follows selected trajectories for a quarter of the linear period. The packet includes the earlier documentation as background. Follow links outside this subset in the [source repository](https://github.com/orderandchaos-mkII/deluge-blood/tree/v1.2.3).

The [project licence](LICENSE) applies.
EOF
(
    cd "$root"
    find . -type f -print | sed 's|^./||' | sort > "$stage/entries"
    hash_files < "$stage/entries" > SHA256SUMS
    cd "$stage"
    find "$name" -type f -print | sort > ordered
    while IFS= read -r f; do touch -t 198001010000.00 "$f"; done < ordered
    zip -X -9 -q packet.zip -@ < ordered
    unzip -tq packet.zip
    mv packet.zip "$out"
)
echo "$out"
