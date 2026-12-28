#!/bin/sh
# tools/bench_pose.sh out.jpg wood,progress[,mode] [WxH]   one picture of the live carving bench (needs node art/build.mjs once before). See tools/bench_pose.luau
cd "$(dirname "$0")/.." || exit 1
cp tools/bench_pose.luau world/BenchPose.luau
POSE="$2" ../bin/lune run world/build BenchPose | grep -E "FAILED|error"
unlink world/BenchPose.luau
read -r fov from to < build/bench_pose.txt
node tools/render.mjs map BenchPose --light "${LIGHT:-night}" --fov "$fov" --size "${3:-1280x720}" --shot "p|$from|$to" 2>&1 | grep -E "missing|ERR"
cp build/shots/BenchPose_p.jpg "$1"
