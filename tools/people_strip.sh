#!/bin/bash
# tools/people_strip.sh <person> <glb> <out.jpg> <"cam|target|fov;..."> <size> <"anim t,t [attrs]"> ... : the person acting, one picture per time (rows = cameras)
set -e; M=$1 G=$2 O=$3 S=$4 Z=$5; shift 5; D=$(mktemp -d); i=0; W=
for a in "$@"; do set -f; set -- $a; X=${3:-'{"LookAt":[1.5,5,-8]}'}; [[ $X == *Held* ]] && W=--wand; ${LUNE:-/home/claude/bin/lune} run tools/pose $M $1 $2 "$X" | tail -1 > $D/f$(printf %02d $i).json; i=$((i+1)); done
python3 -c "import json,glob;json.dump(sum((json.load(open(f)) for f in sorted(glob.glob('$D/f*.json'))),[]),open('$D/all.json','w'))"
node tools/people_look.mjs $G $D/p.jpg --frames $D/all.json --size $Z --shots "$S" $W
python3 -c "import cv2,numpy as np,glob;q=[cv2.imread(f) for f in sorted(glob.glob('$D/p_*.png'))];k=len('$S'.split(';'));cv2.imwrite('$O',np.vstack([np.hstack(q[i::k]) for i in range(k)]),[1,90])"
