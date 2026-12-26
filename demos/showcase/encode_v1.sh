#!/bin/sh
# Encode and verify the four new v1.0.0 960x540 24fps showcase clips,
# assemble the polished 30.5-second Master Showreel (Deluge-v1.0-Showreel.mp4)
# with studio title/outro slates, lower-third technical callouts, and smooth
# crossfades, and generate labeled verification contact sheets.
set -eu
cd "$(dirname "$0")/../.."

ffmpeg=${FFMPEG:-.work/bin/ffmpeg}
if [ ! -x "$ffmpeg" ]; then
    ffmpeg=ffmpeg
fi

frames_root=${1:-.work/showcase_v1}
out_dir=${2:-output/showcase}
mkdir -p "$out_dir" "$frames_root/tmp"

font_sans=${FONT_SANS:-"/System/Library/Fonts/Avenir Next.ttc"}
font_mono=${FONT_MONO:-"/System/Library/Fonts/Menlo.ttc"}
if [ ! -f "$font_sans" ]; then font_sans="/System/Library/Fonts/HelveticaNeue.ttc"; fi
if [ ! -f "$font_sans" ]; then font_sans="$font_mono"; fi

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

# 1. Encode the 4 brand-new v1.0.0 clips.
encode_clip "$frames_root/05-caustics"   "$out_dir/05-caustics-glass.mp4"      96
encode_clip "$frames_root/06-whitewater" "$out_dir/06-whitewater-sdf.mp4"      96
encode_clip "$frames_root/07-multiphase" "$out_dir/07-multiphase-trimesh.mp4"  96
encode_clip "$frames_root/08-aov"        "$out_dir/08-aov-svgf-wipe.mp4"       96

# Ensure the 3 curated v0.3 clips exist in output/showcase.
for req in 01-rigid-buoy-splash.mp4 02-rheology-carreau-vs-bingham.mp4 03-surface-tension-crown.mp4; do
    [ -s "$out_dir/$req" ] || { echo "Missing $out_dir/$req" >&2; exit 1; }
done

# 2. Render studio opening and closing slates (960x540 @ 24fps).
intro_mp4="$frames_root/tmp/intro.mp4"
outro_mp4="$frames_root/tmp/outro.mp4"

"$ffmpeg" -y -nostdin -hide_banner -loglevel error \
    -f lavfi -i "color=c=0x0c0f15:s=960x540:r=24:d=2.5" \
    -vf "drawbox=x=120:y=252:w=720:h=2:color=0x38bdf8@0.55:t=fill,\
drawtext=fontfile='$font_sans':text='DELUGE + OPTICS':fontsize=56:fontcolor=0xf4f6fa:x=(w-text_w)/2:y=172,\
drawtext=fontfile='$font_mono':text='v1.0.0   SHOWREEL':fontsize=20:fontcolor=0x56c8f5:x=(w-text_w)/2:y=274,\
drawtext=fontfile='$font_sans':text='3D FLIP / APIC Fluid Simulation & Dielectric Raytracing in Blood':fontsize=19:fontcolor=0x9aa7ba:x=(w-text_w)/2:y=318,\
fade=t=in:st=0:d=0.45:color=0x0c0f15,format=yuv420p" \
    -c:v libx264 -crf 12 -preset medium -r 24 "$intro_mp4"

"$ffmpeg" -y -nostdin -hide_banner -loglevel error \
    -f lavfi -i "color=c=0x0c0f15:s=960x540:r=24:d=3.0" \
    -vf "drawbox=x=140:y=254:w=680:h=2:color=0x38bdf8@0.55:t=fill,\
drawtext=fontfile='$font_sans':text='DELUGE + OPTICS  v1.0.0':fontsize=44:fontcolor=0xf4f6fa:x=(w-text_w)/2:y=184,\
drawtext=fontfile='$font_mono':text='Zero Deps  |  Particle.SoA  |  Ray4 SIMD  |  C11 / Python / Wasm32 / WebGPU':fontsize=14:fontcolor=0x9cb3c9:x=(w-text_w)/2:y=278,\
drawtext=fontfile='$font_mono':text='github.com/orderandchaos-mkII/deluge-blood':fontsize=18:fontcolor=0x56c8f5:x=(w-text_w)/2:y=320,\
fade=t=out:st=2.25:d=0.75:color=0x0c0f15,format=yuv420p" \
    -c:v libx264 -crf 12 -preset medium -r 24 "$outro_mp4"

# 3. Burn clean, unobtrusive lower-third technical callouts onto temporary reel shots.
label_shot() {
    in_mp4=$1
    out_mp4=$2
    title=$3
    sub=$4
    "$ffmpeg" -y -nostdin -hide_banner -loglevel error -i "$in_mp4" \
        -vf "drawbox=x=0:y=ih-62:w=iw:h=62:color=0x0b0e14@0.62:t=fill,\
drawbox=x=20:y=ih-50:w=3:h=38:color=0x56c8f5@0.92:t=fill,\
drawtext=fontfile='$font_sans':text='$title':fontsize=18:fontcolor=0xf3f5f8:x=34:y=h-51,\
drawtext=fontfile='$font_mono':text='$sub':fontsize=12:fontcolor=0xb9c4d4:x=34:y=h-25,\
format=yuv420p" \
        -c:v libx264 -crf 12 -preset medium -r 24 "$out_mp4"
}

s1="$frames_root/tmp/s1.mp4"
s2="$frames_root/tmp/s2.mp4"
s3="$frames_root/tmp/s3.mp4"
s4="$frames_root/tmp/s4.mp4"
s5="$frames_root/tmp/s5.mp4"
s6="$frames_root/tmp/s6.mp4"
s7="$frames_root/tmp/s7.mp4"

label_shot "$out_dir/05-caustics-glass.mp4"            "$s1" "01 / REFRACTIVE CAUSTICS & DIELECTRIC GLASS"   "98k Photon CausticMap  |  Double-Sided Snell Glass  |  Adaptive APIC  |  SVGF AgX"
label_shot "$out_dir/06-whitewater-sdf.mp4"            "$s2" "02 / 6-DOF SDF SPHERE & UNIFIED WHITEWATER"    "Implicit ShapeSdf RigidBody  |  Spray / Foam / Bubbles  |  Beer-Lambert Volume"
label_shot "$out_dir/07-multiphase-trimesh.mp4"        "$s3" "03 / MULTI-PHASE BUOYANCY & TRIMESH MONOLITH"  "Two-Phase Density (1350 vs 680 kg/m3)  |  Adaptive Reseeding  |  BVH TriMesh"
label_shot "$out_dir/01-rigid-buoy-splash.mp4"         "$s4" "04 / TWO-WAY 6-DOF BUOYANCY & MULTIGRID"       "Geometric Multigrid PCG  |  RK2 Midpoint  |  HDR Sunset SkyMap  |  AgX Filmic"
label_shot "$out_dir/02-rheology-carreau-vs-bingham.mp4" "$s5" "05 / NON-NEWTONIAN RHEOLOGY"                  "Left - Carreau Shear-Thinning Ruby   |   Right - Bingham Yield-Stress Honey"
label_shot "$out_dir/03-surface-tension-crown.mp4"     "$s6" "06 / CAPILLARY SURFACE TENSION"                "Curvature CSF Force  |  Ghost Free-Surface Pressure  |  ACES Filmic"
label_shot "$out_dir/08-aov-svgf-wipe.mp4"             "$s7" "07 / OPEN-OUTFLOW WATERFALL & AOV / SVGF"      "Live Breakdown - World Normal -> Linear Depth -> Raw Beauty -> SVGF AgX"

# 4. Assemble Master Showreel with exact 9-frame (0.375s) xfade dissolves -> 30.500s (732 frames @ 24fps).
master="$out_dir/Deluge-v1.0-Showreel.mp4"
"$ffmpeg" -y -nostdin -hide_banner -loglevel error \
    -i "$intro_mp4" \
    -i "$s1" -i "$s2" -i "$s3" -i "$s4" -i "$s5" -i "$s6" -i "$s7" \
    -i "$outro_mp4" \
    -filter_complex "\
[0:v][1:v]xfade=transition=fade:duration=0.375:offset=2.125[v01];\
[v01][2:v]xfade=transition=fade:duration=0.375:offset=5.750[v02];\
[v02][3:v]xfade=transition=fade:duration=0.375:offset=9.375[v03];\
[v03][4:v]xfade=transition=fade:duration=0.375:offset=13.000[v04];\
[v04][5:v]xfade=transition=fade:duration=0.375:offset=16.625[v05];\
[v05][6:v]xfade=transition=fade:duration=0.375:offset=20.250[v06];\
[v06][7:v]xfade=transition=fade:duration=0.375:offset=23.875[v07];\
[v07][8:v]xfade=transition=fade:duration=0.375:offset=27.500,format=yuv420p[vout]" \
    -map "[vout]" -an -map_metadata -1 \
    -c:v libx264 -crf 14 -preset medium \
    -color_primaries bt709 -colorspace bt709 -color_trc iec61966_2_1 \
    -movflags +faststart "$master"

reel_count=$("$ffmpeg" -v error -xerror -i "$master" -map 0:v:0 -f framemd5 - | grep -vc '^#')
echo "Verified $master ($reel_count frames @ 24 fps)"

# 5. Build 3x3 Master Showreel Contact Sheet directly from the decoded master MP4
#    (Intro slate + 7 shots mid-action + Outro slate).
#    Frame indices (24 fps):
#      Intro: 30 (1.25s)
#      S1 (starts 2.125s = f51):  f95  (3.96s)
#      S2 (starts 5.750s = f138): f176 (7.33s)
#      S3 (starts 9.375s = f225): f268 (11.17s)
#      S4 (starts 13.00s = f312): f346 (14.42s)
#      S5 (starts 16.625s= f399): f445 (18.54s)
#      S6 (starts 20.250s= f486): f540 (22.50s)
#      S7 (starts 23.875s= f573): f585 (24.38s, 50/50 Normal/SVGF Beauty wipe)
#      Outro (starts 27.50s=f660): f690 (28.75s)
"$ffmpeg" -y -nostdin -hide_banner -loglevel error -i "$master" -an \
    -vf "select='eq(n,30)+eq(n,95)+eq(n,176)+eq(n,268)+eq(n,346)+eq(n,445)+eq(n,540)+eq(n,585)+eq(n,690)',\
scale=480:270:flags=lanczos,setsar=1,\
tile=3x3:padding=10:margin=14:color=0x0c0f15,format=yuvj444p" \
    -frames:v 1 -q:v 2 "$out_dir/v1-showreel-contact.jpg"
echo "Wrote $out_dir/v1-showreel-contact.jpg"

# 6. Build 3x4 detailed contact sheet for the 4 brand-new v1.0.0 clips (3 moments each).
concat_v1="$frames_root/tmp/concat_v1.txt"
printf "file '%s'\nfile '%s'\nfile '%s'\nfile '%s'\n" \
    "$PWD/$out_dir/05-caustics-glass.mp4" \
    "$PWD/$out_dir/06-whitewater-sdf.mp4" \
    "$PWD/$out_dir/07-multiphase-trimesh.mp4" \
    "$PWD/$out_dir/08-aov-svgf-wipe.mp4" > "$concat_v1"

v1_raw="$frames_root/tmp/v1_raw_concat.mp4"
"$ffmpeg" -y -nostdin -hide_banner -loglevel error \
    -f concat -safe 0 -i "$concat_v1" -c copy "$v1_raw"

selection="eq(n,16)+eq(n,40)+eq(n,78)+eq(n,112)+eq(n,132)+eq(n,168)+eq(n,214)+eq(n,236)+eq(n,268)+eq(n,302)+eq(n,326)+eq(n,374)"
labels=""
i=0
for lbl in \
    "05 Caustics & Glass 0.7s" "05 Caustics & Glass 1.7s" "05 Caustics & Glass 3.3s" \
    "06 SDF + Whitewater 0.7s" "06 SDF + Whitewater 1.5s" "06 SDF + Whitewater 3.0s" \
    "07 Multi-Phase Mesh 0.9s" "07 Multi-Phase Mesh 1.8s" "07 Multi-Phase Mesh 3.2s" \
    "08 Normal|SVGF Wipe"      "08 Depth|SVGF Wipe"       "08 Pure SVGF AgX"
do
    labels="$labels,drawtext=fontfile='$font_mono':enable='eq(n,$i)':fontsize=15:y=h-24:x=8:fontcolor=0xe6e1d8:text='$lbl'"
    i=$((i+1))
done

"$ffmpeg" -y -nostdin -hide_banner -loglevel error -i "$v1_raw" -an \
    -vf "select='$selection',scale=480:270:flags=lanczos,setsar=1,pad=480:304:0:0:0x0c0f15$labels,tile=3x4:padding=10:margin=14:color=0x0c0f15,format=yuvj444p" \
    -frames:v 1 -q:v 2 "$out_dir/v1-clips-contact.jpg"
echo "Wrote $out_dir/v1-clips-contact.jpg"
