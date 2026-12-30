// node tools/roll_ui.mjs r5_40 --bg a.jpg [--device touch] [--size WxH] : uishot/render.mjs with uishot/roll_shot.luau. Owner: reveal chat
import fs from 'fs';import {spawnSync} from 'child_process';const d=import.meta.dirname+'/uishot/';fs.writeFileSync(d+'_roll_render.mjs',fs.readFileSync(d+'render.mjs','utf8').replaceAll('tools/uishot/shot','tools/uishot/roll_shot'));
const q=spawnSync('node',[d+'_roll_render.mjs',...process.argv.slice(2)],{stdio:'inherit'});fs.unlinkSync(d+'_roll_render.mjs');process.exit(q.status);
