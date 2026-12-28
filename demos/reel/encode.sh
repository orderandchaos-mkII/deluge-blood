#!/bin/sh
# Independent 1080p edits. The optional WAV begins after the silent title.
set -eu
usage() { echo 'Usage: demos/reel/encode.sh elevator|studies FRAMES [SCORE.wav]' >&2; exit 2; }
[ "$#" -ge 2 ] && [ "$#" -le 3 ] || usage
absolute() { case "$1" in /*) printf '%s\n' "$1" ;; *) printf '%s\n' "$PWD/$1" ;; esac; }
edit=$1
root=$(absolute "$2")
audio=
if [ "$#" -eq 3 ]; then audio=$(absolute "$3"); fi
cd "$(dirname "$0")/../.."
case "$edit" in
    elevator)
        name=Elevator; seconds=28
        chapters=demos/reel/elevator.ffmeta; description=demos/reel/elevator.vtt ;;
    studies)
        name=Showreel; seconds=40
        chapters=demos/reel/chapters.ffmeta; description=demos/reel/description.vtt ;;
    *) usage ;;
esac
frames=$((seconds*24))
samples=$((seconds*48000))
output=${OUTPUT:-output/showcase/Deluge-v1.1.1-$name.mp4}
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
if [ "$edit" = elevator ]; then
    check_sequence "$root" 576
else
    for scene in tension rigid rheology multiphase whitewater caustics hdr aov; do
        check_sequence "$root/$scene" 96
    done
fi

mkdir -p .work "$(dirname "$output")"
take=$(mktemp -d .work/reel.XXXXXXXX)
echo "Compositing in $take"
tools/blood build reel.main --opt 3 -o "$take/reel"
FFMPEG="$ffmpeg" demos/reel/type.sh "$take/masks" "$edit"
if [ "${KEEP_CACHE:-0}" = 1 ]; then
    "$take/reel" "$take/masks" "$edit" "$root" "$take/frames"
    set -- -framerate 24 -start_number 1 -start_number_range 1 -i "$take/frames/%04d.png"
else
    set -- -f image2pipe -framerate 24 -c:v png -i pipe:0
fi
set -- "$@" -f ffmetadata -i "$chapters" \
    -f webvtt -i "$description"
if [ -n "$audio" ]; then
    set -- "$@" -protocol_whitelist file -f wav -i "$audio" -map 0:v:0 -map 3:a:0 \
        -af "aresample=48000,adelay=192000S:all=1,apad=whole_len=$samples,atrim=end_sample=$samples" -c:a aac -b:a 256k
else
    set -- "$@" -map 0:v:0 -an
fi
# Descriptions are optional, so players can leave the image unobscured.
set -- "$@" -map 2:s:0 -c:s mov_text -disposition:s:0 0 \
    -metadata:s:s:0 language=eng -metadata:s:s:0 handler_name="Visual descriptions" \
    -map_metadata 1 -map_chapters 1 -t "$seconds" \
    -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,setsar=1,setparams=range=tv:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=bt709' \
    -c:v libx264 -profile:v high -level:v 4.1 -crf 15 -maxrate 36M -bufsize 44M -preset slow -g 96 -force_key_frames chapters \
    -color_primaries bt709 -colorspace bt709 -color_trc iec61966_2_1 \
    -movflags +faststart "$take/showreel.mp4"
if [ "${KEEP_CACHE:-0}" = 1 ]; then
    "$ffmpeg" -nostdin -v error -xerror "$@"
else
    # POSIX sh reports just the last exit code of a pipeline. FFmpeg can
    # accept a shortened input, so also require a successful Blood producer.
    { "$take/reel" "$take/masks" "$edit" "$root" - && touch "$take/stream.done"; } |
        "$ffmpeg" -nostdin -v error -xerror "$@"
    [ -f "$take/stream.done" ] || { echo 'The frame producer failed.' >&2; exit 1; }
fi
"$ffmpeg" -nostdin -v error -xerror -i "$take/showreel.mp4" -map 0:v:0 -f framemd5 "$take/video.md5"
grep -q '^#dimensions 0: 1920x1080' "$take/video.md5"
grep -q '^#tb 0: 1/24' "$take/video.md5"
awk -F, -v expected="$frames" '!/^#/ {if ($2 != n+0 || $3 != n+0 || $4 != 1) exit 1; n++} END {if (n!=expected) exit 1}' "$take/video.md5" || {
    echo "Expected $frames consecutive exposures at 24 fps." >&2; exit 1;
}
if [ -n "$audio" ]; then
    # The 28 s film ends halfway through a 1024-sample AAC block. Check
    # the exact presentation interval before discarding decoder padding.
    "$ffmpeg" -nostdin -v error -xerror -i "$take/showreel.mp4" \
        -map 0:a:0 -c:a copy -f framemd5 "$take/audio-packets.md5" \
        -map 0:a:0 -af "atrim=end_sample=$samples" -f framemd5 "$take/audio.md5"
    grep -q '^#tb 0: 1/48000' "$take/audio-packets.md5"
    awk -F, -v expected="$samples" '
        !/^#/ && $3 >= 0 {
            if ($3 != sample+0 || $4 < 1) exit 1
            sample += $4
        }
        END {if (sample!=expected) exit 1}
    ' "$take/audio-packets.md5" || { echo "Incorrect AAC timeline." >&2; exit 1; }
    awk -F, -v expected="$samples" '!/^#/ {samples+=$4} END {if (samples!=expected) exit 1}' "$take/audio.md5" || {
        echo "Expected $seconds seconds at 48 kHz." >&2; exit 1;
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
normalize_vtt "$description" > "$take/expected"
normalize_vtt "$take/description.vtt" > "$take/actual"
cmp "$take/expected" "$take/actual"
mv "$take/showreel.mp4" "$output"
echo "Verified $output. Decode reports in $take"
if [ "${KEEP_CACHE:-0}" != 1 ]; then
    rm -r "$take/masks"
fi
