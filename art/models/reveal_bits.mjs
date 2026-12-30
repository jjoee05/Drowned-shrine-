// THE REVEAL's own small things (Shared/RevealShow): a breast feather, a wood anemone, a road pebble, a curl of ash. One piece each: the show gives them their colour. Owner: choosing and reveal chat.
import {J,surf,limb,tone,twoSided,put,ball,deform,rng,lerp,ss,cl,sin,cos,PI,TAU,abs,max,min,n2,fbm,strands} from './_still.mjs';
export default k=>{const out=[],R=rng(911),M=n=>k.model(n,{height:.3,pack:'reveal'}).bone('Root',null,[0,0,0]);
 {const m=M('reveal_feather'),L=.62,arc=t=>[.035*sin(t*2.4),.10*t*t,-t*L]; // quill at the origin, tip along -Z, curled up at its end, torn in two places
  const vane=s=>surf((u,v)=>{const t=lerp(.10,1,v),[x,y,z]=arc(t),nick=exp1(v,s>0?.55:.72,.016)*.45+exp1(v,s>0?.83:.3,.012)*.3,w=(s>0?.105:.075)*sin(cl(v*1.01+.02)*PI)**.55*(1-.25*v)*(1-nick),e=u*w;return[x+s*e,y+.030*u*u+.006*sin(v*70+u*3)*u,z-e*.75]},5,46);
  function exp1(v,c,w){return Math.exp(-(((v-c)/w)**2))}
  const bar=(x,y,z)=>lerp(.62,1.08,ss(.3,.7,.5+.5*sin(-z/L*22+abs(x)*30)))*lerp(1.08,.86,cl(abs(x)/.1))*(.9+.1*sin(z*330+abs(x)*250));
  const fluff=strands(Array.from({length:26},(_,i)=>{const t=R.r(.04,.2),[x,y,z]=arc(t),s=i%2?1:-1,l=R.r(.03,.09);return{pts:[[x,y,z],[x+s*l*.6,y+R.r(0,.03),z-l*.2],[x+s*l,y+R.r(-.01,.03),z-l*R.r(.2,.8)]],r:.0025,c:R.r(.85,1.1)}}),3,3);
  m.piece('vane','Root',J(twoSided(J(tone(vane(1),bar),tone(vane(-1),bar))),tone(limb(Array.from({length:7},(_,i)=>arc(i/6)),t=>lerp(.008,.002,t),12,5),()=>1.15),fluff),{color:'#d8c8a8',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});out.push(m)}
 {const m=M('reveal_flower'),P=[]; // a wood anemone: six uneven petals, cupped, veined
  for(let j=0;j<6;j++){const a=j/6*TAU+R.r(-.1,.1),l=R.r(.085,.105),w=R.r(.030,.038),lift=R.r(.3,.55);P.push(tone(put(surf((u,v)=>{const x=(u-.5)*2*w*sin(cl(v*.92+.06)*PI)**.7,z=-v*l;return[x,lift*l*v*(1-.35*v)+6*x*x*(1-v)+.002*sin(v*9+u*7),z]},6,8),0,0,0,0,a,0),(x,y,z)=>{const r=Math.hypot(x,z);return lerp(.72,1.05,cl(r/.05))*(.96+.04*sin(Math.atan2(x,z)*60))}))}
  m.piece('petals','Root',twoSided(J(P)),{color:'#f4f2ff',mat:'SmoothPlastic',shape:'Ball',shadow:false,ao:false});out.push(m)}
 for(const q of['a','b']){const m=M('reveal_pebble_'+q),s=q=='a'?3:17; // water-worn, one flat side, a chip, lichen as pale flecks
  m.piece('stone','Root',tone(deform(ball(.13,q=='a'?.075:.095,.10,18,12),(x,y,z)=>{const d=.72+.55*fbm(x*9+s,z*9+y*7,3)+.05*n2(x*60+s,z*60+y*40);return[x*d,Math.max(y*d,-.05),z*d]}),(x,y,z)=>lerp(.55,1.1,fbm(x*16+s,z*16+y*20,3))*(n2(x*42+s,z*42+y*30)>.72?1.35:1)),{color:'#6a665c',mat:'Slate',shape:'Ball',shadow:false});out.push(m)}
 return out}
