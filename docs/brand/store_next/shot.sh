#!/bin/sh
# shot.sh page.html view out.png width height   (out is inside store_next)
D="C:/Users/Word Desktop/Downloads/brikstax_fresh/docs/brand/store_next"
timeout 50 "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --allow-file-access-from-files --user-data-dir="$TEMP/brand_edge_$(echo $2 | tr = _)" --hide-scrollbars --virtual-time-budget=9000 --window-size=$4,$5 --screenshot="$D/$3" "file:///$(echo $D | sed 's/ /%20/g')/$1#$2" 2>&1 | tail -1
