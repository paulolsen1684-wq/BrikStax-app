#!/bin/sh
# Renders den_mockups.html: the board, and each layout on its own into $1.
P="C:/Users/Word Desktop/Downloads/brikstax_fresh/docs/redesign"
r(){ timeout 60 "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --allow-file-access-from-files --user-data-dir="${TEMP:-/tmp}/brand_edge" --hide-scrollbars --virtual-time-budget=9000 --force-device-scale-factor=$5 --window-size=$3,$4 --screenshot="$2" "file:///$(echo $P | sed 's/ /%20/g')/den_mockups.html$1" 2>&1 | tail -1; }
r "" "$P/den_mockups.png" 1312 2004 1.5
[ -n "$1" ] && for i in 1 2 3 4 5 6; do r "?n=$i" "$1/den_$i.png" 460 1014 2; done
r "?n=combo" "$P/den_combined.png" 1312 996 1.5
