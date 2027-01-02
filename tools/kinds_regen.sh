#!/bin/bash
# tools/kinds_regen.sh wandfine_kinds1 s,t,u,v,w : after a change to these models: build them, measure them for the hand, the bench and the book, and put only them into src/shared/gen/Models.luau. Owner: wands.
cd "$(dirname "$0")/.."; set -e
node art/build.mjs $1 | grep -E 'BROKEN|fine ' || true
node tools/hands_grip.mjs > /dev/null; node tools/bench_outline.mjs > /dev/null; python3 tools/forge_wandshape.py > /dev/null
git checkout -q -- $(git ls-files assets/images | grep ui_wand_ | grep -vE "ui_wand_($(echo $2 | tr , "|"))_") 2>/dev/null || true # the others are not touched
python3 - $2 <<'P'
import json,re,sys
q=lambda s:json.dumps(s,ensure_ascii=False)
def num(v):
    v=round(v,4);return str(int(v)) if v==int(v) else repr(v)
import subprocess
w='src/client/UI/WandShapes.luau';key=lambda l:(re.match(r'\W*(?:W\.)?(wand_\w+)',l) or [None,None])[1];mine={'wand_'+i for i in sys.argv[1].split(',')}
old={key(l):l for l in subprocess.check_output(['git','show','HEAD:'+w],text=True).split('\n') if key(l)};new=open(w).read().split('\n') # the old wands keep their drawings, and so their outlines
open(w,'w').write('\n'.join(old.get(key(l),l) if key(l) and key(l) not in mine else l for l in new))
p='src/shared/gen/Models.luau';s=open(p).read()
for i in sys.argv[1].split(','):
    for n in(f'wand_{i}_fine',f'wand_{i}'):
        m=json.load(open(f'build/geo/{n}.json'))
        bones=','.join('{'+q(b[0])+','+(q(b[1]) if b[1] else 'false')+''.join(','+num(v) for v in b[2:])+'}' for b in m['bones'])
        ps=',\n'.join('{id='+q(c['id'])+',bone='+q(c['bone'])+',pos={'+','.join(map(num,c['pos']))+'},size={'+','.join(map(num,c['size']))+'},shape='+q(c['shape'])+',color='+q(c['color'])+',mat='+q(c['mat'])+(',slot='+q(c['slot']) if c.get('slot') else '')+(',group='+q(c['group']) if c.get('group') else '')+(',refl='+num(c['refl']) if c.get('refl') else '')+(',trans='+num(c['trans']) if c.get('trans') else '')+(',shadow=false' if c.get('shadow') is False else '')+(',skin='+q(c['skin']) if c.get('skin') else '')+'}' for c in m['pieces'])
        e=f'["{n}"]={{height={num(m["height"])},pack="wandfine",bones={{{bones}}},pieces={{\n{ps}}}}},\n'
        a=s.find(f'["{n}"]=')
        if a>=0:
            b=re.compile(r'\n\["|\n\}\s*$').search(s,a+5).start()+1;s=s[:a]+e+s[b:]
        else:
            k=s.rstrip().rindex('}');s=s[:k]+e+'}\n'
open(p,'w').write(s)
P
