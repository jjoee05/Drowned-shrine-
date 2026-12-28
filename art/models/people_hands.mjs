// Hands and bare forearms of the `customer`, and the tells that live on them. The joint line hangs straight down from the shoulder. (Owner: people.)
import {T,sin,cos,PI,abs,min,max,exp,sqrt,lerp,cl,ss,V,rng,curve,merge,put,ball,strands,mirror,cyl,lathe,rbox} from '../lib/kit.mjs';
import * as L from './people_lib.mjs';

export default ()=>[]; // built through people_customer.mjs
export function hands(X0){const {m,P,at,SKIN,FAB,sides,C,HS,SH,SY,EL,WR,HK,h0,E0}=X0;
 /* ---- arms ---- the joint line hangs straight down from the shoulder */
 {const D0={color:'#8a6c4e',slot:'outfit',mat:'Fabric'},R0=g=>put(g,SH,SY,0),R1=g=>put(g,SH,EL,0),both=(id,bone,g,o)=>{P(id+'R',bone+'R',g,o);P(id+'L',bone+'L',mirror(g),{...o,tint:.96})};
 both('forearm','LowerArm',R1(L.sleeve(.8,curve([[0,.155],[.35,.158],[.8,.105],[.95,.092],[1,.06]]),{up:-.12,fold:.0,nu:10,nv:6})),{...SKIN,slot:'hand',group:'outfit:apron'});
 const h=(g)=>put(g,SH,WR,0);both('hand','Hand',h(L.HAND.palm({k:HK})),{...SKIN,slot:'hand'});both('fingers','Fingers',h(L.HAND.fingers({k:HK})),{...SKIN,slot:'hand'});
 // tells: a sixth finger and joints too long; gloves; the hooked-V mark
 both('fingers_wrong','Fingers',h(L.HAND.fingers({k:HK*1.04,len:1.55,count:6,thin:.92,knob:1.8})),{...SKIN,slot:'hand',tint:.93,group:'fingers:wrong'});
 both('glove_cuff','Hand',h(L.bell(.16,-.1,.15,.135,{drop:0,back:0,nu:12,nv:2})),{color:'#2c2a33',slot:'glove',mat:'Leather',group:'glove:on'});
 P('mark','HandL',mirror(h(merge(L.pipe([[.1,-.02,-.07],[.108,-.16,-.01],[.1,-.03,.045],[.09,.03,.07],[.1,.05,.1]],t=>.014*(1-.5*t),10,4)))),{color:'#7a4b9c',mat:'Neon',group:'mark:on'})}
}
