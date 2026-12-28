"""The forty-three, packed: python3 people/pack.py          makes assets/people/crowd/<id>.npz (shape only), pages/*.jpg|png (cloth, skin and hair, shared) and src/shared/PeopleBook.luau
                      python3 people/pack.py out <dir>  turns them into <dir>/<id>.glb without pictures, ready for the importer. Owner: people."""
import sys,os,json;sys.path.insert(0,'people')
import numpy as np,cv2
D='assets/people/crowd'
def pack():
    import crowd as K;from folk import FOLK
    os.makedirs(D+'/pages',exist_ok=True);book={}
    for i,s in FOLK.items():
        P,Q=K.person({**s,'id':i});bones=list(Q);z={'bones':np.array(bones),'joints':np.array([Q[b] for b in bones],np.float32)};pcs=[]
        for p in P:
            W=np.stack([p['W'][:,p['names'].index(b)] if b in p['names'] else np.zeros(len(p['v'])) for b in bones],1);t=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,t,1);w/=np.maximum(w.sum(1,keepdims=True),1e-9)
            n=p['name'];z[n+'.v']=np.round(p['v']*2000).astype(np.int16);z[n+'.n']=np.round(np.clip(p['n'],-1,1)*127).astype(np.int8);z[n+'.u']=np.round(np.clip(p['uv'],-1,2)*16000).astype(np.int16);z[n+'.b']=t.astype(np.uint8);z[n+'.w']=np.round(w*255).astype(np.uint8);z[n+'.i']=p['i'].astype(np.uint16 if len(p['v'])<65536 else np.uint32)
            pcs.append((n,p['mat'],p['rgb']))
        np.savez_compressed(f'{D}/{i}.npz',**z);book[i]=dict(height=round(float(max(p['v'][:,1].max() for p in P if p['name']=='head')),2),pieces=pcs);print(i,os.path.getsize(f'{D}/{i}.npz')//1024,'KB',sum(len(p['i'])//3 for p in P),flush=True)
    used={m for b in book.values() for _,m,_ in b['pieces']}
    for k,m in K.PAGES.items():
        if k not in used: continue
        c=np.clip(m['color'],0,255).astype(np.uint8);n=np.clip(m['normal'],0,255).astype(np.uint8);r=np.clip(m['rough'],0,255).astype(np.uint8);f=f'{D}/pages/{k}'
        cv2.imwrite(f+('_c.png' if c.shape[2]==4 else '_c.jpg'),c,[] if c.shape[2]==4 else [1,88]);cv2.imwrite(f+'_n.jpg',n,[1,86]);cv2.imwrite(f+'_r.jpg',cv2.resize(r,(min(512,r.shape[1]),)*2,interpolation=cv2.INTER_AREA),[1,85])
    hx=lambda c:'%02x%02x%02x'%tuple(int(round(min(1,max(0,x/.62))*255)) for x in c)
    L=['--!strict','-- Made by people/pack.py: who wears what. piece = { page, colour that the page is multiplied with }. Do not edit by hand. Owner: people.','return {']
    for i,b in book.items(): L.append(f'\t{i} = {{ height = {b["height"]}, pieces = {{ '+', '.join(f'{n} = {{ "{m}"'+(f', "{hx(c)}"' if c else '')+' }' for n,m,c in b['pieces'])+' } },')
    open('src/shared/PeopleBook.luau','w').write('\n'.join(L+['} :: { [string]: { height: number, pieces: { [string]: { string } } } }',''])) 
def out(d):
    import struct;os.makedirs(d,exist_ok=True)
    from make import PAR,glb
    for f in sorted(os.listdir(D)):
        if not f.endswith('.npz'): continue
        z=np.load(f'{D}/{f}');bones=[str(b) for b in z['bones']];Q=dict(zip(bones,z['joints']));P=[]
        for k in z.files:
            if not k.endswith('.v'): continue
            n=k[:-2];v=z[k]/2000;W=np.zeros((len(v),len(bones)));np.put_along_axis(W,z[n+'.b'].astype(int),z[n+'.w']/255,1);nn=z[n+'.n']/127;nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9)
            P.append(dict(name=n,v=v,n=nn,uv=z[n+'.u']/16000,i=z[n+'.i'].astype(int),W=W,names=bones,mat='x'))
        g=np.full((4,4,3),160,np.float32);glb(f'{d}/{f[:-4]}.glb',P,{'x':dict(color=g,normal=np.full((4,4,3),(255,127.5,127.5),np.float32),rough=np.full((4,4),200,np.float32))},Q,PAR)
if __name__=='__main__': out(sys.argv[2]) if sys.argv[1:2]==['out'] else pack()
