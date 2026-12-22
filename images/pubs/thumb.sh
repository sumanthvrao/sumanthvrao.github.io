#!/usr/bin/env bash
# Make the thumbnail shown next to a publication on index.html (macOS).
#
#   images/pubs/thumb.sh <image-or-video> <name> [start] [seconds]
#
#   image (png, jpg, heic, webp, ...) -> images/pubs/<name>.jpg, at most
#       480px wide, transparency flattened onto white
#   video (mp4, mov, ...) -> images/pubs/<name>.mp4, silent H.264, at most
#       480px wide, <seconds> long from <start> (default: the first 8 s),
#       plus images/pubs/<name>.jpg, its first frame, shown until it plays
#
# Re-running with the same name replaces that thumbnail in place. It then
# prints the line that goes in the paper's entry in index.html; swap that
# line in only when changing between an image and a video.
#
#   images/pubs/thumb.sh ~/Downloads/figure3.png spyware
#   images/pubs/thumb.sh ~/Downloads/car.mov ble-theft-auto 0:12 6
set -euo pipefail

if [ $# -lt 2 ]; then
    awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
    exit 1
fi
in=$1 name=$2 start=${3:-0} secs=${4:-8}
out=$(cd "$(dirname "$0")" && pwd)/$name
src=images/pubs/$name

case $(tr '[:upper:]' '[:lower:]' <<< "${in##*.}") in
mp4 | mov | m4v | webm | mkv | avi)
    ffmpeg -loglevel error -y -ss "$start" -t "$secs" -i "$in" -an \
        -vf "scale='min(480,iw)':-2,fps=30" -c:v libx264 -pix_fmt yuv420p \
        -crf 26 -preset slow -movflags +faststart "$out.mp4"
    ffmpeg -loglevel error -y -i "$out.mp4" -frames:v 1 -q:v 3 "$out.jpg"
    ls -lh "$out.mp4" "$out.jpg"
    line="<video src=\"$src.mp4\" poster=\"$src.jpg\" muted autoplay loop playsinline aria-hidden=\"true\"></video>"
    ;;
*)
    width=$(sips -g pixelWidth "$in" | awk '/pixelWidth/ { print int($2) }')
    resize=()
    [ "$width" -le 480 ] || resize=(--resampleWidth 480)
    sips -s format jpeg -s formatOptions 85 "${resize[@]}" "$in" \
        --out "$out.jpg" > /dev/null
    ls -lh "$out.jpg"
    line="<img src=\"$src.jpg\" alt=\"\" loading=\"lazy\">"
    ;;
esac

echo
echo "In index.html, the paper's thumbnail line is:"
echo "<div class=\"pub-thumb\">$line</div>"
