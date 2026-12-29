#!/bin/bash
# tools/beast_film.sh <name> <anim> <t0,t1,..> <out.jpg> "<camera|target|fov>" [attrs json] [size] [light]  : an animal in the poses its real Anim module gives it, one picture a moment. Owner: creatures chat
cd "$(dirname "$0")/.."; BEAST=1 SKEL=build/$1_skel.json ../bin/lune run tools/pose $1 $2 $3 "${6:-{\}}" > /tmp/pose__$$$1.json 2>/tmp/pose__$$err.txt || { cat /tmp/pose__$$err.txt | head -5; exit 1; }
n=$(echo $3 | tr ',' '\n' | wc -l); node tools/beast_look.mjs assets/people/$1.glb $4 --poses /tmp/pose__$$$1.json --frames $(seq -s, 0 $((n-1))) --shots "$5" --size ${7:-480x400} --cols 4 --light ${8:-day} --big ${BIG:-1} --hide "${HIDE:-}"
