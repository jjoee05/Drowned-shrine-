# python3 prev.py raw-prefix out.jpg [mood 0..2] [step] [x0 x1]   A quick look at a painting before it goes in the game.
import sys, numpy as np; from PIL import Image
p,o=sys.argv[1:3]; m=int(sys.argv[3]) if len(sys.argv)>3 else 0; st=int(sys.argv[4]) if len(sys.argv)>4 else 4; x0,x1=(int(v) for v in sys.argv[5:7]) if len(sys.argv)>6 else (0,8192)
sun=np.array([[1.,.7,.4],[1,.33,.1],[.4,.58,1]])[m]*[1.55,1.2,.55][m]; sky=np.array([[.1,.32,.7],[.08,.13,.3],[.02,.05,.1]])[m]*.8; hz=np.array([[.62,.72,.78],[.8,.45,.25],[.05,.12,.18]])[m]
def lay(n,h):
  A=np.fromfile(f'{p}-{n}.a',np.uint8).reshape(h,8192,4)[::st,x0:x1:st]/255.; B=np.fromfile(f'{p}-{n}.b',np.uint8).reshape(h,8192,3)[::st,x0:x1:st]/255.; C=np.fromfile(f'{p}-{n}.c',np.uint8).reshape(h,8192,4)[::st,x0:x1:st]/255.
  alb=A[...,:3]**2; c=alb*(sun*(B[...,m:m+1]**2)*2.2+sky*.9); T=C[...,3:]; w=C[...,2:3]; c=c*(1-w)+w*hz*.6; c=c*T+hz*(1-T)*.8; c+=C[...,0:1]*np.array([.2,.9,.75]); return c,A[...,3:]
far,af=lay('far',1024); near,an=lay('near',512); H,Wd=far.shape[:2]; g=np.linspace(1,0,H)[:,None,None]; im=np.broadcast_to(hz*(1-g)+np.array([.12,.3,.65])*g,(H,Wd,3)).copy(); im=far*af+im*(1-af)
off=int(8192/360/st); hn=near.shape[0]; k=min(hn,hn-off); im=np.vstack([im,np.zeros((off,Wd,3))]); y=im.shape[0]-hn; im[y:]=near*an+im[y:]*(1-an)
im=im/(1+im*.25); im=np.clip(im*1.15,0,1)**(1/2.2); im=im[im.shape[0]//3:]; w=im.shape[1]; im=np.vstack([im[:,:w//2],im[:,w//2:]]) if len(sys.argv)<6 else im
Image.fromarray((im*255).astype(np.uint8)).save(o,quality=90)
