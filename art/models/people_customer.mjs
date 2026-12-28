// The townsfolk. One modular model: hundreds of distinct people come out of its Look groups (see src/shared/Looks.luau).
// Raw groups: body, outfit, cloak, head, nose, hair, beard, brow, hat, extra, trade (a Covers id: see people_trade.mjs). Derived groups (filled by Looks.finish or, failing that, by the
// Anim module): fit = outfit_slim|outfit_stout, hairtop = hair style when bare-headed, held, and the tells (fingers, glove, mark, puff, prints, moth, eyes).
import {put} from '../lib/kit.mjs';
import * as L from './people_lib.mjs';
import {HEADS,head} from './people_head.mjs';
import {hands} from './people_hands.mjs';
import {outfits} from './people_outfits.mjs';
import {props} from './people_trade.mjs';
const HS=1.13,C=[0,4.99,0],SH=.62,SY=3.95,EL=3.12,WR=2.36,HK=1.08;
export default function(k){
 const m=k.model('customer',{height:5.6,pack:'people'});
 L.bones(m,{hip:2.72,chest:3.05,neck:4.24,head:4.46,sh:[SH,SY],el:EL,wr:WR,th:[.25,2.62],kn:1.45,an:.3,hk:HK});
 const h0=L.head(HEADS.long);L.face(m,h0,C,HS);const at=g=>put(g,...C,0,0,0,HS),JH=(n,p,x,y,z)=>m.bone(n,p,[x*HS,C[1]+y*HS,C[2]+z*HS]),J=(n,p,x,y,z)=>m.bone(n,p,[x,y,z]);
 JH('Beard1','Jaw',0,-.36,-.3);JH('Beard2','Beard1',0,-.72,-.46);JH('HairB','Head',0,-.05,.25);JH('HatTip','Hat',.03,.95,.12);
 J('SkirtFL','Hips',-.2,2.95,-.3);J('SkirtFR','Hips',.2,2.95,-.3);J('SkirtB','Hips',0,2.95,.3);
 J('CloakFL','Chest',-.4,4.15,-.15);J('CloakFR','Chest',.4,4.15,-.15);J('CloakBL','Chest',-.3,4.15,.25);J('CloakBR','Chest',.3,4.15,.25);
 J('Satchel','Hips',-.55,2.9,0);J('Moth1','Chest',.35,3.7,.6);J('Moth2','CloakBL',-.35,3.1,.7);J('Moth3','CloakBR',.3,2.2,.8);J('Puff1','Root',0,4.7,-.4);J('Puff2','Root',0,4.7,-.4);J('Puff3','Root',0,4.7,-.4);
 for(let i=1;i<=4;i++)J('Print'+i,'Root',0,0,0);
 const P=(id,bone,g,o)=>m.piece(id,bone,g,{ao:false,...o}),SKIN={color:'#e6b896',slot:'skin'},FAB=(slot,color,x)=>({slot,color,mat:'Fabric',...x}),sides=[[1,'R'],[-1,'L']];
 const X0={m,P,at,SKIN,FAB,sides,C,HS,SH,SY,EL,WR,HK,h0,E0:h0};head(X0);outfits(X0);hands(X0);props(X0);
 return m}
