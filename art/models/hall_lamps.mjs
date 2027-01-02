// THE LAMPS OF THE THIRTEEN SHIELDS (owner: front). hall_shield_lamp: a small brass oil lamp on an iron bracket; origin where it is bolted to the wall, -Z into the room. Flame and glass are pieces of their own (client/HallShields lights them).
import {T,rng,cos,sin,PI,put,lathe,tube,ball,cyl,model} from '../lib/kit.mjs';import {Set0} from '../lib/lanegoods.mjs';
export default ()=>{const s=new Set0(13),m=model('hall_shield_lamp',{height:1.2,pack:'hall'}).bone('Root',null,[0,0,0]),z=-.42;
 s.g('iron',put(cyl(.13,.13,.05,10),0,0,-.025,PI/2),tube([[0,.02,-.04],[0,-.12,-.2],[0,-.14,-.34],[0,-.06,z]],.028,12,5));
 s.g('brass',put(lathe([[0,0],[.1,.01],[.16,.05],[.19,.12],[.17,.19],[.09,.24],[.08,.28],[.105,.3],[.105,.33],[.05,.34],[0,.34]],14),0,-.06,z),put(tube([[.1,.02,0],[.24,.06,0],[.25,.18,0],[.15,.2,0]],.018,10,5),0,-.02,z));
 s.g('glass0:#e8d2a4',put(lathe([[.085,0],[.12,.09],[.115,.17],[.07,.3],[.062,.44]],12),0,.27,z));s.g('flame',put(lathe([[0,0],[.028,.03],[.034,.07],[.02,.13],[0,.2]],8),0,.3,z));
 return s.build(m)};
