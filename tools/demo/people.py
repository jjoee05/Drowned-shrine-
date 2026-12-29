"""python3 tools/demo/people.py <outdir>: the customers (assets/people/crowd) and four of the game's own movements → small files for the graphics demo. Owner: people chat."""
import sys,os,json,subprocess,re,numpy as np,cv2
from PIL import Image
sys.path.insert(0,'people');from make import PAR
D='assets/people/crowd';OUT=sys.argv[1]+'/p';os.makedirs(OUT,exist_ok=True)
txt=open('src/shared/PeopleBook.luau').read();B={}
for m in re.finditer(r'^\t(\w+) = \{ height = ([\d.]+), pieces = \{ (.*) \} \},$',txt,re.M): B[m[1]]=dict(height=float(m[2]),pieces={a:(b,c) for a,b,c in re.findall(r'(\w+) = \{ "(\w+)"(?:, "(\w+)")? \}',m[3])})
pages=set();idx={}
for i,b in B.items():
    z=np.load(f'{D}/{i}.npz');buf=b'';J=dict(h=b['height'],bones=[str(x) for x in z['bones']],joints=np.round(z['joints'],4).tolist(),pieces=[])
    def put(a):
        global buf
        o=len(buf);d=a.tobytes();buf+=d+b'\0'*((4-len(d)%4)%4);return o
    J['par']=[J['bones'].index(PAR[x]) if PAR[x] else -1 for x in J['bones']]
    for n,(pg,c) in b['pieces'].items():
        v=z[n+'.v'];k=len(v);pages.add(pg);nn=np.zeros((k,4),np.int8);nn[:,:3]=z[n+'.n']
        J['pieces'].append(dict(n=n,pg=pg,c=c or 'ffffff',k=k,i=len(z[n+'.i']),v=put((v.astype(np.float32)/2000).astype(np.float32)),nn=put(nn),u=put(z[n+'.u'].astype(np.float32)/16000),b=put(z[n+'.b']),w=put(z[n+'.w']),ix=put(z[n+'.i'].astype(np.uint16) if k<65536 else z[n+'.i'].astype(np.uint32)),big=int(k>=65536),a=int(os.path.exists(f'{D}/pages/{pg}_c.png'))))
    open(f'{OUT}/{i}.bin','wb').write(buf);json.dump(J,open(f'{OUT}/{i}.json','w'))
for pg in pages:
    a=os.path.exists(f'{D}/pages/{pg}_c.png')
    im=Image.open(f'{D}/pages/{pg}_c.'+('png' if a else 'jpg'));s=1024 if a or pg[:4]=='head' or im.width<1024 else 1024
    im.resize((min(s,im.width),)*2,Image.LANCZOS).save(f'{OUT}/{pg}_c.webp',quality=84,method=4)
    for k in 'nr':
        q=Image.open(f'{D}/pages/{pg}_{k}.jpg').convert('RGB');w=min(q.width,1024 if k=='n' else 512);q.resize((w,w),Image.LANCZOS).save(f'{OUT}/{pg}_{k}.webp',quality=80 if k=='n' else 65,method=4)
# movements: every bone against its own rest place, so that they fit everybody
z=np.load(f'{D}/wat.npz');bn=[str(b) for b in z['bones']];jt={b:j for b,j in zip(bn,z['joints'].astype(float))};json.dump({b:[PAR[b] or '',*map(float,jt[b])] for b in bn},open('/tmp/skel_demo.json','w'))
A={};fps=15
for name,anim,dur,att in (('idle','idle',8,'{"LookAt":[1.0,5.3,-12]}'),('talk','talk',6,'{"LookAt":[0,5.3,-12]}'),('warm','warm',5,'{"LookAt":[0,5.3,-12]}'),('walk','walk',4,'{"LookAt":[0,5.3,-40]}')):
    ts=','.join('%.4f'%(1+k/fps) for k in range(dur*fps));r=subprocess.run(['../bin/lune','run','tools/pose','customer',anim,ts,att],capture_output=True,text=True,env={**os.environ,'SKEL':'/tmp/skel_demo.json'});F=json.loads(r.stdout.strip().split('\n')[-1]);out=[]
    for f in F:
        M={b:(np.array(f[b][3:]).reshape(3,3),np.array(f[b][:3])) for b in bn if b in f};row=[]
        for b in bn:
            if b not in M: row+=[0,0,0,1,0,0,0];continue
            R,p=M[b];q=PAR[b]
            if q in M: Rp,pp=M[q];R,p=Rp.T@R,Rp.T@(p-pp);p=p-(jt[b]-jt[q])
            else: p=p-jt[b]
            t=np.trace(R)
            if t>0: s=np.sqrt(t+1)*2;w=[(R[2,1]-R[1,2])/s,(R[0,2]-R[2,0])/s,(R[1,0]-R[0,1])/s,s/4]
            else:
                i=int(np.argmax(np.diag(R)));j,k=(i+1)%3,(i+2)%3;s=np.sqrt(max(1e-9,1+R[i,i]-R[j,j]-R[k,k]))*2;w=[0,0,0,(R[k,j]-R[j,k])/s];w[i]=s/4;w[j]=(R[j,i]+R[i,j])/s;w[k]=(R[k,i]+R[i,k])/s
            row+=[*w,*p]
        out.append(np.round(row,4).tolist())
    A[name]=dict(fps=fps,f=out)
json.dump(dict(bones=bn,anims=A),open(f'{OUT}/moves.json','w'),separators=(',',':'))
R=json.load(open('/tmp/reg.json'));L=[dict(id=r['id'],n=r['name'],t=r['trade'],s=r['hello']) for r in R if r['id'] in B]
L+=[dict(id='crake',n='Isidor Crake',t='Puts out lights. The one you duel',s=''),dict(id='rafe',n='Rafe',t='Eighteen, wants a practice duel',s=''),dict(id='granny',n='Granny',t='Wants to know if her wand still works',s=''),dict(id='thief',n='The thief',t='Grabs a wand and runs for the trees',s='')]
json.dump(L,open(f'{OUT}/list.json','w'),ensure_ascii=False);print(len(L),'people',len(pages),'pages',sum(os.path.getsize(f'{OUT}/{f}') for f in os.listdir(OUT))/1e6,'MB')
