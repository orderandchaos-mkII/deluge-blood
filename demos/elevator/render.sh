#!/bin/sh
# Build and time one complete take. Blood computes the motion and all images.
set -eu
cd "$(dirname "$0")/../.."
start=$(date +%s)
ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1; then
    if [ -z "${FFMPEG:-}" ] && [ -x .work/bin/ffmpeg ]; then
        ffmpeg=.work/bin/ffmpeg
    else
        echo 'Install FFmpeg with libx264, or set FFMPEG to its path.' >&2
        exit 1
    fi
fi
if ! "$ffmpeg" -hide_banner -encoders 2>/dev/null | grep -q ' libx264 '; then
    echo 'This FFmpeg build needs the libx264 video encoder.' >&2
    exit 1
fi
mkdir -p .work output
take=$(mktemp -d .work/elevator.XXXXXXXX)
bin=$take/elevator
frames=$take/frames
cache=$take/cache
mkdir "$frames"
echo "Take directory $take"
if [ ! -s reference/01.png ]; then
    echo 'Using the built-in geometric set. Place a clean lobby plate at reference/01.png for projection.'
fi
tools/blood build elevator.main --opt 3 -o "$bin"
built=$(date +%s)
echo 'Simulating 157 samples at 192 Hz'
"$bin" simulate "$cache" 33 157 > "$take/solve.log"
solved=$(date +%s)
echo "Solve finished in $((solved-built)) s. Computing wall deposits and spray."
"$bin" coat "$cache" 157 350 > "$take/coat.log"
coated=$(date +%s)
echo "Deposition finished in $((coated-solved)) s. Rendering 1024 x 576 at 24 fps."
# One dry exposure, 35 frames of lead-in, then every simulated instant.
i=1
while [ "$i" -le 157 ]; do
    frame=$(printf '%04d' "$((i+35))")
    "$bin" look "$cache" "$i" "$frames/$frame.png" 1024 7 2.22 >> "$take/render.log"
    if [ $((i%12)) -eq 0 ] || [ "$i" -eq 157 ]; then
        echo "Rendered $i/157 moving frames. $(($(date +%s)-start)) s elapsed."
    fi
    i=$((i+1))
done
i=1
while [ "$i" -le 35 ]; do
    ln "$frames/0036.png" "$frames/$(printf '%04d' "$i").png"
    i=$((i+1))
done
rendered=$(date +%s)
# Small optical low-pass before converting full-range sRGB to limited-range YUV.
"$ffmpeg" -hide_banner -loglevel error -framerate 24 -start_number 1 -i "$frames/%04d.png" \
    -frames:v 192 -vf 'gblur=sigma=0.94:steps=3,scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p' \
    -an -c:v libx264 -crf 14 -preset medium -color_primaries bt709 -colorspace bt709 \
    -color_trc iec61966_2_1 -movflags +faststart "$take/Deluge.mp4"
"$ffmpeg" -v error -xerror -i "$take/Deluge.mp4" -map 0:v -f framemd5 "$take/decoded.md5"
[ "$(grep -vc '^#' "$take/decoded.md5")" -eq 192 ] || { echo 'Incomplete video' >&2; exit 1; }
mv "$take/Deluge.mp4" output/Deluge.mp4
cp "$cache/measurements.csv" "$cache/deposition.csv" "$take/"
end=$(date +%s)
printf 'build_s,solve_s,coat_s,render_s,encode_check_s,total_s\n%d,%d,%d,%d,%d,%d\n' \
    "$((built-start))" "$((solved-built))" "$((coated-solved))" "$((rendered-coated))" \
    "$((end-rendered))" "$((end-start))" > "$take/timing.csv"
echo "Verified output/Deluge.mp4 in $((end-start)) s. Measurements in $take"
if [ "${KEEP_CACHE:-0}" != 1 ]; then
    # Remove only scratch data created by this invocation after a successful decode.
    rm -r "$cache" "$frames"
fi
