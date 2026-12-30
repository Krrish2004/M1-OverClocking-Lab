#!/bin/bash
set -e
cd "$(dirname "$0")"
../.venv/bin/python dial.py
../.venv/bin/python render.py
for n in 320 64 32; do sips -Z "$n" Icon.png --out "$n.png" >/dev/null;done
mkdir -p Dial.iconset
for n in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [ "$scale" = 2 ]; then suffix="@2x";fi
    sips -z $((n*scale)) $((n*scale)) Icon.png --out "Dial.iconset/icon_${n}x${n}${suffix}.png" >/dev/null
  done
done
iconutil -c icns Dial.iconset -o Dial.icns
