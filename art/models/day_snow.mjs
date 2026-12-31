// SNOW (owner: day, client/DaySnow): what lies in the Lane on a snow day. No pictures; the material is Roblox's own snow, the shape is ours.
//   day_snowheap   what was shovelled or blown together before a door: about 4.6 across, 1.35 high, thrown up in lumps, with crumbs round it; foot at the origin
//   day_snowdrift  along the foot of a wall, 7 long: steep and high at the back (+Z), run out thin to the front, scooped by the wind
import {surf,ball,put,shade,merge,sin,cos,PI,abs,min,max,exp,ss,lerp,rng} from '../lib/kit.mjs';
const n2=(x,y)=>.5*sin(x*1.7+y*.9+.4)*cos(y*1.3-x*.6)+.3*sin(x*3.9-y*2.3+1.1)*cos(y*3.1+x*1.2)+.2*sin(x*8.3+y*5.7)*cos(y*7.9-x*4.1);
export default k=>{const out=[],o={mat:'Snow',color:'#a9b4c8',ao:false,shadow:false};
 {const m=k.model('day_snowheap',{height:1.35,pack:'day'}).bone('Root',null,[0,0,0]);
  const at=(u,v)=>{const a=u*2*PI,q=1+.16*sin(a*2+.7)+.10*sin(a*3+2)+.06*sin(a*7+1)+.035*sin(a*13),r=v*q,x=cos(a)*r*2.2,z=sin(a)*r*1.55,b=max(0,1-v*v);
   const lump=.22*max(0,n2(x*1.5+3,z*1.6))+.14*abs(n2(x*3.2,z*3.4+5))+.05*n2(x*8,z*9);
   return[x,1.02*b**.85*(.82+.36*n2(x*.8+1,z*.9))+lump*b**.4-.06*v,z]};
  const g=surf(at,42,15,true);g.computeVertexNormals();
  const R=rng(8),c=[];for(let i=0;i<17;i++){const a=R()*2*PI,r=1+.34*R(),s=.05+.11*R();c.push(put(ball(s,s*.8,s,8,6),cos(a)*r*2.25,s*.35,sin(a)*r*1.6,R()*3,R()*3,0))}
  m.piece('snow','Root',shade(merge(g,...c),(x,y,z)=>min(1.04,.80+.22*ss(0,.55,y)+.05*n2(x*5,z*5))),o);out.push(m)}
 {const m=k.model('day_snowdrift',{height:.8,pack:'day'}).bone('Root',null,[0,0,0]);
  const at=(u,v)=>{const x=lerp(-3.5,3.5,u),e=ss(0,.22,u)*ss(0,.16,1-u),d=1.25+.35*n2(x*.7,2)+.2*sin(x*2.1),z=lerp(-d*(.25+.75*e),.55,v),h=.62*(.75+.5*n2(x*.6+4,1))*e;
   return[x,h*(v**1.7)*(1+.12*n2(x*2.2,z*3))+.03*n2(x*4,z*6)*v*(1-v)*4-.05*(1-v),z]};
  const g=surf((u,v)=>at(1-u,v),40,10);g.computeVertexNormals();
  m.piece('snow','Root',shade(g,(x,y,z)=>.84+.2*ss(0,.4,y)+.04*n2(x*6,z*6)),o);out.push(m)}
 return out};
