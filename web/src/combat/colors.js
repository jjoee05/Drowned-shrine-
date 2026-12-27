// All combat colours come from the shared art kit. Accepts a class name ('stormbinder'), 'enemy', a palette name ('safe'), a THREE.Color or a hex number.
import { MAGIC, PALETTE } from '../core/art.js';
export const tint = (v, part = 'edge') => (typeof v === 'string' ? MAGIC[v]?.[part] || PALETTE[v] || v : v);
export { MAGIC, PALETTE };
