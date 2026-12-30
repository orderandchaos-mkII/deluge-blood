#!/bin/sh
# Copy only the tagged inputs. The portable archive lists these same files
# explicitly so an unpacked copy can run without Git metadata.
set -eu
export LC_ALL=C
test "$#" -eq 1 && test -d "$1" || exit 2
stage=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
cd "$here/../.."
test ! -e "$stage/fluid" && test ! -e "$stage/in.tar" || exit 2
rev=a8f4591673dee9df46d514628acce81c1624a735
manifest=$here/ARCHIVE-SOURCE.sha256
if test -s "$manifest"; then
    if command -v sha256sum >/dev/null; then
        sha256sum -c "$manifest" > /dev/null
    else
        shasum -a 256 -c "$manifest" > /dev/null
    fi
    while read -r digest path; do
        case "$path" in
            *..*|/*) exit 1 ;;
            fluid/*.blood|demos/waves/*.blood|tools/blood|tools/clang-darwin|research/damping/package.lock|research/balance/driver/*.blood) ;;
            *) exit 1 ;;
        esac
        test -n "$digest"
        mkdir -p "$stage/$(dirname "$path")"
        cp "$path" "$stage/$path"
    done < "$manifest"
else
    git archive "$rev" fluid demos/waves tools/blood tools/clang-darwin research/damping/package.lock research/balance/driver > "$stage/in.tar"
    tar -xf "$stage/in.tar" -C "$stage"
fi
