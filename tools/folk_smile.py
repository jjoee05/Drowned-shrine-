"""python3 tools/folk_smile.py <folder with *.glb> : gives MouthR and MouthL the CORNERS of the mouth. As made, they hold the middle of the upper lip and the cheek, so lifting them turned a smile upside down.
Only bone weights change, no picture, and a body already done is left alone. Runs on the unpacked bodies (build/folk here; assets/people in deploy, right after xz -dkf). src/shared/FolkSmile.luau tells by itself which of them the game has got. Owner: characters."""
import json,struct,glob,os,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_dress import dress # hair, caps and scarves seen from one metre
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4)
def smile(b):
    l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);o=28+l;j.setdefault('asset',{})
    if 'skins' not in j or '+smile' in j['asset'].get('generator',''): return None
    N=j['nodes'];J=[N[i]['name'] for i in j['skins'][0]['joints']]
    if not {'MouthR','MouthL','Jaw','Head','EyeR'}<=set(J): return None
    b=dress(b);l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);o=28+l;j.setdefault('asset',{})
    ix={n:i for i,n in enumerate(J)}
    def acc(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];return np.ndarray((a['count'],NC[a['type']]),CT[a['componentType']],b,o+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v['byteStride'],np.dtype(CT[a['componentType']]).itemsize) if v.get('byteStride') else None)
    S=[]
    for m in j['meshes']:
        for p in m['primitives']:
            a=p['attributes']
            if 'JOINTS_0' not in a: continue
            P,Q,W=acc(a['POSITION']),acc(a['JOINTS_0']),acc(a['WEIGHTS_0']);w=W.astype(float);w/=np.maximum(w.sum(1,keepdims=True),1e-9);F=np.zeros((len(P),len(J)))
            for k in range(4): np.add.at(F,(np.arange(len(P)),Q[:,k]),w[:,k])
            S.append((m.get('name',''),P,Q,W,F))
    skin=max((s for s in S if 'beard' not in s[0].lower() and 'hair' not in s[0].lower() and (s[4][:,ix['Head']]>.5).sum()>500),key=lambda s:(s[4][:,ix['MouthR']]>.02).sum(),default=None)
    if skin is None: return None
    P,F=skin[1],skin[4];r=F[:,ix['MouthR']]*(P[:,0]<.07);i=r.argmax();y0,z0=P[i,1]-.012,P[i,2] # the line between the lips
    low=lambda x:F[((P[:,0]-x)**2+(P[:,1]-y0+.03)**2+(P[:,2]>z0+.12)*9).argmin(),ix['Jaw']]
    cx=next((x for x in np.arange(.05,.13,.005) if low(x)<.15),.09) # where the lower lip ends
    front=(P[:,2]<z0+.12);d=(P[:,0]-cx)**2+(P[:,1]-y0)**2+(~front)*9;cz=P[d.argmin(),2]
    for name,P,Q,W,F in S:
        if any(k in name.lower() for k in('teeth','tongue','eye','scarf','shawl','shirt','coat','robe','waist','collar','hat','band','tie')): continue # a mouth does not pull a scarf
        ch=np.zeros(len(P),bool)
        # the lower lip goes with the jaw nearly to the corners: an open mouth is an oval, not a V
        ax=np.abs(P[:,0]);jw=F[:,ix['Jaw']];lip=(jw>.06)&(ax<cx+.02)&(P[:,1]<y0+.012)&(P[:,1]>y0-.13)&(P[:,2]<z0+.12)
        want=.74*np.clip(1-(ax/(cx+.012))**3.2,0,1)*np.clip(1-(y0-.075-P[:,1])/.055,0,1);up=np.where(lip,np.maximum(want,jw),jw);n=up>jw+1e-4
        F[n]*=((1-up[n])/np.maximum(1-jw[n],1e-6))[:,None];F[n,ix['Jaw']]=up[n];ch|=n
        for s,b_ in ((1,'MouthR'),(-1,'MouthL')):
            x=P[:,0]*s;c=ix[b_]
            dz=np.clip(1-(P[:,2]-cz-.05)/.12,0,1)
            k=.90*np.exp(-((x-cx)/np.where(x<cx,.040,.050))**2-((P[:,1]-y0)/.045)**2)+.34*np.exp(-((x-cx-.055)/.055)**2-((P[:,1]-y0-.085)/.060)**2)
            k*=dz*np.clip((x+.004)/.03,0,1);k[k<.012]=0;old=F[:,c].copy();n=(old>0)|(k>0)
            F[n,ix['Head']]+=old[n];F[n,c]=0;F[n]*=(1-k[n])[:,None];F[n,c]=k[n];ch|=n
        if not ch.any(): continue
        t=np.argsort(-F,1)[:,:4];v=np.take_along_axis(F,t,1);v/=np.maximum(v.sum(1,keepdims=True),1e-9)
        if W.dtype==np.float32: W[ch]=v[ch]
        else:
            g=np.iinfo(W.dtype).max;z=np.round(v*g).astype(int);z[:,0]+=g-z.sum(1);W[ch]=z[ch]
        Q[ch]=t[ch]
    j['asset']['generator']=j['asset'].get('generator','')+'+smile';h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4);body=bytes(b[20+l:])
    from folk_lean import lean
    out,a,b_=lean(struct.pack('<4sII',b'glTF',2,20+len(h)+len(body))+struct.pack('<I4s',len(h),b'JSON')+h+body)
    return out,a,b_
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='pack': # python3 tools/folk_smile.py pack [who ...] : finishes the bodies in assets/people themselves, so an upload needs no step of its own
        import lzma,re;from folk_kin import raw
        ids=sys.argv[2:] or re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M);a=b=n=0
        for w in ids:
            r=smile(bytearray(raw(w)))
            if not r: print('not done:',w);continue
            with lzma.open(f'assets/people/{w}.glb.xz','wb',preset=9) as q: q.write(r[0])
            n+=1;a+=r[1];b+=r[2]
        print(n,'bodies finished and packed;',a//max(n,1),'triangles each before,',b//max(n,1),'after');sys.exit()
    n=a=b=0
    for f in sorted(glob.glob(os.path.join(sys.argv[1],'*.glb'))):
        r=smile(bytearray(open(f,'rb').read()))
        if r: open(f,'wb').write(r[0]);n+=1;a+=r[1];b+=r[2]
    print(n,'bodies done;',a//max(n,1),'triangles each before,',b//max(n,1),'after')
