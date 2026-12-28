import * as L from './people_lib.mjs';
export default k=>{const c=[0,4.98,0];const mk=(name,H,n,b)=>{const m=k.model(name,{height:5.6});L.bones(m,{hip:2.72,chest:3.05,neck:4.32,head:4.5,sh:[.72,4.08],el:3.22,wr:2.44,th:[.25,2.6],kn:1.42,an:.28});const M=L.head(H);L.face(m,M,c);const at=g=>k.put(g,...c);
 m.piece('skull','Head',at(L.skull(M)),{color:'#e6b896',ao:false});m.piece('jaw','Jaw',at(L.jaw(M)),{color:'#e6b896',ao:false});m.piece('nose','Head',at(L.nose(M,n)),{color:'#e2a083',ao:false});
 for(const[s,q]of[[1,'R'],[-1,'L']]){m.piece('lip'+q,'Mouth'+q,at(L.lip(M,s)),{color:'#c47a66',ao:false});m.piece('brow'+q,'Brow'+q,at(L.brow(M,s,b)),{color:'#7a5636'})}L.eyes(m,M,c);return m};
 return[mk('f_long',{},{},{}),mk('f_round',{w:.45,h:.5,cheek:.14,chin:.03,jaw:.1},{kind:'broad'},{r:.04}),mk('f_square',{sq:.4,jaw:.08,w:.42,brow:.16,mouthW:.28},{kind:'hook'},{r:.04,arch:.03}),mk('f_young',{h:.5,brow:.05,bags:0,lines:0,chin:.04,jaw:.3,eye:{r:.102}},{kind:'snub'},{r:.02,arch:.08})]}
