"""Score engine: melodies as text, chords as symbols, players who are nearly on the beat."""
import re
from dsp import *
import dsp
def loud(x): return hp(shelf(x, 1500, 4.0), 90, 1)  # roughly how loud an ear says it is
DYN = dict(ppp=.22, pp=.32, p=.43, mp=.55, mf=.67, f=.8, ff=.92, fff=1.05)
STR = {'celesta': celesta, 'musicbox': musicbox, 'glock': glock, 'harp': harp, 'lute': lute, 'pizz': pizz, 'piano': piano}
def mel(txt, start=0., tr=0, unit=1.):
    """'(mp) A4 D5:2 (<) E5. - | (f) F5:3 ,'   :n beats, '.' short, '>' accent, '-' rest, ',' breath, (dyn) level, (<) glide to the next level. -> [(beat, dur, midi, vel, art, phrase)]"""
    b = start; v = .6; out = []; marks = []; ph = 0
    for tk in txt.replace('|', ' ').split():
        if tk == ',': ph += 1; continue
        if tk[0] == '(':
            k = tk[1:-1]
            if k == '<': marks.append((b, None))
            else: marks.append((b, DYN[k]))
            continue
        m = re.match(r'^([A-G][#b]*-?\d|-)([.>]?)(?::([\d.]+))?([.>]?)$', tk); assert m, tk
        d = float(m[3] or 1) * unit
        if m[1] == '-': ph += 1
        else: out.append([b, d, midi(m[1]) + tr, 0, m[2] or m[4], ph])
        b += d
    lev = [(x, y) for x, y in marks if y is not None] or [(start, .6)]
    for n in out:
        i = max([k for k, (x, _) in enumerate(marks) if x <= n[0] + 1e-6], default=-1)
        if i < 0: n[3] = lev[0][1]; continue
        if marks[i][1] is not None: n[3] = marks[i][1]
        else:
            a = marks[i - 1] if i else (start, .6); z = marks[i + 1] if i + 1 < len(marks) else (b, a[1])
            n[3] = a[1] + (z[1] - a[1]) * (n[0] - marks[i][0]) / max(z[0] - marks[i][0], .1)
    return [tuple(n) for n in out]
Q = {'': [0, 4, 7], 'm': [0, 3, 7], '7': [0, 4, 7, 10], 'maj7': [0, 4, 7, 11], 'm7': [0, 3, 7, 10], 'dim': [0, 3, 6], 'dim7': [0, 3, 6, 9], 'm7b5': [0, 3, 6, 10], '6': [0, 4, 7, 9], 'm6': [0, 3, 7, 9], 'sus4': [0, 5, 7], 'sus2': [0, 2, 7], '7sus4': [0, 5, 7, 10], 'aug': [0, 4, 8], 'add9': [0, 2, 4, 7], 'madd9': [0, 2, 3, 7], '9': [0, 2, 4, 10], '7b9': [1, 4, 7, 10], '5': [0, 7], 'maj9': [2, 4, 7, 11], 'm9': [2, 3, 7, 10], '7#11': [0, 4, 6, 10]}
def ch(s):
    m = re.match(r'^([A-G][#b]?)([^/]*)(?:/([A-G][#b]?))?$', s); r = midi(m[1] + '0') % 12; return r, [(r + i) % 12 for i in Q[m[2]]], (midi(m[3] + '0') % 12 if m[3] else r)
def chords(txt, beats, start=0.):
    """'Dm Gm C7:2 F:1' -> [(beat, dur, root, pcs, bass)]"""
    r = []; b = start
    for tk in txt.replace('|', ' ').split():
        c, _, d = tk.partition(':'); d = float(d) if d else beats; r.append((b, d, *ch(c))); b += d
    return r
def voicing(pcs, n, center, prev=None):
    best = None; cand = [m for m in range(int(center) - 11, int(center) + 12) if m % 12 in pcs]
    if len(cand) < n: n = len(cand)
    from itertools import combinations
    for c in combinations(cand, n):
        gaps = [b - a for a, b in zip(c, c[1:])]
        if min(gaps, default=3) < 2 or c[-1] - c[0] > 17: continue
        miss = len(set(pcs) - {x % 12 for x in c}); s = miss * 6 + abs(sum(c) / n - center) * .8
        if prev: s += sum(min(abs(x - y) for y in prev) for x in c) * 1.1 + (2 if c[-1] == prev[-1] else 0) * -.3
        if best is None or s < best[0]: best = (s, c)
    return list(best[1])
def near(pc, c): return min((m for m in range(int(c) - 7, int(c) + 7) if m % 12 == pc), key=lambda m: abs(m - c))
def pad(cs, n=4, center=60, v=.5, over=.12):
    out = []; prev = None
    for b, d, r, p, bs in cs:
        prev = voicing(p, n, center, prev); out += [(b, d + over, m, v, '~', 0) for m in prev]
    return out
def bassline(cs, center=41, v=.65, d=None): return [(b, d or dd * .95, near(bs, center), v, '', 0) for b, dd, r, p, bs in cs]
def oompah(cs, beats=3, bc=41, cc=60, n=3, v=.55, alt=True):
    """bass on one, chord on the others -> (bass notes, chord notes)"""
    B_, C_ = [], []; prev = None; i = 0
    for b, d, r, p, bs in cs:
        prev = voicing(p, n, cc, prev); k = 0
        while k * beats < d - .01:
            x = b + k * beats; root = near(bs, bc); fifth = near(p[2] if len(p) > 2 else p[-1], bc - 1); B_.append((x, .9, root if not (alt and k % 2) else fifth, v * 1.15, '', 0))
            for q in range(1, beats):
                for m in prev: C_.append((x + q, .5, m, v * (.8 if q == 1 else .68), '', 0))
            k += 1; i += 1
    return B_, C_
def arp(cs, pat, step=.5, n=4, center=62, v=.5, d=1.2, bass=None):
    out = []; prev = None
    for b, dd, r, p, bs in cs:
        prev = voicing(p, n, center, prev); vs = list(prev)
        if bass: vs = [near(bs, bass)] + vs
        k = 0
        while k * step < dd - .01:
            i = pat[k % len(pat)]
            if i is not None: o, i = divmod(i, len(vs)); out.append((b + k * step, d, vs[i] + 12 * o, v * (1.12 if k % len(pat) == 0 else .92), '', 0))
            k += 1
    return out
class Song:
    def __init__(s, name, bpm, beats, bars, room_=dict(t60=1.6), human=.008, tempo=None):
        seed(name); s.air = 4.5; s.name = name; s.beats = beats; s.total = beats * bars; s.human = human; s.tracks = []; s.ir = room(**room_)
        # tempo map: tempo = [(beat, factor)...] linear between points; integrate on a fine grid
        g = np.linspace(0, s.total + 32, int((s.total + 32) * 16) + 1); f = np.interp(g, [x for x, _ in tempo], [y for _, y in tempo]) if tempo else np.ones(len(g))
        sp = 60 / (bpm * f); s._g = g; s._t = np.concatenate([[0], np.cumsum((sp[1:] + sp[:-1]) / 2 * np.diff(g))]); s.len = s.sec(s.total); s.n = int(round(s.len * SR)); s.buf = np.zeros((s.n + 9 * SR, 2)); s.send = np.zeros_like(s.buf)
    def sec(s, b): return float(np.interp(b, s._g, s._t))
    def _put(s, y, t, p, gain, wetg, spread=0):
        i = int(max(0, t) * SR); y = y[:len(s.buf) - i]; st = pan(y, float(np.clip(p, -1, 1))) if y.ndim == 1 else y; s.buf[i:i + len(y)] += st * gain; s.send[i:i + len(y)] += st * gain * wetg
    def play(s, inst, notes, g=0., p=0., rev=.3, spread=0., late=0., **kw):
        """g dB, p pan, rev = reverb send"""
        G = db(g); drum = inst in ('tick', 'shaker', 'tamb', 'triangle', 'snare', 'cym', 'bigdrum')
        if inst in SPEC:
            phr = {}
            for n in notes: phr.setdefault(n[5], []).append(n)
            for _, ns in sorted(phr.items()):
                q = []
                off = rng.normal(0, s.human * .5) + late
                for i, (b, d, m, v, a, _p) in enumerate(ns):
                    acc = 1 + (.07 if (b % s.beats) < .01 else -.03 if (b % 1) > .01 else 0) + (.18 if a == '>' else 0); arc = 1 + .10 * np.sin(np.pi * (i + .5) / len(ns)); t = s.sec(b) + off + rng.normal(0, s.human * .45); q.append([t, s.sec(b + d) + off - t, m, min(1.15, v * acc * arc), a])
                for x, y in zip(q, q[1:]): 
                    if abs(x[0] + x[1] - y[0]) < .05: x[1] = y[0] - x[0]
                t0, y = lead([tuple(x) for x in q], inst, **kw); mv = sum(x[3] * x[1] for x in q) / sum(x[1] for x in q); act = y[np.abs(y) > np.abs(y).max() * .05]; y = y * (.1 * mv ** 1.15 / (np.sqrt(np.mean(loud(act) ** 2)) + 1e-9)); s._put(y, t0, p, G, rev)
            return
        cache = {}
        for b, d, m, v, a, _p in notes:
            acc = 1 + (.09 if (b % s.beats) < .01 else -.05 if (b % 1) > .01 else 0) + (.22 if a == '>' else 0); vv = float(np.clip(v * acc * rng.normal(1, .05), .05, 1.15)); t = s.sec(b) + rng.normal(0, s.human) + late; dd = max(.05, s.sec(b + d) - s.sec(b)) * (.45 if a == '.' else 1)
            if inst in STR: y = STR[inst](m, dd, vv); ref = np.sqrt(np.mean(loud(y[:int(.3 * SR)]) ** 2)) + 1e-9; y = y * (.12 * vv ** 1.1 / ref)
            elif inst == 'timp': y = timp(m, dd, vv)
            elif inst == 'choir': y = choir(m, dd, vv, **kw); y *= (.055 if a == '~' else .1) * vv ** 1.1 / (np.sqrt(np.mean(loud(y) ** 2)) + 1e-9)
            elif inst == 'bell': y = bellm(hz(m), 6, vv)
            elif drum: y = getattr(dsp, inst)(dd, vv, **kw)
            else: y = strings(m, dd, vv, **kw); y *= (.05 if a == '~' else .09) * vv ** 1.1 / (np.sqrt(np.mean(loud(y[:int(max(.1, min(dd, 1.5)) * SR)]) ** 2)) + 1e-9)
            s._put(y, t, p + rng.uniform(-spread, spread) if drum else p + spread * np.clip((m - 62) / 20, -1, 1), G, rev)
    def hits(s, inst, beats, v=.6, **kw): s.play(inst, [(b, .5, kw.pop('m', 60) if 'm' in kw else 60, v * (w if (w := 1) else 1), '', 0) for b in beats], **kw)
    def render(s, target=-16., wetg=.55, tone=None):
        x = s.buf + wet(s.send, s.ir)[:len(s.buf)] * wetg
        if tone: x = tone(x)
        y = x[:s.n].copy(); tail = x[s.n:]; k = min(len(tail), s.n); y[:k] += tail[:k]  # the end rings over the beginning: a loop without a seam
        z = np.concatenate([y[-SR:], y, y[:SR]]); z = shelf(peak(z, 260, -1.5, .8), 3000, s.air); z = master(z, target); return z[SR:SR + s.n]
