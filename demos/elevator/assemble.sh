#!/bin/sh
# Finish a single locally rendered take. An optional local WAV stays private.
set -eu
[ "$#" -ge 1 ] && [ "$#" -le 2 ] || { echo 'Usage: assemble.sh TAKE [LOCAL.wav]' >&2; exit 2; }
take=$1
audio=${2:-}
frames=$take/frames
ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1 && [ -z "${FFMPEG:-}" ]; then
    ffmpeg=.work/bin/ffmpeg
fi
[ -s "$frames/0037.png" ] && [ -s "$frames/0576.png" ] || { echo 'Missing rendered exposures' >&2; exit 1; }
# Hold the first dry exposure for 1.5 seconds. Subsequent exposures each
# have a new reconstructed field, and are numbered from one on disk.
i=1
while [ "$i" -le 36 ]; do
    file=$frames/$(printf '%04d' "$i").png
    if [ ! -e "$file" ]; then
        ln "$frames/0037.png" "$file"
    elif ! cmp -s "$frames/0037.png" "$file"; then
        echo "Unexpected exposure in the opening hold at $file" >&2
        exit 1
    fi
    i=$((i+1))
done
out=${OUTPUT:-output/Deluge.mp4}
mkdir -p "$(dirname "$out")"
cut=$(mktemp -d "$take/encode.XXXXXXXX")
set -- -y -nostdin -hide_banner -xerror -loglevel error -framerate 24 -start_number 1 -start_number_range 1 -i "$frames/%04d.png"
if [ -n "$audio" ]; then
    [ -f "$audio" ] || { echo 'A local WAV file is required.' >&2; exit 1; }
    set -- "$@" -protocol_whitelist file -f wav -i "$audio" -map 0:v:0 -map 1:a:0 -c:a aac -b:a 256k
else
    set -- "$@" -map 0:v:0 -an
fi
"$ffmpeg" "$@" -t 24 -map_metadata -1 \
    -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,setsar=1,setparams=range=tv:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=bt709' \
    -c:v libx264 -crf 14 -preset medium -color_primaries bt709 -colorspace bt709 \
    -color_trc iec61966_2_1 -movflags +faststart "$cut/Deluge.mp4"
"$ffmpeg" -v error -xerror -i "$cut/Deluge.mp4" -map 0:v:0 -f framemd5 "$cut/decoded.md5"
[ "$(grep -vc '^#' "$cut/decoded.md5")" -eq 576 ] || { echo 'Incomplete video' >&2; exit 1; }
if [ -n "$audio" ]; then
    "$ffmpeg" -v error -xerror -i "$cut/Deluge.mp4" -map 0:a:0 -f null -
fi
mv "$cut/Deluge.mp4" "$out"
echo "Verified 576 frames at 24 fps. Decode log in $cut"
