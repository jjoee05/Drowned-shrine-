#!/usr/bin/env python3
"""python3 tools/hall_cost.py <build log of art/build.mjs> <map> : triangles of a built map, dearest models first (day)"""
import re,json,sys,collections
T={}
for l in open(sys.argv[1]):
    m=re.match(r'(\S+)\s+pieces (\d+) max tris on screen\s+(\d+)',l)
    if m:T[m[1]]=(int(m[3]),int(m[2]))
d=json.load(open(f'build/maps/{sys.argv[2]}.json'));c=collections.Counter();n=collections.Counter()
for p in d['parts']:
    k=(p.get('e') or 'plain').split('__')[0];t=T.get(k,(12,1));c[k]+=t[0]/t[1];n[k]+=1/t[1]
print('all',int(sum(c.values())),'parts',len(d['parts']))
for k,v in c.most_common(14):print(int(v),round(n[k]),k)
