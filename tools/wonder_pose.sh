#!/bin/sh
# tools/wonder_pose.sh out.jpg kind:r:t[:wrong] ...   (owner: day) the wonders over the forest road, seen by whoever sells: our preview, not Roblox
O=$1; shift; M=build/maps/Area_road2.json; cp $M /tmp/wp_map.json; ../bin/lune run tools/wonder_pose /tmp/wp_map.json /tmp/wp "$@" || exit 1; i=0; L=""
for p in "$@"; do i=$((i+1)); cp /tmp/wp_$i.json $M; node tools/render.mjs map Area_road2 --light game --fov ${FOV:-72} --size 960x540 --shot "w|${CAM:-22500.6,5.9,4018.2}|${AIM:-22502,4.6,4006}" 2>&1 | grep -iE "^.*error" | grep -v proxy; cp build/shots/Area_road2_w.jpg /tmp/wp_$i.jpg; L="$L /tmp/wp_$i.jpg"; done
cp /tmp/wp_map.json $M
python3 - $O $L <<'P'
import cv2,numpy as np,sys
a=[cv2.imread(f) for f in sys.argv[2:]]
if len(a)%2:a.append(a[-1]*0)
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(a[i:i+2]) for i in range(0,len(a),2)]),[1,86])
P
