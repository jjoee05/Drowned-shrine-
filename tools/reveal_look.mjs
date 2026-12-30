// node tools/reveal_look.mjs [walk_film's own options] : draws build/film/walk.json as walk_film.mjs does, and knows the small things of the reveal. Owner: choosing and reveal chat
import fs from 'fs';import {spawnSync} from 'child_process';
const N=['reveal_feather','reveal_flower','reveal_pebble_a','reveal_pebble_b'],d=import.meta.dirname;let s=fs.readFileSync(d+'/walk_film.mjs','utf8');
const r=(a,b)=>{if(!s.includes(a))throw Error('walk_film.mjs has changed: '+a);s=s.replace(a,()=>b)};
r("'core_whisker','core_scale'])mv","'core_whisker','core_scale',"+N.map(n=>`'${n}'`)+"])mv");r('craft_wing:ggh(D.mv.craft_wing.pieces[0],1)}','craft_wing:ggh(D.mv.craft_wing.pieces[0],1),'+N.map(n=>`${n}:ggh(D.mv.${n}.pieces[0],1)`)+'}');
r("new T.MeshStandardMaterial({color:col,","new T.MeshStandardMaterial({vertexColors:k=='model',color:col,");
const t=d+'/_reveal_tmp.mjs';fs.writeFileSync(t,s);const q=spawnSync('node',[t,...process.argv.slice(2)],{stdio:'inherit'});fs.unlinkSync(t);process.exit(q.status);
