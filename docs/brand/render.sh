#!/bin/sh
# render.sh page.html[#view] out.png width height   (out: absolute, or inside docs/brand)
P="C:/Users/Word Desktop/Downloads/brikstax_fresh/docs/brand"
case "$2" in [A-Z]:*) O="$2";; *) O="$P/$2";; esac
timeout 60 "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --allow-file-access-from-files --default-background-color=00000000 --user-data-dir="${TEMP:-/tmp}/brand_edge" --hide-scrollbars --virtual-time-budget=8000 --window-size=$3,$4 --screenshot="$O" "file:///$(echo $P | sed 's/ /%20/g')/$1" 2>&1 | tail -1
