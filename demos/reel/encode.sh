#!/bin/sh
# Render a 64-second film from full-resolution source frames. Optional
# soundtrack input must be a local mix. The silent path uses no audio files.
set -eu
[ "$#" -ge 2 ] && [ "$#" -le 3 ] || { echo 'Usage: demos/reel/encode.sh ELEVATOR_FRAMES STUDIES_ROOT [MIX.wav]' >&2; exit 2; }
absolute() { case "$1" in /*) printf '%s\n' "$1" ;; *) printf '%s\n' "$PWD/$1" ;; esac; }
lobby=$(absolute "$1")
studies=$(absolute "$2")
audio=
if [ "$#" -eq 3 ]; then audio=$(absolute "$3"); fi
cd "$(dirname "$0")/../.."
output=${OUTPUT:-output/showcase/Deluge-v1.1.0-Showreel.mp4}
ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1 && [ -z "${FFMPEG:-}" ]; then ffmpeg=.work/bin/ffmpeg; fi
"$ffmpeg" -hide_banner -filters 2>/dev/null | grep -q ' drawtext ' || { echo 'FFmpeg with drawtext is required.' >&2; exit 1; }
"$ffmpeg" -hide_banner -encoders 2>/dev/null | grep -q ' libx264 ' || { echo 'FFmpeg with libx264 is required.' >&2; exit 1; }
if [ -n "$audio" ]; then
    "$ffmpeg" -nostdin -v error -xerror -protocol_whitelist file -f wav -i "$audio" -map 0:a:0 -f null -
fi
check_sequence() {
    i=1
    while [ "$i" -le "$2" ]; do
        frame=$1/$(printf '%04d' "$i").png
        [ -s "$frame" ] || { echo "Missing $frame" >&2; exit 1; }
        i=$((i+1))
    done
}
check_sequence "$lobby" 576
for scene in tension rigid rheology multiphase whitewater caustics hdr aov; do
    check_sequence "$studies/$scene" 96
done

mkdir -p .work "$(dirname "$output")"
take=$(mktemp -d .work/reel.XXXXXXXX)
echo "Compositing in $take"
tools/blood build reel.main --opt 3 -o "$take/reel"
FFMPEG="$ffmpeg" demos/reel/type.sh "$take/masks"
if [ "${KEEP_CACHE:-0}" = 1 ]; then
    "$take/reel" "$take/masks" "$lobby" "$studies" "$take/frames"
    set -- -framerate 24 -start_number 1 -start_number_range 1 -i "$take/frames/%04d.png"
else
    set -- -f image2pipe -framerate 24 -c:v png -i pipe:0
fi
set -- "$@" -f ffmetadata -i demos/reel/chapters.ffmeta \
    -f webvtt -i demos/reel/description.vtt
if [ -n "$audio" ]; then
    set -- "$@" -protocol_whitelist file -f wav -i "$audio" -map 0:v:0 -map 3:a:0 \
        -af 'aresample=48000,apad=whole_len=3072000,atrim=end_sample=3072000' -c:a aac -b:a 256k
else
    set -- "$@" -map 0:v:0 -an
fi
# Descriptions are optional, so players can leave the image unobscured.
set -- "$@" -map 2:s:0 -c:s mov_text -disposition:s:0 0 \
    -metadata:s:s:0 language=eng -metadata:s:s:0 handler_name="Visual descriptions" \
    -map_metadata 1 -map_chapters 1 -t 64 \
    -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,setsar=1,setparams=range=tv:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=bt709' \
    -c:v libx264 -crf 15 -preset slow -g 96 -force_key_frames chapters \
    -color_primaries bt709 -colorspace bt709 -color_trc iec61966_2_1 \
    -movflags +faststart "$take/showreel.mp4"
if [ "${KEEP_CACHE:-0}" = 1 ]; then
    "$ffmpeg" -nostdin -v error -xerror "$@"
else
    # POSIX sh reports just the last exit code of a pipeline. FFmpeg can
    # accept a shortened input, so also require a successful Blood producer.
    { "$take/reel" "$take/masks" "$lobby" "$studies" - && touch "$take/stream.done"; } |
        "$ffmpeg" -nostdin -v error -xerror "$@"
    [ -f "$take/stream.done" ] || { echo 'The frame producer failed.' >&2; exit 1; }
fi
"$ffmpeg" -nostdin -v error -xerror -i "$take/showreel.mp4" -map 0:v:0 -f framemd5 "$take/video.md5"
grep -q '^#dimensions 0: 1920x1080' "$take/video.md5"
grep -q '^#tb 0: 1/24' "$take/video.md5"
awk -F, '!/^#/ {if ($2 != n+0 || $3 != n+0 || $4 != 1) exit 1; n++} END {if (n!=1536) exit 1}' "$take/video.md5" || {
    echo 'Expected 1,536 consecutive exposures at 24 fps.' >&2; exit 1;
}
if [ -n "$audio" ]; then
    "$ffmpeg" -nostdin -v error -xerror -i "$take/showreel.mp4" -map 0:a:0 -f framemd5 "$take/audio.md5"
    awk -F, '!/^#/ {samples+=$4} END {if (samples!=3072000) exit 1}' "$take/audio.md5" || {
        echo 'Expected 64 seconds at 48 kHz.' >&2; exit 1;
    }
fi
"$ffmpeg" -nostdin -v error -xerror -i "$take/showreel.mp4" -map 0:s:0 -f webvtt "$take/description.vtt"
# WebVTT output may omit the optional zero hour. Compare normalized cues.
normalize_vtt() {
    awk '
        / --> / {
            if (length($1)==12) sub(/^00:/,"",$1)
            if (length($3)==12) sub(/^00:/,"",$3)
        }
        NF { print }
    ' "$1"
}
normalize_vtt demos/reel/description.vtt > "$take/expected"
normalize_vtt "$take/description.vtt" > "$take/actual"
cmp "$take/expected" "$take/actual"
mv "$take/showreel.mp4" "$output"
echo "Verified $output. Decode reports in $take"
if [ "${KEEP_CACHE:-0}" != 1 ]; then
    rm -r "$take/masks"
fi
