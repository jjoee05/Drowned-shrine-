// OLD MODELS IN PHOTOGRAPHS (old PM chat; THE BAR, talk/07_THE_BAR.md). art/dress.json names a model and, for a piece id or for every piece of a material ("mat:Wood"), the photo sheet it wears:
//   "well": { "stone": ["lichen", 4, "#d6d1c6"], "mat:Wood": ["beam", 4] }        [sheet, studs to one picture, tint (left out = worked out from the piece's old colour), grain "x"|"y"|"z" (left out = along the piece)]
// art/build.mjs runs this over every model after its file has made it, so no model file changes. A piece that already has a sheet is left alone. The shape is not changed: this is a surface, not a scan.
import fs from 'fs';import path from 'path';import {photo} from '../models/_real.mjs';
const RULES=JSON.parse(fs.readFileSync(path.resolve(import.meta.dirname,'../dress.json'),'utf8'));
const hex=c=>'#'+c.map(v=>Math.round(Math.min(1,Math.max(0,v))*255).toString(16).padStart(2,'0')).join('');
const auto=color=>{const c=[1,3,5].map(i=>parseInt(color.slice(i,i+2),16)/255),mx=Math.max(...c,.01),L=c[0]*.3+c[1]*.59+c[2]*.11,k=Math.min(1,Math.max(.62,.55+L*1.2));return hex(c.map(v=>(v/mx*.55+.45)*k))};
const hash=s=>{let h=7;for(const ch of s)h=(h*31+ch.charCodeAt(0))%9973;return h/9973};
export function dress(m){const r=RULES[m.name];if(!r)return 0;let n=0;
 for(const p of m.pieces){if(p.skin)continue;const q=r[p.id]||r['mat:'+p.mat];if(!q)continue;const[skin,tile=4,tint,grain]=q;let g=grain||null;
  if(!g&&skin!='canvas'&&skin!='jute'){const s=p.size;g=s[1]>s[0]*1.6&&s[1]>s[2]*1.6?'y':null}             // a post stands: its grain runs up it
  p.geo=photo(p.geo,skin,tile,{grain:g,shift:hash(m.name+p.id)});p.skin=skin;p.color=tint||auto(p.color);n++}
 return n}
