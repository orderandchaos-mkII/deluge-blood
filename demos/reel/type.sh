#!/bin/sh
# Rasterise type using the installed fonts. Blood animates the resulting
# greyscale coverage masks and composites the camera and simulation passes.
set -eu
[ "$#" -ge 1 ] && [ "$#" -le 2 ] || { echo "Usage: type.sh MASK_DIRECTORY [elevator|studies]" >&2; exit 2; }
out=$1
edit=${2:-all}
case "$edit" in elevator|studies|all) ;; *) exit 2 ;; esac
mkdir -p "$out"
ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1 && [ -z "${FFMPEG:-}" ]; then ffmpeg=.work/bin/ffmpeg; fi
serif=${FONT_SERIF:-"/System/Library/Fonts/Supplemental/Bodoni 72.ttc"}
sans=${FONT_SANS:-"/System/Library/Fonts/Avenir Next.ttc"}
body=${FONT_BODY:-"/System/Library/Fonts/Avenir.ttc"}
label=${FONT_LABEL:-"/System/Library/Fonts/Supplemental/DIN Alternate Bold.ttf"}
if [ ! -f "$serif" ]; then serif=/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf; fi
if [ ! -f "$sans" ]; then sans=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf; fi
if [ ! -f "$label" ]; then label=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf; fi
if [ ! -f "$body" ]; then body=$sans; fi
for path in "$serif" "$sans" "$label"; do
    [ -s "$path" ] || { echo 'Set FONT_SERIF, FONT_SANS and FONT_LABEL to installed font files.' >&2; exit 1; }
done

mask() {
    "$ffmpeg" -v error -nostdin -y -f lavfi -i "color=c=black:s=$2:r=1:d=1" \
        -vf "format=rgb24,$3,format=gray" -frames:v 1 "$out/$1.png"
}

center() {
    printf "drawtext=fontfile='%s':text='%s':fontsize=%s:fontcolor=white:x=(w-text_w)/2:y=%s" "$1" "$2" "$3" "$4"
}

if [ "$edit" != studies ]; then
    mask elevator 1920x1080 "$(center "$serif" 'THE SHINNING ELEVATOR' 111 453),$(center "$label" 'D E L U G E    /    W R I T T E N   I N   B L O O D' 36 708)"
fi
if [ "$edit" = elevator ]; then exit 0; fi
mask intro 1920x1080 "$(center "$sans" 'DELUGE  +  OPTICS' 143 277),$(center "$label" 'F L U I D   S I M U L A T I O N   I N   B L O O D' 40 543)"
mask outro 1920x1080 "$(center "$sans" 'DELUGE  +  OPTICS' 106 295),$(center "$label" 'V E R S I O N    1 . 1 . 0' 36 521),$(center "$body" 'github.com/orderandchaos-mkII/deluge-blood' 42 600)"

note() {
    mask "$1" 1920x210 "drawtext=fontfile='$serif':text='$2':fontsize=86:fontcolor=white:x=90:y=61,drawtext=fontfile='$label':text='$3':fontsize=46:fontcolor=white:x=250:y=38,drawtext=fontfile='$body':text='$4':fontsize=53:fontcolor=white:x=250:y=98"
}

note tension 01 'SURFACE TENSION' 'Surface tension pulls the thin rim into beads.'
note rigid 02 'BUOYANCY' 'Uneven water pressure lifts and turns the crate.'
note rheology 03 'VISCOSITY' 'Red thins under shear. Amber mimics a yield stress.'
note multiphase 04 'TWO LIQUIDS' 'The blue liquid is nearly twice as dense as the gold.'
note whitewater 05 'WHITEWATER' 'Spray forms foam at the surface and bubbles below.'
note caustics 06 'CAUSTICS' 'Ripples bend light and focus it onto the tiles.'
note hdr 07 'DYNAMIC RANGE' 'Four tone curves map highlights to the screen.'
note aov 08 'DENOISING' 'Depth and normals help the filter preserve edges.'

for tag in 'Clamp' 'Reinhard' 'ACES fit' 'AgX' 'Normals' 'Depth' 'Raw' 'Filtered' 'Carreau' 'Bingham'; do
    mask "$tag" 300x78 "$(center "$label" "$tag" 43 '(h-text_h)/2')"
done
