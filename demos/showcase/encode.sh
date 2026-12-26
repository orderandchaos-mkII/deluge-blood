#!/bin/sh
# Encode and verify the four 960x540 24fps showcase clips, combined highlight reel,
# and 4x3 labeled contact sheet.
set -eu
cd "$(dirname "$0")/../.."

ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1 && [ -z "${FFMPEG:-}" ]; then
    ffmpeg=.work/bin/ffmpeg
fi
frames_root=${1:-.work/showcase_frames}
out_dir=${2:-output/showcase}
mkdir -p "$out_dir"

encode_clip() {
    src_dir=$1
    dst_mp4=$2
    expected=$3
    [ -s "$src_dir/0001.png" ] || { echo "Missing $src_dir/0001.png" >&2; exit 1; }
    "$ffmpeg" -y -nostdin -hide_banner -loglevel error \
        -framerate 24 -start_number 1 -i "$src_dir/%04d.png" \
        -map 0:v:0 -an -map_metadata -1 \
        -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p' \
        -c:v libx264 -crf 14 -preset medium \
        -color_primaries bt709 -colorspace bt709 -color_trc iec61966_2_1 \
        -movflags +faststart "$dst_mp4"
    count=$("$ffmpeg" -v error -xerror -i "$dst_mp4" -map 0:v:0 -f framemd5 - | grep -vc '^#')
    [ "$count" -eq "$expected" ] || { echo "Expected $expected frames in $dst_mp4, got $count" >&2; exit 1; }
    echo "Verified $dst_mp4 ($count frames @ 24 fps)"
}

encode_clip "$frames_root/01-rigid"    "$out_dir/01-rigid-buoy-splash.mp4"          96
encode_clip "$frames_root/02-rheology" "$out_dir/02-rheology-carreau-vs-bingham.mp4" 96
encode_clip "$frames_root/03-tension"  "$out_dir/03-surface-tension-crown.mp4"       96
encode_clip "$frames_root/04-hdr"      "$out_dir/04-hdr-skymap-tonemaps.mp4"         96

# Copy lossless HDR PFM and 16-bit PNG hero exports if generated.
if [ -s "$frames_root/04-hdr/hero-agx-16bit.png" ]; then
    cp "$frames_root/04-hdr/hero-agx-16bit.png" "$out_dir/hero-agx-16bit.png"
fi
if [ -s "$frames_root/04-hdr/hero-linear.pfm" ]; then
    cp "$frames_root/04-hdr/hero-linear.pfm" "$out_dir/hero-linear.pfm"
fi

# Assemble combined 16-second highlight reel (384 frames).
concat_list=$(mktemp "$frames_root/concat.XXXXXX")
trap 'rm -f "$concat_list"' EXIT
printf "file '%s'\nfile '%s'\nfile '%s'\nfile '%s'\n" \
    "$PWD/$out_dir/01-rigid-buoy-splash.mp4" \
    "$PWD/$out_dir/02-rheology-carreau-vs-bingham.mp4" \
    "$PWD/$out_dir/03-surface-tension-crown.mp4" \
    "$PWD/$out_dir/04-hdr-skymap-tonemaps.mp4" > "$concat_list"
"$ffmpeg" -y -nostdin -hide_banner -loglevel error \
    -f concat -safe 0 -i "$concat_list" -c copy -movflags +faststart \
    "$out_dir/Deluge-Showcase.mp4"
reel_count=$("$ffmpeg" -v error -xerror -i "$out_dir/Deluge-Showcase.mp4" -map 0:v:0 -f framemd5 - | grep -vc '^#')
[ "$reel_count" -eq 384 ] || { echo "Expected 384 frames in reel, got $reel_count" >&2; exit 1; }
echo "Verified $out_dir/Deluge-Showcase.mp4 ($reel_count frames @ 24 fps)"

# Build 3x4 labeled contact sheet from the decoded highlight reel (3 moments per clip).
font=${FONT:-/System/Library/Fonts/Menlo.ttc}
if [ ! -f "$font" ]; then font=/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf; fi
if [ -f "$font" ]; then
    selection="eq(n,14)+eq(n,30)+eq(n,64)+eq(n,116)+eq(n,142)+eq(n,182)+eq(n,216)+eq(n,248)+eq(n,278)+eq(n,306)+eq(n,332)+eq(n,374)"
    labels=""
    i=0
    for lbl in \
        "01 Rigid 6-DOF  0.6s" "01 Rigid 6-DOF  1.3s" "01 Rigid 6-DOF  2.7s" \
        "02 Carreau|Bingham 0.8s" "02 Carreau|Bingham 1.9s" "02 Carreau|Bingham 3.6s" \
        "03 Surface Tension 1.0s" "03 Surface Tension 2.3s" "03 Surface Tension 3.6s" \
        "04 Clamp|AgX Wipe" "04 Reinhard|AgX Wipe" "04 Pure AgX Sunset"
    do
        labels="$labels,drawtext=fontfile='$font':enable='eq(n,$i)':fontsize=16:y=h-25:x=6:fontcolor=0xe6e1d8:text='$lbl'"
        i=$((i+1))
    done
    filter="select='$selection',scale=480:270:flags=lanczos,setsar=1,pad=480:306:0:0:0x14161a$labels"
    "$ffmpeg" -y -nostdin -hide_banner -loglevel error -i "$out_dir/Deluge-Showcase.mp4" -an \
        -vf "$filter,tile=3x4:padding=10:margin=14:color=0x14161a,format=yuvj444p" \
        -frames:v 1 -q:v 2 "$out_dir/showcase-contact.jpg"
    echo "Wrote $out_dir/showcase-contact.jpg"
fi
