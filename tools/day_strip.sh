#!/bin/bash
# tools/day_strip.sh <out.jpg> <who> <kind> <r> "<secs from the snap, comma>" ["camx,y,z|tx,ty,tz|fov"]: one move as a strip of small frames from a camera that stands still (default: from his wand side, whole body). Owner: day. Not Roblox.
cd "$(dirname "$0")/.."; D=/tmp/strip_$$; mkdir -p $D; N=$(echo $5|tr ',' '\n'|wc -l)
echo "{\"who\":\"$2\",\"kind\":\"$3\",\"r\":$4,\"times\":[$5],\"still\":\"${6:-5.6,3.6,-5.2|0,3.1,-0.5|42}\"}" > $D.spec
../bin/lune run tools/day_film $D.spec $D && SLOT=${SLOT:-5} python3 tools/day_film.py $D Area_road2 $N 360x400 $1 ${COLS:-6} 2>&1 | grep Error; rm -rf $D $D.spec
