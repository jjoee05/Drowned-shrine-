export const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
export const wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
export const turn = (from, to, max) => from + clamp(wrap(to - from), -max, max);
export const yawTo = (a, b) => Math.atan2(b.x - a.x, b.z - a.z);
export const flat = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
