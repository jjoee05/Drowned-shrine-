import * as THREE from 'three';
import { MOODS } from '../../core/art.js';
import { noiseTexture } from '../gpu.js';
import { KIND_LIST, paint } from './paint.js';
import { moonLayer } from './moon.js';
import { cloudLayer, scatterLayer } from './clouds.js';
import { lightLayer } from './light.js';
import { createMoods } from '../moods.js';
import { createSky } from '../sky.js';
const renderer = new THREE.WebGLRenderer({ canvas: document.getElementById('c') }), noise = noiseTexture(), BIG = ['stone', 'ground', 'moss', 'wood', 'bark', 'earth'], D = Math.PI / 180;
const dir = (n) => { const m = MOODS[n], h = m.sunHeight * D, t = m.sunTurn * D; return new THREE.Vector3(Math.sin(t) * Math.cos(h), Math.sin(h), Math.cos(t) * Math.cos(h)); }, COVER = { day: 0.05, dusk: 0.1, night: -0.01, boss: 0.03 };
const jobs = {}; for (const k of KIND_LIST) { const n = BIG.includes(k) ? 1024 : 512; let r; for (const s of [0, 1]) jobs[k + (s ? '-b' : '-a')] = [n, n, () => (r ||= paint(renderer, k, n))[s]]; }
for (const [n, l] of [['moon', 0], ['moon-whole', 1], ['moon-pieces', -1]]) jobs[n] = [768, 768, () => moonLayer(renderer, noise, l, 768)];
for (const n in COVER) jobs['cloud-' + n] = [2048, 512, () => cloudLayer(renderer, noise, dir(n), COVER[n], 2048, 512)];
for (const [n, h] of [['day', 1.5], ['dusk', 2.1]]) jobs['air-' + n] = [192, 96, () => scatterLayer(renderer, dir(n), h, 192, 96)];
const moods = createMoods(), sky = createSky(renderer, moods, noise, false); for (const n of ['day', 'dusk', 'night', 'cave', 'boss', 'raid']) jobs['light-' + n] = [768, 1024, () => lightLayer(renderer, sky, moods, n)]; // after the skies: needs their saved pictures
window.jobs = Object.keys(jobs); window.bake = (n) => { const [w, h, f] = jobs[n], d = f(); let s = ''; for (let i = 0; i < d.length; i += 32768) s += String.fromCharCode(...d.subarray(i, i + 32768)); return [w, h, btoa(s)]; }; window.__ready = true;
