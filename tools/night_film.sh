#!/bin/bash
# tools/night_film.sh <script> <args>...   runs tools/<script>.luau and renders its stills into one picture, build/shots/ride.jpg
cd "$(dirname "$0")/.."; export PATH=$PATH:$PWD/../bin; S=$1; shift
rm -f build/shots/*_f.jpg
lune run tools/$S "$@" | tee build/film.txt
grep '|' build/film.txt | grep -v WARN | while IFS='|' read -r h eye to; do set -- $h; node tools/render.mjs map $1 --light game --fov $(python3 -c "print(min(75,$4*.78))") --size 1280x640 --shot "f|$eye|$to" 2>&1 | grep "ERR"; echo build/shots/$1_f.jpg >> build/film_order.txt; done
python3 - <<'P'
import os
from PIL import Image
f=[x.strip() for x in open('build/film_order.txt') if os.path.exists(x.strip())];os.remove('build/film_order.txt')
a=[Image.open(x) for x in f];n=len(a);c=2 if n>1 else 1;r=(n+c-1)//c;o=Image.new('RGB',(900*c,450*r))
for i,x in enumerate(a):o.paste(x.resize((900,450)),(900*(i%c),450*(i//c)))
o.save('build/shots/ride.jpg',quality=88)
P
