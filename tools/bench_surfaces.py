#!/usr/bin/env python3
# second half of tools/bench_surfaces.luau: raw maps -> assets/surfaces/surf_*.png. Owner: bench.
import numpy as np,cv2
L=open('build/surf/meta.txt').read().split('\n');n=int(L[0])
for l in L[1:]:
    k,m=l.split()
    for f in 'cnr':
        a=np.frombuffer(open(f'build/surf/{k}_{f}.rgba','rb').read(),np.uint8).reshape(n,n,4)[...,:3]
        a=a[...,0] if f=='r' else a[...,::-1]
        cv2.imwrite(f'assets/surfaces/surf_{k}_{f}.png',a)
    if float(m)>0: cv2.imwrite(f'assets/surfaces/surf_{k}_m.png',np.full((16,16),round(float(m)*255),np.uint8))
    print(k,m)
