"""Synthesis toolkit: everything here is numpy/scipy maths, no samples. Instruments return mono float arrays."""
import os, ctypes, subprocess, zlib
import numpy as np
from scipy import signal
SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
_so = '/tmp/crooked_ks.so'
if not os.path.exists(_so) or os.path.getmtime(_so) < os.path.getmtime(HERE + '/ks.c'):
    subprocess.check_call(['gcc', '-O3', '-shared', '-fPIC', HERE + '/ks.c', '-o', _so, '-lm'])
_ks = ctypes.CDLL(_so)
_ks.pluck.argtypes = [ctypes.c_void_p, ctypes.c_int] + [ctypes.c_double] * 6 + [ctypes.c_uint, ctypes.c_double]
np.seterr(over='ignore')
_ks.smoothgain.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_double]
rng = np.random.default_rng(312)
def seed(s): 
    global rng
    rng = np.random.default_rng(zlib.crc32(str(s).encode()))
    return rng
def R(a=0., b=1.): return a + (b - a) * rng.random()
def T(d): return np.arange(int(d * SR)) / SR
def noise(n): return rng.standard_normal(int(n))
def db(x): return 10 ** (x / 20)
def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
NN = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def midi(s):
    m = NN[s[0]]; i = 1
    while s[i] in '#b': m += 1 if s[i] == '#' else -1; i += 1
    return m + 12 * (int(s[i:]) + 1)
# ---------- filters
def _sos(kind, f, order): 
    f = np.clip(np.array(f, float) / (SR / 2), 1e-5, .999)
    return signal.butter(order, f, kind, output='sos')
def lp(x, f, o=2): return signal.sosfilt(_sos('low', f, o), x, axis=0)
def hp(x, f, o=2): return signal.sosfilt(_sos('high', f, o), x, axis=0)
def bp(x, lo, hi, o=2): return signal.sosfilt(_sos('band', [lo, hi], o), x, axis=0)
def peak(x, f, g, q=1.0):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    return signal.lfilter(np.array([1 + al * A, -2 * c, 1 - al * A]) / (1 + al / A), np.array([1 + al / A, -2 * c, 1 - al / A]) / (1 + al / A), x, axis=0)
def reson(x, f, bw):
    r = np.exp(-np.pi * bw / SR); return signal.lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * f / SR), r * r], x)
def shelf(x, f, g, high=True):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; c = np.cos(w); al = np.sin(w) / 2 * np.sqrt(2); s = 2 * np.sqrt(A) * al
    k = 1 if high else -1
    b = [A * ((A + 1) + k * (A - 1) * c + s), -2 * k * A * ((A - 1) + k * (A + 1) * c), A * ((A + 1) + k * (A - 1) * c - s)]
    a = [(A + 1) - k * (A - 1) * c + s, 2 * k * ((A - 1) - k * (A + 1) * c), (A + 1) - k * (A - 1) * c - s]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x, axis=0)
def sweepf(x, fc, q=.7, mode='low', block=256):
    """time-varying state variable filter; fc = array (len x) or function of time"""
    n = len(x); f = fc if np.ndim(fc) else np.full(n, fc)
    out = np.zeros(n); zi = np.zeros((1, 2))
    for i in range(0, n, block):
        w = 2 * np.pi * min(max(f[min(i, len(f) - 1)], 20), SR * .45) / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
        b = {'low': [(1 - c) / 2, 1 - c, (1 - c) / 2], 'high': [(1 + c) / 2, -(1 + c), (1 + c) / 2], 'band': [al, 0, -al]}[mode]
        sos = np.array([[*b, 1 + al, -2 * c, 1 - al]]) / (1 + al)
        out[i:i + block], zi = signal.sosfilt(sos, x[i:i + block], zi=zi)
    return out
def conv(x, ir): return signal.oaconvolve(x, ir)[:len(x) + len(ir) - 1]
def fade(x, a=.002, r=.01):
    x = x.copy(); na, nr = max(1, int(a * SR)), max(1, int(r * SR)); w = np.linspace(0, 1, na) ** 2 * (3 - 2 * np.linspace(0, 1, na)); v = np.linspace(1, 0, nr); v = v * v * (3 - 2 * v)
    if x.ndim > 1: w, v = w[:, None], v[:, None]
    na, nr = min(na, len(x)), min(nr, len(x)); x[:na] *= w[:na]; x[-nr:] *= v[-nr:]; return x
def norm(x, p=.9): m = np.max(np.abs(x)) if len(x) else 0; return x * (p / m) if m > 0 else x
def mix(*parts):
    n = max(len(p) + int(o * SR) for o, p in parts); st = any(p.ndim > 1 for _, p in parts)
    out = np.zeros((n, 2) if st else n)
    for o, p in parts:
        i = int(o * SR); out[i:i + len(p)] += (p[:, None] if st and p.ndim == 1 else p)
    return out
def ex(t, d): return np.exp(-t / d)
def smooth(n, rate, lo=-1, hi=1):
    """slow random curve"""
    k = max(4, int(n / SR * rate) + 4); y = rng.uniform(lo, hi, k); x = np.linspace(0, k - 1.001, n); i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    return y[i] * (1 - f) + y[np.minimum(i + 1, k - 1)] * f
# ---------- bodies and rooms
def body(kind):
    g = np.random.default_rng(zlib.crc32(kind.encode()))
    P = dict(violin=(np.array([278, 460, 545, 700, 1000, 1250, 2300, 2700, 3200]), 90, 5200, .05), viola=(np.array([220, 370, 440, 600, 850, 1800, 2300]), 80, 4200, .055), cello=(np.array([98, 175, 220, 300, 420, 700, 1100, 1600, 2100]), 70, 3000, .07),
             bass=(np.array([98, 135, 175, 230, 330, 600, 900]), 60, 1700, .09), harp=(np.array([140, 200, 330, 500, 900, 1500]), 80, 5000, .09), box=(np.array([190, 410, 720, 1300]), 120, 6000, .05))[kind]
    t = T(.35); ir = np.zeros(len(t)); ir[0] = 1.0
    fs = np.concatenate([P[0], np.exp(g.uniform(np.log(P[1] * 2), np.log(P[2]), 46))])
    for i, f in enumerate(fs):
        a = (.055 if i < len(P[0]) else .02 * g.uniform(.4, 1)); d = P[3] * (300 / max(f, 120)) ** .5 * g.uniform(.6, 1.2)
        ir += a * np.exp(-t / d) * np.sin(2 * np.pi * f * t + g.uniform(0, 6.28))
    return ir
_b = {}
def B(kind):
    if kind not in _b: _b[kind] = body(kind)
    return _b[kind]
def room(t60=1.6, pre=.018, bright=6500, early=.5, size=1.0, sd=1):
    """stereo impulse response: scattered early reflections + dense tail whose highs die first"""
    g = np.random.default_rng(sd); n = int((t60 * 1.15 + pre) * SR); ir = np.zeros((n, 2))
    for c in range(2):
        for k in range(26):
            d = pre + (k + g.random()) ** 1.25 * .0031 * size; i = int(d * SR)
            if i < n: ir[i, c] += early * g.choice([-1, 1]) * np.exp(-d * 9 / size) * g.uniform(.4, 1)
        t = np.arange(n) / SR; tail = np.zeros(n); w = g.standard_normal(n)
        for lo, hi, m in ((60, 250, 1.12), (250, 1000, 1.0), (1000, 3000, .82), (3000, min(bright, 15000), .52)):
            tail += bp(w, lo, hi, 2) * np.exp(-6.9 * t / (t60 * m))
        on = np.clip((t - pre) / (.03 * size), 0, 1) ** .7
        ir[:, c] += tail * on * .11
    ir = hp(ir, 90); ir[:, 0] = lp(ir[:, 0], bright, 1); ir[:, 1] = lp(ir[:, 1], bright, 1)
    return ir / np.sqrt(np.sum(ir ** 2) / 2)
def wet(x, ir):
    if x.ndim == 1: x = np.stack([x, x], 1)
    return np.stack([conv(x[:, c], ir[:, c]) for c in range(2)], 1)
def pan(x, p):
    """p -1..1: level + tiny delay between the ears"""
    a = (p + 1) * np.pi / 4; d = int(abs(p) * .00045 * SR); l, r = x * np.cos(a) * 1.3, x * np.sin(a) * 1.3
    if d:
        if p > 0: l = np.concatenate([np.zeros(d), l[:-d]])
        else: r = np.concatenate([np.zeros(d), r[:-d]])
    return np.stack([l, r], 1)
# ---------- struck and plucked
def modal(f, dur, ratios, amps, decays, vel=.8, att=.0008, jitter=.0008):
    t = T(dur); y = np.zeros(len(t))
    for r, a, d in zip(ratios, amps, decays):
        fr = f * r * (1 + rng.uniform(-jitter, jitter))
        if fr < SR * .45: y += a * (vel ** (.5 + .25 * r ** .5)) * np.exp(-t / d) * np.sin(2 * np.pi * fr * t + rng.uniform(0, .4))
    k = int(att * SR) + 2; y[:k] *= np.linspace(0, 1, k); return y
def celesta(m, d, v):
    f = hz(m); s = (72 / max(m, 48)) ** 1.5; L = 2.6 * s
    y = modal(f, L + .2, [1, 2.001, 3.0, 4.03, 6.7, 10.2], [1, .10, .30, .09, .05, .02], [.95 * s, .5 * s, .28 * s, .16 * s, .07, .03], v)
    th = bp(noise(.03 * SR), 700, 3200) * ex(T(.03), .005) * .10 * v; y[:len(th)] += th
    n = int(min(L, d + .9) * SR); return fade(y[:n], .0005, .25) * .55 * v ** .6
def musicbox(m, d, v):
    f = hz(m); y = modal(f, 2.2, [1, 2.0, 5.4, 8.93], [1, .16, .16, .05], [.75, .35, .1, .04], v); pk = hp(noise(400), 3000) * ex(T(400 / SR), .0015) * .16; y[:len(pk)] += pk
    return fade(y, .0003, .3) * .5 * v ** .6
def glock(m, d, v):
    f = hz(m); return fade(modal(f, 2.8, [1, 2.756, 5.404, 8.93], [1, .35, .18, .07], [1.3, .5, .2, .07], v), .0003, .3) * .38 * v ** .5
def bellm(f, dur=6, v=1, ton=(.5, 1, 1.19, 1.5, 2, 2.51, 2.66, 3.01, 4.1, 5.4, 6.8), size=1.):
    a = [.55, .8, .6, .28, 1, .35, .22, .3, .2, .12, .08]; d = [2.8, 1.9, 1.5, 1.1, 1.1, .7, .6, .5, .32, .2, .12]
    y = modal(f, dur, ton, a, [q * size for q in d], v, .001, .0015)
    y += modal(f * 1.0035, dur, ton[:5], [q * .5 for q in a[:5]], [q * size for q in d[:5]], v)
    return fade(y, .0005, .5) * .28
def pluck(m, dur, v, decay=2.5, bright=.55, pos=.22, stiff=0., soft=.6, bod='harp', ring=None):
    f = hz(m); n = int((dur if ring is None else ring) * SR) + 200; o = np.zeros(n)
    _ks.pluck(o.ctypes.data, n, f, SR, decay, bright, pos, stiff, int(rng.integers(1 << 30)), soft * (.55 + .45 * v))
    o = conv(o, B(bod))[:n]; return o * v
def harp(m, d, v): 
    dc = 3.4 * (60 / max(m, 36)) ** 1.1; return fade(pluck(m, 0, v, dc, .5, .32, 0, .35, 'harp', min(3.6, d + 2.2)), .0008, .5) * .5
def lute(m, d, v): return fade(pluck(m, 0, v, 1.3, .62, .14, 0, .7, 'box', min(2.2, d + .8)), .0005, .3) * .42
def pizz(m, d, v, bod=None):
    bod = bod or ('violin' if m >= 62 else 'viola' if m >= 53 else 'cello' if m >= 40 else 'bass'); L = .75 if m > 55 else 1.15; y = np.zeros(int((L + .03) * SR))
    for k in range(3 if m > 45 else 2):
        o = int(R(0, .011) * SR); q = pluck(m + R(-.06, .06), 0, v * R(.8, 1), .55 if m > 60 else .85, .28, .3 + R(-.05, .05), 0, .22 + .2 * v, bod, L); q = q[:len(y) - o]; y[o:o + len(q)] += q
    th = bp(noise(.02 * SR), 150, 900) * ex(T(.02), .004) * .25 * v; y[:len(th)] += th
    return fade(y, .001, .2) * .36
def piano(m, d, v, felt=True):
    f = hz(m); L = min(6, d + 1.4); t = T(L); y = np.zeros(len(t)); Bn = 7e-5 * 2 ** ((m - 48) / 9); N = min(28, int(9000 / f)); base = 5.5 * 2 ** (-(m - 48) / 17); br = (.42 if felt else .75) + .45 * v
    for n in range(1, N + 1):
        fn = f * n * np.sqrt(1 + Bn * n * n); a = np.sin(np.pi * n * .12) / n ** .6 * np.exp(-n * f / (2600 * br)); dn = base / (1 + .22 * n)
        for s in (-1, 1): y += a * .5 * np.sin(2 * np.pi * fn * (1 + s * .00022 * (1 + .3 * R())) * t + rng.uniform(0, .5)) * (.72 * np.exp(-t / (dn * .35)) + .28 * np.exp(-t / dn))
    th = lp(noise(.05 * SR), 420) * ex(T(.05), .012) * .55 * v; y[:len(th)] += th
    rel = np.where(t < d, 1, np.exp(-(t - d) / .13)); y *= rel; y[:60] *= np.linspace(0, 1, 60); return conv(y, B('harp'))[:len(y)] * .24 * v ** .8
# ---------- sustained: one phrase = one breath / bow, notes joined with glides
SPEC = {}
def _curve(notes, n, c=64):
    return None
def lead(notes, kind, expr=1.0):
    """notes = [(t, dur, midi, vel, art)] contiguous-ish; returns (t0, audio)"""
    S = SPEC[kind]; t0 = notes[0][0]; rel = S.get('rel', .12); end = max(a[0] + a[1] for a in notes) + rel + .05; C = 48; n = int((end - t0) * SR); nc = n // C + 2; tc = np.arange(nc) * C / SR
    lf = np.zeros(nc); amp = np.zeros(nc); vibd = np.zeros(nc); att = S['att']; gl = S.get('glide', .045); prev = None; nz = np.zeros(nc)
    for i, (t, d, m, v, art) in enumerate(notes):
        a = t - t0; nxt = notes[i + 1] if i + 1 < len(notes) else None; on = a; slur = prev is not None and (t - prev[0] - prev[1]) < .03 and art != '.' and art != '>'
        idx = tc >= on - (gl * .5 if slur else 0); lf[idx] = m
        if slur:
            w = np.clip((tc - (on - gl * .5)) / gl, 0, 1); w = w * w * (3 - 2 * w); k = (tc >= on - gl * .5) & (tc < on + gl * .5 + .01); lf[k] = prev[2] + (m - prev[2]) * w[k]
        else:
            k = (tc >= on) & (tc < on + .09); lf[k] = m - S.get('scoop', .25) * np.exp(-(tc[k] - on) / .022)
        dd = d * (.5 if art == '.' else 1.0); u = np.clip((tc - on) / max(dd, .01), 0, 1)
        shape = 1 + S.get('swell', .16) * expr * np.sin(np.pi * np.clip(u, 0, 1) ** .8) - .1 * u
        at = np.clip((tc - on) / att, 0, 1); at = at * at * (3 - 2 * at); rl = np.where(tc > on + dd, np.exp(-(tc - on - dd) / (rel * .4)), 1)
        dip = 1 - (.18 if slur else 0) * np.exp(-((tc - on) / .02) ** 2)
        ns = nxt is not None and (nxt[0] - t - d) < .03 and nxt[4] not in ('.', '>')
        if slur: e = np.where(tc >= on, v * shape * dip, 0)
        else: e = np.where(tc >= on, v * shape * at, 0)
        if not ns: e = e * rl
        else: e = np.where(tc >= nxt[0] - t0, 0, e)
        amp = np.where(tc >= on, np.maximum(e, amp * np.where(tc >= on, np.exp(-(tc - on) / .03), 1)), amp)
        vd = np.clip((tc - on - S.get('vdel', .22)) / .35, 0, 1) if d > .3 else np.zeros(nc); vibd = np.where(tc >= on, vd, vibd)
        k = (tc >= on) & (tc < on + .05); nz[k] += (np.exp(-(tc[k] - on) / .014)) * v * S.get('chiff', .3) * (.3 if slur else 1)
        prev = (t, d, m)
    ker = np.hanning(9); ker /= ker.sum(); amp = np.convolve(amp, ker, 'same')
    vr = S.get('vrate', 5.4) * (1 + .06 * smooth(nc * C, 2)[::C][:nc]); vph = np.cumsum(vr) * C / SR * 2 * np.pi
    vib = np.sin(vph) * vibd; dr = smooth(nc * C, 3)[::C][:nc] * .03 + smooth(nc * C, 25)[::C][:nc] * S.get('jit', .012)
    lf = lf + vib * S.get('vdepth', .12) * expr + dr; am = amp * (1 + vib * S.get('vam', .04))
    x = np.arange(n) / C; up = lambda y: np.interp(x, np.arange(nc), y)
    f = hz(up(lf)); ph = 2 * np.pi * np.cumsum(f) / SR; A = up(am); y = np.zeros(n); fm = f.max(); fmid = hz(lf); dyn = np.clip(am, .02, 1.4)
    for h in range(1, S['N'] + 1):
        if h * fm > 16000: break
        y += up(S['amp'](h, fmid, dyn)) * np.sin(h * ph + h * h * .7)
    y *= A
    br = noise(n); br = bp(br, *S['nband']); y += br * (A * S['breath'] + up(np.convolve(nz, ker, 'same')) * .5)
    if 'body' in S: y = conv(y, B(S['body']))[:n]
    for q in S.get('eq', []): y = peak(y, *q)
    return t0, fade(y, .001, .03) * S.get('g', .3)
def _form(f, cs): return sum(g * np.exp(-((f - c) / w) ** 2) for c, w, g in cs)
def _cl(h, f, d):
    hi = np.clip((f - 420) / 300, 0, 1); odd = {1: 1, 3: .62, 5: .42, 7: .27, 9: .17, 11: .1, 13: .06, 15: .035}.get(h, .02); ev = {2: .05, 4: .09, 6: .12, 8: .1, 10: .07, 12: .04}.get(h, .02)
    lo = odd if h % 2 else ev; up = {1: 1, 2: .22, 3: .4, 4: .16, 5: .12, 6: .08, 7: .05}.get(h, .02); return (lo * (1 - hi) + up * hi) * d ** (.38 * (h - 1) ** .75)
SPEC['clarinet'] = dict(N=18, amp=_cl, att=.045, rel=.10, vrate=4.6, vdepth=.05, vam=.05, breath=.014, nband=(1200, 6000), chiff=.10, glide=.03, scoop=.12, swell=.22, g=.25, eq=[(1500, -1.5, 1), (3200, -3, .8)])
SPEC['bassclar'] = dict(SPEC['clarinet'], att=.06, g=.3, N=26, breath=.018, eq=[(2500, -5, .8)])
SPEC['bassoon'] = dict(N=30, amp=lambda h, f, d: (.12 + _form(h * f, [(480, 190, 1.), (1150, 260, .42), (2100, 400, .12)])) * np.exp(-h * f / 3800) * d ** (.3 * (h - 1) ** .6), att=.035, rel=.07, vrate=5, vdepth=.07, breath=.01, nband=(800, 4000), chiff=.14, glide=.025, swell=.15, g=.2)
SPEC['flute'] = dict(N=8, amp=lambda h, f, d: [0, 1, .42, .16, .07, .03, .015, .008, .004][h] * d ** (.55 * (h - 1)), att=.07, rel=.13, vrate=5.0, vdepth=.09, vam=.16, breath=.045, nband=(1800, 8000), chiff=.22, glide=.04, scoop=.18, swell=.25, g=.36)
SPEC['violin'] = dict(N=36, amp=lambda h, f, d: h ** -.95 * np.exp(-h * f / 7500) * d ** (.16 * (h - 1) ** .7), att=.075, rel=.16, vrate=5.7, vdepth=.17, vam=.05, breath=.012, nband=(2000, 9000), chiff=.12, body='violin', glide=.055, scoop=.2, swell=.25, g=.13, jit=.02, eq=[(3000, -2, 1), (7000, -4, .7)])
SPEC['cello'] = dict(SPEC['violin'], body='cello', vrate=5.1, vdepth=.15, att=.09, g=.16, N=44, amp=lambda h, f, d: h ** -.9 * np.exp(-h * f / 4200) * d ** (.18 * (h - 1) ** .7), nband=(900, 5000))
SPEC['horn'] = dict(N=22, amp=lambda h, f, d: np.exp(-(h - 1) * (.95 - .55 * np.clip(d, 0, 1.1))) * (.55 + _form(h * f, [(430, 260, .9), (800, 300, .35)])), att=.06, rel=.14, vrate=4.8, vdepth=.03, vam=.03, breath=.008, nband=(500, 2500), chiff=.08, glide=.05, scoop=.35, swell=.2, g=.3)
SPEC['trombone'] = dict(N=34, amp=lambda h, f, d: np.exp(-(h - 1) * (.5 - .36 * np.clip(d, 0, 1.1))) * (.5 + _form(h * f, [(550, 300, .8), (1400, 700, .5)])), att=.04, rel=.1, vrate=5, vdepth=.03, breath=.006, nband=(500, 3000), chiff=.1, glide=.04, scoop=.4, swell=.12, g=.17)
SPEC['voice'] = dict(N=26, amp=lambda h, f, d: h ** -.7 * (.06 + _form(h * f, [(420, 130, 1.), (900, 200, .4), (2700, 400, .10)])) * d ** (.12 * (h - 1) ** .6), att=.14, rel=.25, vrate=5.3, vdepth=.24, vam=.06, breath=.02, nband=(1500, 6000), chiff=.05, glide=.09, scoop=.4, swell=.3, g=.34)
SPEC['whistle'] = dict(N=4, amp=lambda h, f, d: [0, 1, .06, .03, .01][h], att=.05, rel=.09, vrate=5.6, vdepth=.16, vam=.1, breath=.03, nband=(1500, 5000), chiff=.12, glide=.07, scoop=.5, swell=.2, g=.32)
SPEC['reed'] = dict(N=30, amp=lambda h, f, d: (h ** -.55) * (.4 if h % 2 == 0 else 1) * np.exp(-h * f / 4500), att=.05, rel=.09, vrate=6, vdepth=0., vam=.0, breath=.006, nband=(2000, 6000), chiff=.05, glide=.004, scoop=0, swell=.12, g=.09, eq=[(1100, 3, 1.2), (4000, -4, .8)])
# ---------- sections: many players, each slightly wrong
def _saw(f):
    dt = f / SR; p = (np.cumsum(dt) + rng.random()) % 1; y = 2 * p - 1; a = p < dt; b = p > 1 - dt; x = p[a] / dt[a]; y[a] -= x + x - x * x - 1; x = (p[b] - 1) / dt[b]; y[b] -= x * x + x + x + 1; return y
def section(m, d, v, bod='violin', players=5, att=.12, rel=.25, bright=1., trem=0, spicc=False, vib=1.):
    if spicc: att, rel = .012, .09; d = min(d, .13)
    L = d + rel * 1.6 + .05; n = int(L * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for k in range(players):
        o = R(0, .02 if spicc else .045); det = R(-.075, .075); vr = R(4.9, 6.2); vd = np.clip((t - .25) / .5, 0, 1) * R(.09, .17) * vib
        f = hz(m + det + vd * np.sin(2 * np.pi * vr * t + R(0, 6)) + smooth(n, 5) * .03); s = _saw(f)
        a0 = att * R(.8, 1.3); e = np.clip((t - o) / a0, 0, 1); e = e * e * (3 - 2 * e) * np.where(t > d + o, np.exp(-(t - d - o) / (rel * .42)), 1)
        if trem: e = e * (.62 + .38 * np.sin(2 * np.pi * (trem * R(.93, 1.07)) * t + R(0, 6)) ** 2 * R(.8, 1.2))
        y += s * e
    y /= players ** .6; fc = (900 + 5200 * v ** 1.3) * bright; y = lp(y, min(fc, 15000), 1); y = lp(y, min(fc * 1.7, 16000), 2)
    y += bp(noise(n), 1500, 6000) * np.clip(t / att, 0, 1) * np.exp(-t / (.05 if spicc else 3)) * np.where(t > d, np.exp(-(t - d) / .05), 1) * (.09 if spicc else .012)
    y = conv(y, B(bod))[:n]; return fade(y, .002, .05) * .15 * v ** .9
def strings(m, d, v, **k): return section(m, d, v, 'violin' if m >= 62 else 'viola' if m >= 52 else 'cello' if m >= 38 else 'bass', **k)
VOW = dict(ah=[(800, 90, 1), (1150, 100, .6), (2900, 160, .18), (3500, 200, .1)], oo=[(330, 70, 1), (780, 90, .28), (2500, 200, .04)], oh=[(480, 80, 1), (880, 90, .5), (2600, 200, .07)], mm=[(250, 60, 1), (1000, 120, .06), (2200, 200, .03)])
def choir(m, d, v, vowel='ah', players=6, att=.35, rel=.5):
    L = d + rel * 1.6 + .05; n = int(L * SR); t = np.arange(n) / SR; src = np.zeros(n)
    for k in range(players):
        o = R(0, .09); f = hz(m + R(-.11, .11) + np.clip((t - .3) / .6, 0, 1) * R(.12, .26) * np.sin(2 * np.pi * R(4.8, 6) * t + R(0, 6)) + smooth(n, 6) * .06 - .5 * np.exp(-t / .05))
        e = np.clip((t - o) / (att * R(.8, 1.3)), 0, 1); e = e * e * (3 - 2 * e) * np.where(t > d + o, np.exp(-(t - d - o) / (rel * .4)), 1); src += _saw(f) * e
    src = lp(src, 1400 + 2500 * v, 1) + bp(noise(n), 1500, 7000) * .05 * np.clip(t / att, 0, 1) * np.where(t > d, np.exp(-(t - d) / .1), 1); y = np.zeros(n)
    for f, bw, g in VOW[vowel]: y += reson(src, f * (1.08 if m > 62 else 1), bw * 1.4) * g
    return fade(y, .002, .05) * .55 * v / players ** .6
# ---------- drums
def timp(m, d, v):
    f = hz(m); t = T(2.6); g = 1 + .035 * np.exp(-t / .05); y = np.zeros(len(t)); ph = 2 * np.pi * np.cumsum(f * g) / SR
    for r, a, dc in ((1, 1, .95), (1.504, .6, .6), (1.742, .22, .3), (2.0, .38, .42), (2.245, .16, .2), (2.494, .2, .25), (3.0, .08, .12)): y += a * v ** (.4 * r) * np.exp(-t / dc) * np.sin(r * ph + R(0, .5))
    th = lp(noise(.05 * SR), 900 + 1500 * v) * ex(T(.05), .008) * .8 * v; y[:len(th)] += th; return fade(y, .0008, .4) * .42 * v
def bigdrum(d, v, f=52, dec=.55, snap=.5):
    t = T(1.8); ph = 2 * np.pi * np.cumsum(f * (1 + 1.1 * np.exp(-t / .022) + .12 * np.exp(-t / .15))) / SR; y = np.sin(ph) * np.exp(-t / dec) + .35 * np.sin(1.59 * ph + 1) * np.exp(-t / (dec * .4)) + .2 * np.sin(2.3 * ph) * np.exp(-t / (dec * .25))
    sk = lp(noise(.12 * SR), 1800 + 3000 * v) * ex(T(.12), .014) * snap * v; y[:len(sk)] += sk; return fade(np.tanh(y * 1.2), .0006, .3) * .7 * v
def tick(d, v, f=1900, dec=.02): 
    y = modal(f, .16, [1, 1.53, 2.42, 3.3], [1, .6, .4, .2], [dec, dec * .7, dec * .4, dec * .3], v, .0002) + hp(noise(.16 * SR), 2500) * ex(T(.16), .002) * .4; return fade(y, .0002, .03) * .3 * v
def shaker(d, v, f=5200): t = T(.14); return bp(noise(len(t)), f * .7, min(f * 2, 16000)) * np.clip(t / .018, 0, 1) * np.exp(-np.clip(t - .02, 0, 1) / .022) * .16 * v
def tamb(d, v):
    t = T(.35); y = np.zeros(len(t))
    for f in (4100, 5230, 6400, 7900, 9200, 11200): y += np.sin(2 * np.pi * f * R(.98, 1.02) * t + R(0, 6)) * np.exp(-t / R(.04, .11)) * R(.4, 1)
    return fade((y * .12 + hp(noise(len(t)), 5000) * np.exp(-t / .03) * .25) * v * .4, .0005, .1)
def cym(d, v, L=3.2, swell=0.):
    t = T(L + swell); y = np.zeros(len(t)); w = noise(len(t))
    e = np.exp(-(t - swell).clip(0) / (L * .28)) * (np.clip(t / max(swell, .003), 0, 1) ** 2.4)
    for f in np.geomspace(320, 9800, 34): y += np.sin(2 * np.pi * f * R(.96, 1.04) * t + 1.8 * np.sin(2 * np.pi * f * 1.41 * t)) * R(.3, 1) * np.exp(-t / (L * .5))
    return fade((hp(y, 900) * .02 + hp(w, 3800) * .11) * e * v, .001, .4) * .8
def triangle(d, v): return fade(modal(R(4180, 4230), 1.6, [1, 1.52, 2.07, 2.6, 3.1], [.7, 1, .6, .4, .3], [.6, .5, .35, .2, .15], v), .0003, .3) * .07 * v
def snare(d, v): t = T(.3); return fade((bp(noise(len(t)), 900, 9000) * np.exp(-t / .055) * .5 + np.sin(2 * np.pi * 195 * t) * np.exp(-t / .04) * .5) * v * .5, .0005, .05)
# ---------- mastering
def lufs(x):
    y = shelf(x, 1500, 4.0); y = hp(y, 38, 2); b = int(.4 * SR); h = b // 4; p = np.array([np.mean(y[i:i + b] ** 2, 0).sum() for i in range(0, max(1, len(y) - b), h)]) + 1e-12
    L = -.691 + 10 * np.log10(p); g = p[L > -70]; 
    if not len(g): return -99
    r = -.691 + 10 * np.log10(g.mean()) - 10; g = g[-.691 + 10 * np.log10(g) > r]; return -.691 + 10 * np.log10(g.mean())
def limit(x, ceil=.84, look=.004):
    pk = np.max(np.abs(x), 1) if x.ndim > 1 else np.abs(x); k = int(look * SR); from scipy.ndimage import maximum_filter1d
    g = np.minimum(1, ceil / np.maximum(maximum_filter1d(pk, 2 * k + 1), 1e-9)); g = np.ascontiguousarray(g); _ks.smoothgain(g.ctypes.data, len(g), 1 / (.12 * SR)); w = np.hanning(k * 2 + 1); g = np.convolve(np.pad(g, k, 'edge'), w / w.sum(), 'valid')
    return x * (g[:, None] if x.ndim > 1 else g)
def master(x, target=-16.):
    x = hp(x, 28); x = x * db(target - lufs(x)); x = np.tanh(x * .9) / .9 if np.abs(x).max() > .9 else x; return limit(x * db(target - lufs(x)), .82)
def wav(path, x):
    from scipy.io import wavfile; wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
def spec(path, out, w=1800, h=512, legend=1): subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-i', path, '-lavfi', f'showspectrumpic=s={w}x{h}:mode=combined:scale=log:fscale=log:legend={legend}:drange=90', out])
