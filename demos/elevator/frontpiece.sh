#!/bin/sh
# Compose the README sequence from the selected original PNGs or a
# 576-frame take or the separately titled release film.
set -eu
[ "$#" -le 2 ] || { echo 'Usage: frontpiece.sh [FRAMES|MOVIE [STILLS.zip]]' >&2; exit 2; }
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd)
default="$root/output/showcase/Deluge-v1.1.1-Elevator.mp4"
if [ ! -f "$default" ]; then default="$root/output/showcase/Deluge-v1.1.0-Elevator.mp4"; fi
if [ ! -f "$default" ]; then default="$root/output/Deluge.mp4"; fi
src=${1:-"$default"}
archive=${2:-}
if [ -n "$archive" ]; then
    [ -d "$src" ] || { echo 'The stills ZIP needs an original PNG sequence.' >&2; exit 2; }
    case "$archive" in *.zip) ;; *) echo 'Use a .zip extension for the stills.' >&2; exit 2 ;; esac
    mkdir -p "$(dirname "$archive")" "$root/.work"
fi
mkdir -p "$root/.work" "$root/docs"
stage=$(mktemp -d "$root/.work/frontpiece.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1 && [ -z "${FFMPEG:-}" ] && [ -x "$root/.work/bin/ffmpeg" ]; then
    ffmpeg=$root/.work/bin/ffmpeg
fi
# The selection is zero-based in the decoded stream. Filenames are
# one-based, so exposure 36 is 0037.png in the take.
selection=
set --
if [ -d "$src" ]; then
    src=$(CDPATH='' cd "$src" && pwd)
else
    # Count the decoded exposures, including the tail after the last still.
    # A title changes the offsets even if the file has been renamed.
    "$ffmpeg" -nostdin -loglevel error -xerror -i "$src" -map 0:v:0 \
        -vf scale=16:9 -fps_mode passthrough -f framemd5 "$stage/movie.md5"
    grep -q '^#tb 0: 1/24' "$stage/movie.md5" || { echo 'Expected 24 fps.' >&2; exit 1; }
    case "$(awk '!/^#/ {n++} END {print n+0}' "$stage/movie.md5")" in
        576) offset=0 ;;
        672) offset=96 ;;
        *) echo 'Expected a 24-second take or 28-second elevator film.' >&2; exit 1 ;;
    esac
fi
if [ -n "$archive" ]; then mkdir -p "$stage/elevator"; fi
for frame in 36 137 191 230 266 305 341 375 410 450 490 511; do
    if [ -d "$src" ]; then
        name=$(printf '%04d.png' "$((frame+1))")
        [ -s "$src/$name" ] || { echo "Missing $src/$name" >&2; exit 1; }
        set -- "$@" "$src/$name"
        if [ -n "$archive" ]; then cp "$src/$name" "$stage/elevator/$name"; fi
    else
        selection="${selection}${selection:++}eq(n,$((frame+offset)))"
    fi
done
# Preserve the full frame and let each exposure fill a tile without type.
render_frontpiece() {
    "$ffmpeg" -nostdin -loglevel error -xerror "$@" -filter_complex \
        "[0:v]select='$selection',setsar=1,split=3[d][m][check];[d]scale=960:540:flags=lanczos,tile=3x4:padding=12:color=0x151414,format=yuvj444p[desktop];[m]scale=480:270:flags=lanczos,tile=2x6:padding=6:color=0x151414,format=yuvj444p[mobile]" \
        -map '[desktop]' -frames:v 1 -q:v 2 "$stage/elevator.jpg" \
        -map '[mobile]' -frames:v 1 -q:v 2 "$stage/elevator-mobile.jpg" \
        -map '[check]' -fps_mode passthrough -f framemd5 "$stage/frames.md5"
}
if [ "$#" -gt 0 ]; then
    # Only read the chosen originals. The rest of the cache can be offline.
    selection=1
    cat "$@" | render_frontpiece -f image2pipe -framerate 24 -c:v png -i pipe:0
else
    render_frontpiece -i "$src"
fi
count=$(awk -F, '!/^#/ {seen[$NF]=1; frames++} END {for (f in seen) n++; if (frames != 12) exit 1; print n+0}' "$stage/frames.md5") || {
    echo 'The input did not contain all 12 selected exposures.' >&2
    exit 1
}
[ "$count" = 12 ] || { echo "Expected twelve distinct stills, found $count." >&2; exit 1; }
if [ -n "$archive" ]; then
    (
        cd "$stage"
        export LC_ALL=C TZ=UTC
        touch -t 198001010000.00 elevator/*.png
        zip -X -q -0 stills.zip elevator/*.png
        unzip -tq stills.zip
    )
    mv "$stage/stills.zip" "$archive"
fi
mv "$stage/elevator.jpg" "$stage/elevator-mobile.jpg" "$root/docs/"
