#!/bin/bash
# tools/night_ride_film.sh <seed> <spec>...   stills of the first night from the player's eye → build/shots/ride.jpg (specs: tools/night_ride_film.luau)
cd "$(dirname "$0")/.."
export PATH=$PATH:$PWD/../bin
rm -f build/shots/Area_ride*_f.jpg
lune run tools/night_ride_film "$@" | tee build/film.txt
grep -v WARN build/film.txt | while IFS='|' read -r h eye to; do set -- $h; node tools/render.mjs map Area_ride$1 --light game --fov $(python3 -c "print(min(75,$4*.78))") --size 1280x640 --shot "f|$eye|$to" 2>&1 | grep -v agent | tail -1; done
python3 - <<'P'
import glob
from PIL import Image
f=sorted(glob.glob('build/shots/Area_ride*_f.jpg'),key=lambda x:int(''.join(c for c in x.split('ride')[-1] if c.isdigit())))
a=[Image.open(x) for x in f];n=len(a);c=2 if n>1 else 1;r=(n+c-1)//c
o=Image.new('RGB',(1000*c,500*r))
for i,x in enumerate(a):o.paste(x.resize((1000,500)),(1000*(i%c),500*(i//c)))
o.save('build/shots/ride.jpg',quality=88)
P
