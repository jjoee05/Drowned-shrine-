// Crooked shelf bays packed with labelled wand boxes. Origin = bottom centre of the BACK, front looks to -Z. one piece shows hundreds of boxes.
import {PAL,bx,rb,real as one,wood,metal,rod,beam,dim} from './_shop_lib.mjs';
export default k=>{const {T,shade,merge,put,V,PI,lerp}=k;
 // WAND BOXES in photographed paper and cloth (sheet room_paper, tools/scans/roomsheets.py): 36 different ends (6 x 6, each 1/6 x 104/1024), a strip for the lid and the long sides of each of six faded colours. Edges are knocked round.
 const sink=()=>({P:[],N:[],C:[],U:[]}),px=v=>v/1024;
 const quad=(s,q,uv,n,v)=>{for(const i of[0,1,2,0,2,3]){s.P.push(...q[i]);s.N.push(...n);s.C.push(v,v,v);s.U.push(...uv[i])}};
 const geo=s=>{const g=new T.BufferGeometry();for(const[k,a,n]of[['position',s.P,3],['normal',s.N,3],['color',s.C,3],['uv',s.U,2]])g.setAttribute(k,new T.Float32BufferAttribute(a,n));g.userData.skin='room_paper';return g};
 // the end of the box looks to -Z. e = which of the 36 ends, f = which colour strip; r = how far the edges are knocked in
 function wandBox(s,x,y,z,w,h,d,a,yaw,v,e,f,R,stand){const c=Math.cos(a),q=Math.sin(a),cy=Math.cos(yaw),sy=Math.sin(yaw),r=R.r(.008,.018),P=(X,Y,Z)=>{const u=X*c-Y*q,t=X*q+Y*c;return[x+u*cy+Z*sy,y+t,z+Z*cy-u*sy]},N=(X,Y,Z)=>{const u=X*c-Y*q,t=X*q+Y*c;return[u*cy+Z*sy,t,Z*cy-u*sy]},X=w/2;
  const ex=e%6,ey=Math.floor(e/6),u0=ex/6+px(2),u1=(ex+1)/6-px(2),v0=px(ey*104+2),v1=px(ey*104+102),st=px(624+32*f+2),se=px(624+32*f+30),o=R.r(0,.35),L=Math.min(.6,d*.5);
  // seen from the front, +X is on the left: the picture must not be turned round
  const A=(X,Y)=>[lerp(u1,u0,(X+w/2)/w),lerp(v1,v0,Y/h)],B=(X,Y)=>stand?[lerp(u0,u1,Y/h),lerp(v0,v1,(X+w/2)/w)]:A(X,Y),F=[[-X+r,r],[-X+r,h-r],[X-r,h-r],[X-r,r]],O=[[-X,r*.2],[-X,h],[X,h],[X,r*.2]];
  quad(s,F.map(p=>P(p[0],p[1],0)),F.map(p=>B(...p)),N(0,0,-1),v);
  quad(s,[P(...O[1],r),P(...O[2],r),P(...F[2],0),P(...F[1],0)],[O[1],O[2],F[2],F[1]].map(p=>B(...p)),N(0,.7,-.7),v*1.15);                    // front top edge
  for(const[i,j,n]of[[0,1,-1],[3,2,1]]){const t=[P(...O[i],r),P(...O[j],r),P(...F[j],0),P(...F[i],0)],uv=[O[i],O[j],F[j],F[i]].map(p=>B(...p));quad(s,n<0?t:t.reverse(),n<0?uv:uv.reverse(),N(n*.7,0,-.7),v*1.02)}
  quad(s,[P(-X,h,r),P(-X,h,d),P(X,h,d),P(X,h,r)],[[o,st],[o+L,st],[o+L,se],[o,se]],N(0,1,0),v*.95);
  quad(s,[P(-X,0,d),P(-X,h,d),P(-X,h,r),P(-X,0,r)],[[o+L,se],[o+L,st],[o,st],[o,se]],N(-1,0,0),v*.72);
  quad(s,[P(X,0,r),P(X,h,r),P(X,h,d),P(X,0,d)],[[o,se],[o,st],[o+L,st],[o+L,se]],N(1,0,0),v*.72);
  if(s.back)quad(s,[P(X,r*.2,d),P(X,h,d),P(-X,h,d),P(-X,r*.2,d)],[A(X,0),A(X,h),A(-X,h),A(-X,0)].map(q=>[u0+(u1-q[0]),q[1]]),N(0,0,1),v*.9)}
 const END=R=>Math.floor(R()*35.99),FAMILY=e=>(e%6+Math.floor(e/6)*2)%6;
 // a book, spine to -Z: one of twenty spines, page edges on top
 function book(s,x,y,z,w,h,d,a,v,R){const c=Math.cos(a),q=Math.sin(a),i=Math.floor(R()*19.99),u0=px(i*42+1.5),u1=px(i*42+40.5),v0=px(818),v1=px(1022),P=(X,Y,Z)=>[x+X*c-Y*q,y+X*q+Y*c,z+Z],X=w/2,r=w*.3,E=(Y0,Y1,g)=>[[-X,Y0,r],[-X*.7,Y0,r*.3],[0,Y0,0],[X*.7,Y0,r*.3],[X,Y0,r]];
  const pr=[[-X,r],[-X*.72,r*.32],[0,0],[X*.72,r*.32],[X,r]];for(let j=0;j<4;j++){const[A,az]=pr[j],[B,bz]=pr[j+1],m=[(az-bz),-(B-A)],l=Math.hypot(...m),n=[m[0]/l,0,m[1]/l],U=t=>lerp(u1,u0,(t+X)/w);quad(s,[P(A,0,az),P(A,h,az),P(B,h,bz),P(B,0,bz)],[[U(A),v1],[U(A),v0],[U(B),v0],[U(B),v1]],n,v)}
  const cu=[lerp(u0,u1,.45),lerp(u0,u1,.55)];for(const t of[-1,1]){const k=[P(t*X,0,r),P(t*X,h,r),P(t*X,h,d),P(t*X,0,d)],uv=[[cu[0],v1],[cu[0],v0],[cu[1],v0],[cu[1],v1]];quad(s,t>0?k:k.reverse(),t>0?uv:uv.reverse(),[t,0,0],v*.75)}
  quad(s,[P(-X+.012,h-.02,r),P(-X+.012,h-.02,d),P(X-.012,h-.02,d),P(X-.012,h-.02,r)],[[px(842),px(820)],[px(842),px(1020)],[px(930),px(1020)],[px(930),px(820)]],[0,1,0],v*.9)}
 function bay(name,W,H,D,o={}){const R=k.rng(o.seed||3),wd=[],bd=[],S=sink(),bw=o.bw||[.3,.39],bh=o.bh||[.185,.24],gapR=o.gap||[.98,1.22];
  for(const s of[-1,1])wd.push(rb(.26,H,D+.06,s*(W/2-.13),H/2,-D/2,0,0,R.r(-.004,.004),.035));wd.push(dim(bx(W-.3,H-.1,.08,0,H/2,-.06),.2));
  let y=.42;
  while(y<H-.5){const sag=R.r(.02,.07),tl=R.r(-.012,.012),gap=Math.min(R.r(...gapR),H-.12-y),Y=x=>y+tl*x-sag*(1-(2*x/W)**2);
   for(let i=0;i<6;i++){const x0=-W/2+.2+(W-.4)*i/6,x1=x0+(W-.4)/6,m=(x0+x1)/2;bd.push(k.put(k.rbox(x1-x0+.02,.12,D-.12,.025),m,Y(m)-.06,-D/2-.05,0,0,Math.atan2(Y(x1)-Y(x0),x1-x0)))}
   let x=-W/2+.3;while(x<W/2-.62){if(R()<.055){x+=R.r(.18,.55);continue}
    if(R()<.075&&!o.far){const n=3+Math.floor(R()*6),lean=R()<.5?R.r(.06,.16)*(R()<.5?-1:1):0;if(lean<0)x+=.1;for(let i=0;i<n&&x<W/2-.45;i++){const w=R.r(.1,.19),h=Math.min(gap-.16,R.r(.58,.86));book(S,x+w/2,Y(x),-D+R.r(.16,.34),w,h,.72,lean*(1-i/n*.5)+R.r(-.01,.01),R.r(.62,.95),R);x+=w+.008}x+=lean?.12:0;continue}
    if(R()<.05&&!o.far){const n=2+Math.floor(R()*4);for(let i=0;i<n&&x<W/2-.5;i++){const w=R.r(.2,.24),h=Math.min(gap-.12,R.r(.34,.4)),e=END(R);wandBox(S,x+w/2,Y(x),-D+R.r(.16,.3),w,h,1,R.r(-.05,.05),0,R.r(.6,.85),e,FAMILY(e),R,true);x+=w+.01}continue}
    const w=R.r(...bw),n=Math.max(1,Math.floor((gap-.14)/((bh[0]+bh[1])/2))-Math.floor(R()*R()*3.4));let h0=Y(x+w/2),lean=0;const N=(gap-.1)/bh[0],run=R()<.35?END(R):-1;
    for(let i=0;i<n;i++){const h=R.r(...bh);if(h0+h-Y(x)>gap-.1)break;lean+=R.r(-.014,.014);const last=i==n-1,out=R()<.07?-R.r(.1,.3):R.r(-.05,.05),v=lerp(1,.62,i/N)*R.r(.72,1.02),e=run>=0&&R()<.7?run:END(R);
     wandBox(S,x+w/2+lean,h0,-D+.2+out,w-.012,h-.005,o.far?.5:1.1,tl+R.r(-.012,.012)+(last&&R()<.12?R.r(-.05,.05):0),R.r(-.03,.03)+(last&&R()<.15?R.r(-.3,.3):0),v,e,FAMILY(e),R);h0+=h}
    x+=w+R.r(.004,.03)}
   y+=gap}
  bd.push(rb(W+.1,.3,D+.16,0,H-.1,-D/2),rb(W+.34,.16,D+.4,0,H+.12,-D/2,0,0,0,.05),rb(W+.02,.38,D+.1,0,.2,-D/2),rb(W+.2,.06,D+.26,0,H-.27,-D/2,0,0,0,.025));
  if(o.crown){wd.push(rb(W*.5,.5,.3,0,H+.42,-D+.1),k.put(k.ball(.3,.34,.2,8,6),0,H+.82,-D+.1))}
  return one(k,name,H,[['case',wd,wood('#8a6142',{skin:['room_oak',3.4,'y','#8f7e72']})],['boards',bd,wood('#8a6142',{skin:['room_oak',3.4,'x','#9c8a7c']})],['boxes',geo(S),{color:'#ffffff',mat:'Cardboard',shape:'Block',ao:false}]])}
 // a loose stack / row of boxes to put on anything (4 wide)
 function row(name,W,rows,seed,D=1.2){const R=k.rng(seed),S=sink();S.back=1;let x=-W/2;while(x<W/2-.3){const w=R.r(.34,.46),n=Math.max(1,rows-Math.floor(R()*R()*rows));let h=0;for(let i=0;i<n;i++){const q=R.r(.21,.27),e=END(R),last=i==n-1;wandBox(S,x+w/2+R.r(-.02,.02),h,-D/2+R.r(-.06,.06),w-.01,q-.005,D,R.r(-.012,.012),R.r(-.035,.035)+(last&&R()<.25?R.r(-.22,.22):0),R.r(.8,1.05),e,FAMILY(e),R);h+=q}x+=w+.01}
  return one(k,name,rows*.24,[['boxes',geo(S),{color:'#ffffff',mat:'Cardboard',shape:'Block',ao:false}]])}
 // ladder leaning to +Z on a brass rail: foot at z=-1.9, top hook at the origin plane z=0, 11.5 tall
 const lad=(name,H,run)=>{const w=[],b=[];for(const s of[-1,1])w.push(beam([s*.8,.25,-run],[s*.72,H,-.1],.17,.26));for(let y=1;y<H-.3;y+=1.02){const t=(y-.25)/(H-.25);w.push(rod([-.78,y,lerp(-run,-.1,t)],[.78,y,lerp(-run,-.1,t)],.075,7))}
  for(const s of[-1,1]){b.push(put(k.cyl(.24,.24,.12,14),s*.8,.24,-run,0,0,PI/2),k.put(new T.TorusGeometry(.2,.05,6,12),s*.72,H-.35,0,0,PI/2,0))}
  return one(k,name,H,[['wood',w,wood(PAL.oak)],['brass',b,metal()]])};
 // one box on its own, 0.42 x 0.27 x 1.7, end to -Z: six of them, none like another
 const single=[0,1,2,3,4,5].map(i=>{const R=k.rng(200+i*17),S=Object.assign(sink(),{back:1}),e=[1,9,14,22,27,34][i];wandBox(S,0,0,-.85,.42,.27,1.7,0,0,1.05,e,FAMILY(e),R);return one(k,'room_box_'+'abcdef'[i],.27,[['box',geo(S),{color:'#ffffff',mat:'Cardboard',shape:'Block',ao:false}]])});
 return [...single,bay('shop_bay_a',8,11,1.7,{seed:3}),bay('shop_bay_b',8,11,1.7,{seed:91}),bay('shop_bay_slim',4,11,1.7,{seed:17}),bay('shop_bay_low',8,5.4,1.6,{seed:55}),bay('shop_bay_far',8,12.5,1.5,{seed:23,far:1,bw:[.44,.6],bh:[.27,.34],gap:[1.15,1.4]}),
  row('shop_boxrow_a',4,4,5),row('shop_boxrow_b',4,3,77),lad('ladder_rail',11.4,2.6)]}
