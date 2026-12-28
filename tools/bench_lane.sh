#!/bin/sh
# tools/bench_lane.sh out.jpg [WxH] "name|from|to" ...   the lane at dusk with its reflections (needs node art/build.mjs once before). Owner: bench
cd "$(dirname "$0")/.." || exit 1
out="$1"; size="$2"; shift 2
cp tools/bench_lane.luau world/BenchLane.luau
../bin/lune run world/build BenchLane | grep -E "FAILED|rror|mirrored"
unlink world/BenchLane.luau
sed "s/dusk:\[[^]]*\[[^]]*\]\]/dusk:['#7684ad','#b9c6ee',1.1,1.0,[-60,90,-60]]/" tools/render.mjs > tools/_lane.mjs
A=""; for s in "$@"; do A="$A --shot $s"; done
node tools/_lane.mjs map BenchLane --light dusk --fov 70 --size "$size" $A 2>&1 | grep -E "missing|ERR"
unlink tools/_lane.mjs
python3 - "$out" "$@" <<'P'
import sys,cv2,numpy as np
a=[cv2.imread(f'build/shots/BenchLane_{s.split("|")[0]}.jpg') for s in sys.argv[2:]]
if len(a)%2 and len(a)>1:a.append(a[0]*0)
cv2.imwrite(sys.argv[1],a[0] if len(a)==1 else np.vstack([np.hstack(a[i:i+2]) for i in range(0,len(a),2)]))
P
