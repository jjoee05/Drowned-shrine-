import * as THREE from 'three';
const sat = (v) => Math.min(1, Math.max(0, v));
// Small shifts round a palette colour (ART.md allows a little either way). wash mixes toward another palette colour.
const HSL = { h: 0, s: 0, l: 0 };
export const shade = (c, { l = 0, h = 0, s = 0, wash = null, by = 0 } = {}) => { const o = new THREE.Color().copy(c); if (wash) o.lerp(wash, by); o.getHSL(HSL, THREE.SRGBColorSpace); return o.setHSL(HSL.h + h, sat(HSL.s + s), Math.min(0.9, Math.max(0.17, HSL.l + l)), THREE.SRGBColorSpace); }; // in display space, never pure black
