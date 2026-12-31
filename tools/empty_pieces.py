#!/usr/bin/env python3
"""After `node art/build.mjs`: a piece with no corners, with broken numbers or with too many triangles makes Roblox refuse the whole pack it is in (60 pieces at a time).
python3 tools/empty_pieces.py   prints them and ends with an error if there are any."""
import json, glob, math, sys
bad = n = 0
for f in sorted(glob.glob('build/geo/*.json')):
    d = json.load(open(f))
    for p in d.get('pieces', []):
        n += 1
        v, ix = p.get('p') or [], p.get('i') or p.get('ix') or []
        tris = (len(ix) or len(v) // 3) // 3
        why = None
        if len(v) < 9: why = 'empty'
        elif any(x is None or not math.isfinite(x) for x in v): why = 'broken numbers'
        elif tris > 20000: why = f'{tris} triangles'
        else:
            s = [max(v[k::3]) - min(v[k::3]) for k in range(3)]
            if max(s) < 1e-4: why = 'no size'
        if why: bad += 1; print(f"{d['name']} / {p.get('id')}: {why}")
print(f'{n} pieces, {bad} bad'); sys.exit(1 if bad else 0)
