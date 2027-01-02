# After `node art/build.mjs` on a machine without meshoptimizer: keeps the committed list (src/shared/gen/Models.luau) and takes over only the nights' own models. python3 tools/night_models.py
import subprocess,re
F='src/shared/gen/Models.luau';new=open(F).read();old=subprocess.run(['git','show','HEAD:'+F],capture_output=True,text=True).stdout
def split(s):
    h,r=s.split('return {\n',1);return h,[p for p in re.split(r'(?m)^(?=\["[\w]+"\]=\{height)',r) if p]
nm=lambda p:re.match(r'\["(\w+)"\]',p).group(1);cut=lambda x:re.sub(r'\n\}\n$','\n',x)
h,N=split(new);_,O=split(old);o={}
for p in O: o.setdefault(nm(p),[]).append(cut(p)) # two files may both make a model of one name
n=0;out=[]
for p in N:
    k=nm(p)
    if k not in o or k.startswith(('night_','floor_road','pine_','oak_mid','oak_far','birch_mid','bare_mid','pale_mid','land_area_','cliff_real','standing_real','unicorn','walking_tree','troll','serpent','dragon','church_','town_is_church')): n+=(o.get(k) or [0])[0]!=cut(p);out.append(cut(p))
    else: out.append(o[k].pop(0) if len(o[k])>1 else o[k][0])
open(F,'w').write(h+'return {\n'+''.join(out)+'}\n');print(n,'models taken over')
