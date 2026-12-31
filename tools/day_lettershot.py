#!/usr/bin/env python3
"""tools/day_lettershot.py <out.jpg>: the letter over the counter as the player has it: on its nail, held up, torn (Shared/DayLetter). The ink is the screen's own (tools/uishot dayletter, render that first), laid on the sheet in perspective. Preview, not Roblox. Owner: day."""
import json,subprocess,sys,numpy as np,cv2
rx=lambda a:np.array([[1,0,0,0],[0,np.cos(a),-np.sin(a),0],[0,np.sin(a),np.cos(a),0],[0,0,0,1]]);ry=lambda a:np.array([[np.cos(a),0,np.sin(a),0],[0,1,0,0],[-np.sin(a),0,np.cos(a),0],[0,0,0,1]]);rz=lambda a:np.array([[np.cos(a),-np.sin(a),0,0],[np.sin(a),np.cos(a),0,0],[0,0,1,0],[0,0,0,1]])
tr=lambda x,y,z:np.array([[1,0,0,x],[0,1,0,y],[0,0,1,z],[0,0,0,1.]]);A=lambda x,y,z:rx(x)@ry(y)@rz(z)
MAP='Shop2';keep=open(f'build/maps/{MAP}.json').read();base=json.loads(keep);c=next(m['cf'] for m in base['markers'] if m['name']=='Customer')[:3]
import re;src=open('src/shared/DayLetter.luau').read();at=[float(v) for v in re.search(r'Letter.AT = V3\(([^)]*)\)',src)[1].split(',')]
spot=tr(*(np.array(c)+at))@ry(np.pi);SX,SY=.98,1.32
ui=cv2.imread('build/shots/ui_dayletter_1520.jpg');s=ui.shape[1]/1920;ui=ui[int(68*s):int((68+943)*s),int(610*s):int((610+700)*s)];ink=np.clip(ui.astype(np.float32)/np.median(ui.reshape(-1,3),0),0,1);ink=cv2.resize(ink,(700,943))
W,H=960,540
def shot(eye,look,fov,sheets,name):
    m=json.loads(keep);F=np.array(look,float)-eye;F/=np.linalg.norm(F);R=np.cross(F,[0,1,0]);R/=np.linalg.norm(R);U=np.cross(R,F);fo=H/2/np.tan(np.radians(fov/2))
    G={}
    for model,M,_ in sheets:
        for p in json.load(open(f'build/geo/{model}.json'))['pieces']:
            L=M@tr(*p['pos']);m['parts'].append(dict(s='Part',z=p['size'],c=[*L[:3,3],*L[:3,:3].ravel()],k=p['color'].lstrip('#'),m=p['mat'],t=0,r=0,sh=False,e=f"{model}__{p['id']}"))
    json.dump(m,open(f'build/maps/{MAP}.json','w'),default=float)
    try:subprocess.run(['node','tools/render.mjs','map',MAP,'--light','game','--fov',str(fov),'--size',f'{W}x{H}','--shot','l|%f,%f,%f|%f,%f,%f'%(*eye,*look)],capture_output=True)
    finally:open(f'build/maps/{MAP}.json','w').write(keep)
    im=cv2.imread(f'build/shots/{MAP}_l.jpg').astype(np.float32)
    for _,M,half in sheets:
        if half is None:continue
        q=np.array([[SX/2,SY/2],[-SX/2,SY/2],[-SX/2,-SY/2],[SX/2,-SY/2]]);P=[]  # its own +X is on our left
        for x,y in q:
            v=(M@[x,y,-.004,1])[:3]-eye;d=v@F;P.append([W/2+fo*(v@R)/d,H/2-fo*(v@U)/d])
        I=ink.copy()
        if half<0:I[:,:350]=1
        if half>0:I[:,350:]=1
        T=cv2.getPerspectiveTransform(np.float32([[0,0],[700,0],[700,943],[0,943]]),np.float32(P));im*=cv2.warpPerspective(I,T,(W,H),flags=cv2.INTER_AREA,borderValue=(1,1,1))
    cv2.imwrite(name,im)
def sm(a,b,t):u=min(1,max(0,(t-a)/(b-a)));return u*u*(3-2*u)
def torn(i,t):
    o=.10*sm(.05,.55,t)+.5*sm(.5,.75,t);f=max(0,t-.62-(.12 if i>0 else 0));d=2.1*f*f/(1+.55*f);return tr(i*(.05*sm(0,.5,t)+.35*f)+.16*np.sin(f*6+i)*(f>0),-d,-.35*f)@A(.9*np.sin(f*5)*min(1,f*2),0,-i*o-i*f*1.1)
hang=tr(0,.6,0)@A(.05,0,.045)@tr(0,-.6,0);nail=('day_letter_nail',spot@tr(0,.6,-.004),None)
eye=np.array([c[0]+1.0,5.3,c[2]+8.0]);look=[c[0]+1.2,5.2,c[2]]
shot(eye,look,60,[('day_letter',spot@hang,0),nail],'/tmp/l1.jpg')
F=np.array(look)-eye;F/=np.linalg.norm(F);R=np.cross(F,[0,1,0]);R/=np.linalg.norm(R);U=np.cross(R,F);cam=np.eye(4);cam[:3,0],cam[:3,1],cam[:3,2],cam[:3,3]=R,U,-F,eye
shot(eye,look,60,[('day_letter',cam@tr(0,0,-(SY/.8)/(2*np.tan(np.radians(30))))@A(.02,np.pi,-.015),0),nail],'/tmp/l2.jpg')
for j,t in enumerate((.58,.95)):shot(eye+[0.4,0,-.9],[c[0]+1.6,5.0,c[2]],58,[('day_letter_l',spot@torn(-1,t),-1),('day_letter_r',spot@torn(1,t),1),nail],f'/tmp/l{3+j}.jpg')
r=[cv2.imread(f'/tmp/l{i}.jpg') for i in(1,2,3,4)];cv2.imwrite(sys.argv[1],np.vstack([np.hstack(r[:2]),np.hstack(r[2:])]),[1,88])
