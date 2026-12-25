#!/bin/sh
# Assemble Figure 1 from the decoded movie. Captions never enter the cut.
set -eu
cd "$(dirname "$0")/../.."
ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1 && [ -z "${FFMPEG:-}" ]; then
    ffmpeg=.work/bin/ffmpeg
fi
font=${FONT:-/System/Library/Fonts/Menlo.ttc}
if [ ! -f "$font" ]; then font=/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf; fi
[ -f "$font" ] || { echo 'Set FONT to a monospace font file.' >&2; exit 1; }
selection=
labels=
i=0
for frame in 126 192 252 312 372 426 492 511 551; do
    time=$(LC_ALL=C awk -v n="$frame" 'BEGIN {printf "%05.2f",n/24}')
    shot=$(printf '%02d' "$((i+1))")
    selection="${selection}${selection:++}eq(n,$frame)"
    a="drawtext=fontfile='$font':enable='eq(n,$i)':fontsize=17:y=h-26"
    labels="$labels,$a:fontcolor=0xd9d4ca:x=4:text='$shot  /  $time s',$a:fontcolor=0xb3ada2:x=w-tw-4:text='F$frame'"
    i=$((i+1))
done
filter="select='$selection',scale=544:306:flags=lanczos,setsar=1,pad=544:344:0:0:0x151414$labels"
"$ffmpeg" -nostdin -loglevel error -y -i output/Deluge.mp4 -an \
    -vf "$filter,tile=3x3:padding=10:margin=14:color=0x151414,format=yuvj444p" \
    -frames:v 1 -q:v 2 output/Deluge-contact.jpg
