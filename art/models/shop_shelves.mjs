// Crooked shelf bays packed with labelled wand boxes. Origin = bottom centre of the BACK, front looks to -Z. 5-6 pieces show hundreds of boxes.
import {PAL,bx,rb,one,wood,metal,rod,beam,dim} from './_shop_lib.mjs';
const COL=['#853536','#476454','#46536f','#a98d62'];
export default k=>{const {T,shade,merge,put,V,PI,lerp}=k;
 // raw quads: fast and small. box without back and bottom
 const sink=()=>({P:[],N:[],C:[]});
 const quad=(s,a,b,c,d,n,v)=>{for(const p of[a,b,c,a,c,d]){s.P.push(...p);s.N.push(...n);s.C.push(v,v,v)}};
 const geo=s=>{const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(s.P,3));g.setAttribute('normal',new T.Float32BufferAttribute(s.N,3));g.setAttribute('color',new T.Float32BufferAttribute(s.C,3));return g};
 function wandBox(s,lab,x,y,z,w,h,d,a,v,label,R){const c=Math.cos(a),q=Math.sin(a),P=(X,Y,Z)=>[x+X*c-Y*q,y+X*q+Y*c,z+Z];const X=w/2,A=P(-X,0,0),B=P(X,0,0),C=P(X,h,0),D=P(-X,h,0),A2=P(-X,0,d),B2=P(X,0,d),C2=P(X,h,d),D2=P(-X,h,d);
  quad(s,A,D,C,B,[0,0,-1],v);quad(s,D,D2,C2,C,[0,1,0],v*.9);quad(s,A,A2,D2,D,[-1,0,0],v*.7);quad(s,B,C,C2,B2,[1,0,0],v*.7);
  if(label){const lx=w*.4,y0=h*.16,y1=h*.84,m=(y0+y1)/2,e=h*.05,u=v*R.r(.85,1.05),z0=-.012;const r=(a,b,c,d,q)=>quad(lab,P(a,c,z0),P(a,d,z0),P(b,d,z0),P(b,c,z0),[0,0,-1],q);if(label==2){r(-lx,lx,m+e,y1,u);r(-lx,lx,m-e,m+e,u*.45);r(-lx,lx,y0,m-e,u)}else r(-lx,lx,y0,y1,u*.92)}}
 function bay(name,W,H,D,o={}){const R=k.rng(o.seed||3),wd=[],S=COL.map(sink),lab=sink(),bw=o.bw||[.3,.39],bh=o.bh||[.185,.24],gapR=o.gap||[.98,1.22];
  for(const s of[-1,1])wd.push(rb(.26,H,D+.06,s*(W/2-.13),H/2,-D/2,0,0,R.r(-.004,.004)));wd.push(dim(bx(W-.3,H-.1,.08,0,H/2,-.06),.3));
  let y=.42;const board=(y,tl,sag)=>{const g=new T.BoxGeometry(W-.4,.12,D-.12,10,1,1),p=g.attributes.position;for(let i=0;i<p.count;i++){const x=p.getX(i);p.setXYZ(i,x,p.getY(i)-.06+y+tl*x-sag*(1-(2*x/W)**2),p.getZ(i)-D/2-.05)}g.computeVertexNormals();return g};
  while(y<H-.5){const sag=R.r(.03,.13),tl=R.r(-.012,.012),gap=Math.min(R.r(...gapR),H-.12-y),Y=x=>y+tl*x-sag*(1-(2*x/W)**2);wd.push(board(y,tl,sag));
   let x=-W/2+.3;while(x<W/2-.62){if(R()<.06){x+=R.r(.2,.6);continue}
    if(R()<.05&&!o.far){const n=2+Math.floor(R()*4);for(let i=0;i<n&&x<W/2-.5;i++){const w=R.r(.12,.2),h=Math.min(gap-.12,R.r(.62,.88));wandBox(S[Math.floor(R()*3)],lab,x+w/2,Y(x),-D+R.r(.16,.3),w,h,.9,R.r(-.05,.05),R.r(.5,.75),0,R);x+=w+.01}continue}
    const w=R.r(...bw),n=Math.max(1,Math.floor((gap-.14)/((bh[0]+bh[1])/2))-Math.floor(R()*R()*3));let h0=Y(x+w/2),lean=0;const N=(gap-.1)/bh[0];
    for(let i=0;i<n;i++){const h=R.r(...bh);if(h0+h-Y(x)>gap-.1)break;lean+=R.r(-.012,.012);const out=R()<.07?-R.r(.1,.3):R.r(-.05,.05),v=lerp(1,.62,i/N)*R.r(.62,1);
     wandBox(S[Math.min(3,Math.floor(R()*5.2))],lab,x+w/2+lean,h0,-D+.2+out,w-.012,h-.006,o.far?.5:1.1,tl+R.r(-.03,.03),v,R()<.88?(o.far||y>7?1:2):0,R);h0+=h}
    x+=w+R.r(.004,.03)}
   y+=gap}
  wd.push(rb(W+.1,.3,D+.16,0,H-.1,-D/2),rb(W+.34,.16,D+.4,0,H+.12,-D/2),rb(W+.02,.38,D+.1,0,.2,-D/2));
  if(o.crown){wd.push(rb(W*.5,.5,.3,0,H+.42,-D+.1),k.put(k.ball(.3,.34,.2,8,6),0,H+.82,-D+.1))}
  const N=['red','green','blue','tan'];
  return one(k,name,H,[['case',wd,wood('#8a6142')],...S.map((s,i)=>['box_'+N[i],geo(s),{color:COL[i],slot:N[i],mat:'Cardboard',shape:'Block',ao:false}]),['labels',geo(lab),{color:'#f0dfb4',mat:'Cardboard',shape:'Block',ao:false,shadow:false}]])}
 // a loose stack / row of boxes to put on anything (4 wide)
 function row(name,W,rows,seed,D=1.2){const R=k.rng(seed),S=COL.map(sink),lab=sink();let x=-W/2;while(x<W/2-.3){const w=R.r(.34,.46),n=Math.max(1,rows-Math.floor(R()*R()*rows));let h=0;for(let i=0;i<n;i++){const q=R.r(.21,.27);wandBox(S[Math.floor(R()*4)],lab,x+w/2+R.r(-.02,.02),h,-D/2+R.r(-.06,.06),w-.01,q-.005,D,R.r(-.02,.02),R.r(.65,1),R()<.9?2:0,R);h+=q}x+=w+.01}
  const N=['red','green','blue','tan'];return one(k,name,rows*.24,[...S.map((s,i)=>['box_'+N[i],geo(s),{color:COL[i],slot:N[i],mat:'Cardboard',shape:'Block',ao:false}]),['labels',geo(lab),{color:'#f0dfb4',mat:'Cardboard',shape:'Block',ao:false,shadow:false}]])}
 // ladder leaning to +Z on a brass rail: foot at z=-1.9, top hook at the origin plane z=0, 11.5 tall
 const lad=(name,H,run)=>{const w=[],b=[];for(const s of[-1,1])w.push(beam([s*.8,.25,-run],[s*.72,H,-.1],.17,.26));for(let y=1;y<H-.3;y+=1.02){const t=(y-.25)/(H-.25);w.push(rod([-.78,y,lerp(-run,-.1,t)],[.78,y,lerp(-run,-.1,t)],.075,7))}
  for(const s of[-1,1]){b.push(put(k.cyl(.24,.24,.12,14),s*.8,.24,-run,0,0,PI/2),k.put(new T.TorusGeometry(.2,.05,6,12),s*.72,H-.35,0,0,PI/2,0))}
  return one(k,name,H,[['wood',w,wood(PAL.oak)],['brass',b,metal()]])};
 return [bay('shop_bay_a',8,11,1.7,{seed:3}),bay('shop_bay_b',8,11,1.7,{seed:91}),bay('shop_bay_slim',4,11,1.7,{seed:17}),bay('shop_bay_low',8,5.4,1.6,{seed:55}),bay('shop_bay_far',8,12.5,1.5,{seed:23,far:1,bw:[.44,.6],bh:[.27,.34],gap:[1.15,1.4]}),
  row('shop_boxrow_a',4,4,5),row('shop_boxrow_b',4,3,77),lad('ladder_rail',11.4,2.6)]}
