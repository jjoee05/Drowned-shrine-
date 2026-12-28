"""Every short sound in The Crooked Wand, made from maths: no samples, nothing copied. Owner: furnace chat (instruments in dsp.py by the writer).
Each function is one name in the game; `k` = which take (1..n), so takes differ in the hand, not only in pitch. Returns mono float arrays; build.py sets the loudness.
Rule of thumb for all of them: a small noise before (cloth, breath, a finger), the hit itself in three layers (weight, material, air), and a tail that belongs to the thing."""
import numpy as np
from dsp import *
import dsp
S = {}; LOOP = {}; VAR = {}
def snd(n=1, loop=False):
    def w(f): S[f.__name__] = f; VAR[f.__name__] = n; LOOP[f.__name__] = loop; return f
    return w
P2 = 2 * np.pi
class Pad(np.ndarray):
    """a sound that may be added to a longer or shorter one"""
    def _two(a, b):
        a, b = np.asarray(a), np.asarray(b)
        if a.ndim and b.ndim and len(a) != len(b): n = max(len(a), len(b)); a, b = (np.pad(q, (0, n - len(q))) for q in (a, b))
        return (a + b).view(Pad)
    __add__ = _two; __radd__ = _two
def pads(f): return lambda *a, **k: np.asarray(f(*a, **k)).view(Pad)
def sine(f): return np.sin(P2 * np.cumsum(f) / SR)
def saw(f): p = np.cumsum(f) / SR; return 2 * (p % 1) - 1
def E(t, a, d): return np.clip(t / a, 0, 1) * np.exp(-np.clip(t - a, 0, None) / d)
def hump(n, p=1.): return np.sin(np.pi * np.linspace(0, 1, n)) ** p
def thud(f0, f1, d, L=None, drop=.025): t = T(L or d * 5); return sine(f1 + (f0 - f1) * np.exp(-t / drop)) * E(t, .001, d)
def grit(d, rate, lo, hi, env=None, lo_n=40, hi_n=500):
    n = int(d * SR); y = np.zeros(n + hi_n)
    for _ in range(max(1, int(dsp.rng.poisson(rate * d)))):
        i = int(R(0, n)); m = int(R(lo_n, hi_n)); y[i:i + m] += noise(m) * np.exp(-np.arange(m) / (m * .2)) * R(.15, 1) ** 2 * (1 if env is None else env(i / n))
    return bp(y[:n], lo, hi)
def sweep(d, pts, q=1.3, mode='band'): t = np.linspace(0, 1, int(d * SR)); x = [p[0] for p in pts]; return sweepf(noise(len(t)), np.exp(np.interp(t, x, [np.log(p[1]) for p in pts])), q, mode, 128)
def wood(f, d=.12, v=1., L=.5): return modal(f, L, [1, 2.31, 3.7, 5.2, 7.4], [1, .6, .42, .25, .14], [d, d * .6, d * .4, d * .25, d * .15], v, jitter=.03)
def metal(f, d=.8, v=1., L=1.6): return modal(f, L, [1, 1.53, 2.27, 2.91, 4.13, 5.7, 7.6], [1, .7, .6, .5, .34, .22, .12], [d, d * .8, d * .6, d * .5, d * .3, d * .2, d * .1], v, jitter=.006)
def clay(f, d=.09, v=1.): return modal(f, .5, [1, 1.72, 2.6, 4.4], [1, .5, .5, .3], [d, d * .7, d * .5, d * .2], v, jitter=.02)
thud, wood, metal, clay, noise = pads(thud), pads(wood), pads(metal), pads(clay), pads(noise)
_rooms = {}
def tail(x, t60=.5, amt=.22, bright=5000, size=.6):
    k = (t60, bright, size)
    if k not in _rooms: _rooms[k] = lp(room(t60, .008, max(bright, 3200), .5, size)[:, 0], min(bright, 18000), 1)
    ir = _rooms[k]; y = conv(x, ir) * amt; y[:len(x)] += x; return fade(y, .0003, .06)
def stick(d, f0, f1, jag=22, lo=300, hi=3000, form=((520, 90), (1150, 160), (2100, 300))):
    """wood or leather catching and letting go: pulses whose rate drifts, rung through the body"""
    n = int(d * SR); r = np.interp(np.linspace(0, 1, n), [0, .4, 1], [f0, (f0 + f1) * .55, f1]) * (1 + .28 * smooth(n, jag)); ph = np.cumsum(r) / SR; pu = np.diff(np.floor(ph), prepend=0) * R(.8, 1.2)
    pu = pu * (.5 + .5 * np.abs(smooth(n, 40))); y = sum(reson(pu, f * R(.94, 1.06), b) * 9 for f, b in form); return bp(y, lo, hi) * hump(n, .5)
def throat(d, f0, form, rough=0., breath=.1, vib=0., body=None, tilt=3800):
    """a voice box: f0 and formants as functions of 0..1 or numbers"""
    n = int(d * SR); u = np.linspace(0, 1, n); g = lambda q: np.interp(u, np.linspace(0, 1, len(q)), q) if np.ndim(q) else np.full(n, float(q))
    f = g(f0) * (1 + .012 * smooth(n, 9) + rough * smooth(n, 70) + vib * np.sin(P2 * 5.6 * u * d)); s = saw(f); s = lp(s - np.mean(s), tilt, 1) * (1 + rough * 1.6 * smooth(n, 45)) + noise(n) * breath
    return sum(sweepf(s, g(c), q, 'band', 128) * a for c, q, a in form)

# ---- feet: heel, then toe; the floor answers
def _step(k, heel, toe, gap=.075): return mix((0, heel), (gap * R(.85, 1.2), toe * R(.5, .75)))
@snd(4)
def step_wood(k): return tail(_step(k, wood(R(88, 118), .05, .9, .3) + thud(120, 62, .035, .3) + lp(noise(.3 * SR), 1800) * ex(T(.3), .008) * .5, wood(R(170, 230), .03, .6, .2) * .6 + bp(noise(.2 * SR), 500, 3500) * ex(T(.2), .012) * .3), .3, .12) + 0
@snd(4)
def step_stone(k): return tail(_step(k, thud(170, 80, .02, .2) * .6 + bp(noise(.2 * SR), 700, 6000) * ex(T(.2), .009) * .9 + clay(R(620, 760), .012, .5)[:int(.2 * SR)] * .3, bp(noise(.16 * SR), 1200, 8000) * ex(T(.16), .02) * .55 + grit(.16, 60, 1500, 8000) * .5), .6, .2, 6000)
@snd(4)
def step_grass(k): return mix((0, grit(.24, 210, 900, 7500, lambda u: np.sin(np.pi * u) ** .7) * 1.2), (0, thud(90, 50, .03, .2) * .5), (.08, sweep(.2, [(0, 1500), (1, 3800)]) * hump(int(.2 * SR), 2) * .4))
@snd(4)
def step_snow(k): return mix((0, stick(.26, 240, 420, 60, 500, 4500, ((900, 300), (1900, 500), (3100, 800))) * 1.3), (0, grit(.28, 260, 1400, 9000, lambda u: 1 - u)), (0, thud(80, 45, .035, .2) * .5))
@snd(4)
def step_water(k): return mix((0, sweep(.3, [(0, 700), (.2, 2600), (1, 900)], .8) * E(T(.3), .008, .08) * 1.2), *[(R(.03, .25), bubble(R(420, 1300)) * R(.2, .6)) for _ in range(6)], (0, thud(110, 55, .03, .2) * .5))
@snd(4)
def step_carpet(k): return _step(k, thud(95, 52, .04, .25) + lp(noise(.2 * SR), 700) * ex(T(.2), .02) * .5, lp(noise(.15 * SR), 1300) * hump(int(.15 * SR), 1.5) * .22)
def bubble(f, d=.09): t = T(d); return sine(f * (1 + 1.1 * (t / d) ** 2)) * E(t, .003, d * .28)

# ---- the shop: wood, brass, paper, clay
@snd(4)
def chop(k): return tail(mix((0, sweep(.09, [(0, 500), (1, 2200)]) * hump(int(.09 * SR), 3) * .3), (.08, thud(160, 64, .05, .4) * 1.1 + wood(R(210, 270), .05, 1, .4) + hp(noise(.4 * SR), 1500) * ex(T(.4), .006) * 1.2), (.12, grit(.2, 60, 1500, 7000, lambda u: 1 - u) * .7)), .5, .16)
@snd(3)
def saw_(k):
    d = R(.5, .6); n = int(d * SR); t = T(d)[:n]; teeth = .5 + .5 * saw(np.interp(t, [0, d * .5, d], [70, 130, 80])); s = bp(noise(n), 900, 6500) * teeth * hump(n, .6); return s + reson(s, R(310, 360), 60) * 5 + reson(s, 1240, 160) * 2
@snd(3)
def creak(k): return tail(stick(R(.45, .8), R(38, 60), R(70, 120), 14), .5, .14)
@snd(4)
def carve(k): d = R(.26, .36); n = int(d * SR); a = sweep(d, [(0, 1300), (.4, 2600), (1, 4200)], .9) * hump(n, .7) * (1 + .5 * smooth(n, 60)); return mix((0, a + stick(d, 180, 340, 30, 500, 3500) * .4), (d * .8, grit(.09, 80, 2500, 9000) * .6))
def _coin(f, v=1.): return modal(f, .7, [1, 1.68, 2.44, 3.1, 4.6], [1, .75, .5, .4, .2], [R(.12, .22), .12, .08, .05, .03], v, jitter=.02)
@snd(3)
def coin(k): f = R(2700, 3400); return mix((0, _coin(f)), (.075, _coin(f * 1.02, .6) * .5), (.125, _coin(f * .98, .5) * .32), (.155, _coin(f, .4) * .2), (0, wood(300, .03, .4, .2) * .25))
@snd(3)
def coins(k): return mix(*[(abs(R(-.05, .34)) + i * .018, _coin(R(2100, 4200), R(.4, 1)) * R(.25, .8)) for i in range(15)], (0, grit(.4, 80, 2500, 9000, lambda u: 1 - u) * .5), (.01, thud(150, 90, .03, .2) * .3))
@snd(3)
def paper(k): d = R(.3, .45); n = int(d * SR); return grit(d, 300, 1200, 9000, lambda u: .3 + np.sin(np.pi * u) * R(.4, 1), 20, 260) * 1.2 + hp(noise(n), 2500) * np.abs(smooth(n, 28)) ** 2 * hump(n) * .5 + bp(noise(n), 250, 900) * hump(n, 2) * .25
@snd(3)
def quill(k):
    out = []; t = 0
    for _ in range(int(R(4, 7))): d = R(.045, .12); n = int(d * SR); out.append((t, bp(noise(n), 2200, 7800) * hump(n, .6) * (1 + .6 * smooth(n, 130)) * R(.5, 1))); t += d + R(.012, .05)
    y = mix(*out); return y + reson(y, 640, 120) * 1.5
@snd(3)
def flick(k): d = .22; return mix((0, sweep(d, [(0, 700), (.45, 3300), (1, 1100)], 1.8) * hump(int(d * SR), 2.4) * 1.5), (.09, hp(noise(.03 * SR), 3000) * ex(T(.03), .004) * .35))
@snd()
def door_open(k): return tail(mix((0, metal(740, .05, .6, .3) * .4 + wood(330, .03, .8, .2) * .5), (.09, stick(.75, 34, 85, 10) * .9), (.1, lp(noise(.7 * SR), 500) * hump(int(.7 * SR)) * .25)), .7, .16)
@snd()
def door_close(k): return tail(mix((0, stick(.22, 80, 50, 12) * .5), (.2, thud(130, 48, .09, .6) * 1.3 + wood(150, .07, 1, .5) + lp(noise(.5 * SR), 1500) * ex(T(.5), .012)), (.235, metal(910, .05, .8, .3) * .5), (.27, metal(1180, .03, .6, .2) * .3)), .8, .2)
def _jingle(f, n, spread, v=1.): return mix(*[(i * spread * R(.6, 1.4), modal(f * [1, 1.19, 1.5, .84][i % 4] * R(.99, 1.01), 1.6, [1, 2.4, 3.9, 5.6], [1, .5, .3, .15], [.55, .3, .16, .08], v * .86 ** i) * .9 ** i) for i in range(n)])
@snd()
def bell_door(k): return tail(mix((0, _jingle(1870, 9, .085)), (.02, metal(520, .05, .4, .2) * .2)), .7, .16, 8000)
@snd()
def bell_open(k): return tail(mix((0, _jingle(1480, 6, .13)), (.2, bellm(740, 2.2, .6, size=.35) * .5)), .9, .18, 8000)
@snd(2)
def bell_counter(k): return tail(modal(2093 * [1, 1.004][k - 1], 2.4, [1, 1.002, 2.71, 5.15, 8.1], [1, .6, .4, .2, .08], [.95, 1.1, .4, .15, .05], 1) + np.pad(metal(3900, .01, .7, .1) * .4, (0, int(2.4 * SR)))[:int(2.4 * SR)], .5, .12, 9000)
@snd()
def bell_tower(k): return tail(bellm(98, 6.5, 1, size=1.5) + np.pad(thud(120, 60, .05, .3), (0, int(6.5 * SR)))[:int(6.5 * SR)] * .5, 2.6, .3, 3500, 2.)
@snd()
def wax_seal(k): return mix((0, sweep(.22, [(0, 900), (1, 380)], .7) * hump(int(.22 * SR), 1.3) * .6), (.16, thud(140, 70, .05, .3)), (.17, stick(.14, 60, 30, 20, 200, 1800) * .5), (.36, clay(880, .03, .7) * .3))
@snd()
def drawer(k): d = .42; n = int(d * SR); return tail(mix((0, metal(1250, .04, .5, .2) * .25), (.03, bp(noise(n), 220, 2200) * hump(n, .7) * (1 + .7 * smooth(n, 45)) * .6 + stick(d, 50, 90, 25) * .35), (d, wood(180, .05, 1, .4) + thud(120, 70, .03, .2))), .4, .14)
@snd()
def box_open(k): return tail(mix((0, metal(1700, .05, .7, .25) * .4 + wood(520, .02, .8, .2) * .5), (.06, stick(.26, 70, 150, 16) * .5), (.05, sweep(.3, [(0, 400), (1, 1500)], .8) * hump(int(.3 * SR), 2) * .3)), .4, .12)
@snd()
def box_close(k): return tail(mix((0, sweep(.12, [(0, 1100), (1, 400)], .8) * hump(int(.12 * SR), 2) * .4), (.11, wood(260, .05, 1, .4) + thud(150, 80, .035, .3)), (.16, metal(1700, .04, .8, .25) * .45)), .4, .14)
@snd(3)
def crack(k): return tail(mix((0, hp(noise(.12 * SR), 900) * ex(T(.12), .005) * 1.6 + wood(R(380, 520), .03, 1, .12) * .8), (R(.03, .06), hp(noise(.1 * SR), 1600) * ex(T(.1), .004) * .9), (.05, grit(.22, 110, 1200, 8000, lambda u: (1 - u) ** 2) * .9)), .5, .15)
@snd()
def wood_crack(k): return tail(mix((0, stick(.4, 30, 260, 30) * .6), *[(.3 + i * R(.04, .08), crack(1)[:int(.3 * SR)] * R(.4, 1)) for i in range(5)], (.42, thud(140, 50, .09, .6)), (.5, grit(.5, 90, 900, 7000, lambda u: (1 - u) ** 2))), .8, .18)
@snd()
def ladder_roll(k): d = 1.2; n = int(d * SR); r = lp(noise(n), 420) * .8 + bp(noise(n), 500, 2400) * .25; w = .6 + .4 * np.sin(P2 * np.cumsum(np.interp(np.linspace(0, 1, n), [0, .4, 1], [4, 11, 5])) / SR); return tail(mix((0, r * w * hump(n, .5)), *[(R(.1, 1.05), wood(R(240, 420), .03, .5, .2) * .3) for _ in range(6)], (1.15, wood(170, .05, 1, .4))), .5, .14)
@snd()
def clock_tick(k): return tail(mix((0, wood(1450, .012, .8, .08) + metal(3300, .015, .5, .08) * .4), (.5, wood(1080, .014, .8, .08) * .85 + metal(2700, .015, .4, .08) * .3)), .3, .1)
@snd()
def teacup(k): return tail(mix((0, modal(2350, .8, [1, 1.51, 2.62, 3.9], [1, .6, .5, .2], [.16, .12, .07, .04], .8)), (.07, modal(2480, .6, [1, 1.51, 2.62], [1, .6, .4], [.1, .08, .05], .5) * .45), (.13, modal(2350, .4, [1, 1.51], [1, .5], [.07, .05], .4) * .25)), .4, .1, 9000)
@snd()
def match_light(k): d = .9; n = int(d * SR); t = T(d)[:n]; return mix((0, grit(.16, 500, 2200, 9000, lambda u: .4 + u) * 1.3), (.14, sweep(d, [(0, 5000), (.12, 1800), (1, 600)], .6) * E(t, .02, .2) * 1.6 + grit(d, 26, 1500, 8000) * .5))

# ---- magic. One rule: every kind of magic has a body you could name (bell, water, leaf, fire), a rise before it and a pair of voices slightly out of tune with each other after it
def shimmer(ms, d, v=1., gap=.045, inst=celesta): return mix(*[(i * gap, inst(m, d, v * R(.6, 1)) * .8) for i, m in enumerate(ms)])
def rise(d, a, b, v=1.): return sweep(d, [(0, a), (1, b)], 1.6) * np.linspace(0, 1, int(d * SR)) ** 2 * v
def glow(m, d, v=1., bend=0.): t = T(d); f = hz(m) * 2 ** (bend * t / d / 12); return (sine(f) + sine(f * 1.006) * .8 + .3 * sine(f * 2.003) + .12 * sine(f * 3.01)) * hump(len(t), .6) * .35 * v
def cast(body, d=1.1, lift=(500, 3200)): return tail(mix((0, rise(.16, *lift) * .9), (.15, body)), .9, .22, 6500, 1.)
@snd()
def cast_care(k): return cast(mix((0, shimmer([72, 76, 79, 84], 1.2, .9, .06)), (0, glow(60, .9, .7)), (.05, choir(72, .5, .5, 'oo', 3, .1, .3) * .8)))
@snd()
def cast_power(k): t = T(.8); return cast(mix((0, thud(210, 42, .16, .9) * 1.4), (0, sweep(.7, [(0, 4200), (.2, 900), (1, 200)], .7) * E(t[:int(.7 * SR)], .003, .16) * 2), (0, section(38, .35, 1, 'cello', 4, .01, .2, 1.3) * 1.2), (.03, metal(196, .3, .9, .9) * .3)), lift=(200, 2600))
@snd()
def cast_precision(k): return cast(mix((0, sweep(.12, [(0, 7500), (1, 2500)], 2.5) * ex(T(.12), .03) * 2), (0, glock(96, .5, .9)), (.05, glock(103, .4, .5) * .7), (0, glow(84, .35, .5, -5))), lift=(1500, 7000))
@snd()
def cast_luck(k): return cast(mix((0, shimmer([79, 86, 83, 91, 88, 95], .7, .8, .055, musicbox)), (.1, _coin(2900) * .3), (.33, _coin(3300) * .22), (0, glow(67, .5, .4, 4))))
@snd()
def cast_nature(k): return cast(mix((0, grit(.8, 170, 900, 6000, lambda u: np.sin(np.pi * u) ** .6) * 1.1), (0, wood(196, .16, .8, .7) * .7), (.09, wood(262, .14, .7, .6) * .6), (.18, wood(330, .12, .6, .5) * .5), (0, stick(.5, 40, 130, 20) * .35), (.1, glow(55, .7, .5, 3))))
@snd()
def cast_mischief(k): return cast(mix((0, throat(.34, [300, 520, 260, 610], [([700, 1500], 6, 1), ([1800, 2600], 7, .5)], .05, .05) * 1.6), (0, pizz(67, .2, .9)), (.1, pizz(73, .2, .9)), (.2, pizz(66, .3, 1)), (.27, _jingle(2300, 4, .04) * .3)))
@snd()
def cast_fire(k): d = .95; n = int(d * SR); return cast(mix((0, sweep(d, [(0, 500), (.1, 2400), (1, 260)], .6) * E(T(d), .015, .24) * 2.2), (0, lp(noise(n), 160) * E(T(d), .02, .28) * 2), (.02, grit(d, 90, 900, 7000, lambda u: (1 - u) ** 1.4) * 1.3)), lift=(150, 1500))
@snd()
def cast_storm(k): d = 1.3; n = int(d * SR); z = np.sign(smooth(n, 420)) * (np.abs(smooth(n, 60)) > .35); return tail(mix((0, rise(.14, 1500, 8000)), (.13, hp(noise(n), 1200) * ex(T(d), .02) * 1.7 + bp(z * 1., 900, 9000) * E(T(d), .002, .13) * .9), (.15, lp(noise(n), 210) * (1 + .7 * smooth(n, 14)) * E(T(d), .03, .4) * 2.6)), 1.6, .28, 4500, 1.6)
@snd()
def cast_hushed(k): x = cast_care(1); y = x[::-1].copy(); d = len(y) / SR; return lp(y, 1700) * .8 + lp(noise(len(y)), 260) * np.linspace(0, 1, len(y)) ** 2 * .5 + glow(41, d, .6, -2)[:len(y)]
@snd()
def explode(k): return _bang(1)
def _bang(v): d = 1.5; n = int(d * SR); return tail(mix((0, hp(noise(.15 * SR), 700) * ex(T(.15), .008) * 1.8), (0, thud(190, 34, .22, d) * 1.7), (.005, sweep(d, [(0, 3500), (.1, 900), (1, 130)], .6) * E(T(d), .004, .26) * 2.4), (.08, grit(1.1, 80, 500, 6000, lambda u: (1 - u) ** 2) * 1.2), (.25, _coin(R(1500, 2200)) * .12)), 1.3, .25, 4000, 1.4)
S['explode'] = lambda k: _bang(k); VAR['explode'] = 3
@snd()
def hit_stone(k): return tail(mix((0, bp(noise(.3 * SR), 900, 7000) * ex(T(.3), .01) * 1.4 + thud(210, 80, .04, .3) + clay(560, .03, 1)[:int(.3 * SR)] * .6), (.03, grit(.35, 90, 1200, 8000, lambda u: (1 - u) ** 2) * .8)), .6, .2)
@snd()
def hit_magic(k): return tail(mix((0, thud(240, 85, .06, .4) * .9 + sweep(.4, [(0, 6000), (1, 900)], 1.2) * ex(T(.4), .05) * 1.3), (0, modal(880, .9, [1, 1.5, 2.02, 3.05], [1, .6, .5, .3], [.2, .16, .12, .06], .8) * .5), (.02, glow(81, .4, .3, -7))), .6, .18)
@snd(3)
def hit(k): return tail(mix((0, thud(R(150, 190), 58, .05, .35) * 1.3 + lp(noise(.35 * SR), 2200) * ex(T(.35), .012) * 1.1), (.004, bp(noise(.1 * SR), 700, 3200) * ex(T(.1), .018) * .7)), .35, .1)
@snd()
def ward_up(k): return tail(mix((0, rise(.2, 300, 2600)), (.12, modal(523, 1.3, [1, 1.5, 2, 3, 4.02], [1, .7, .5, .3, .15], [.5, .4, .3, .2, .1], .7) * .6), (.1, glow(60, 1., .8, 1)), (.14, thud(120, 70, .06, .4) * .5)), .8, .2)
@snd()
def ward_hit(k): return tail(mix((0, modal(660, 1., [1, 1.33, 2.1, 3.3, 5.2], [1, .8, .6, .4, .2], [.24, .2, .14, .08, .04], 1) * .8), (0, thud(180, 90, .05, .3) * .8), (0, hp(noise(.1 * SR), 2500) * ex(T(.1), .01) * .6)), .7, .2)
@snd()
def ward_break(k): return tail(mix((0, hp(noise(.2 * SR), 1500) * ex(T(.2), .012) * 1.3 + thud(200, 60, .07, .2)), *[(abs(R(0, .55)) ** 1.4, modal(R(1500, 5200), .5, [1, 1.7, 2.9], [1, .5, .3], [R(.05, .16), .05, .03], .8) * R(.15, .5)) for _ in range(26)], (.02, glow(69, .8, .5, -14))), 1., .22, 8000)
@snd()
def wand_pop(k): t = T(.12); return tail(mix((0, sine(260 + 900 * (t / .12) ** .6) * E(t, .002, .03) * 1.3), (.03, lp(noise(.2 * SR), 1500) * ex(T(.2), .03) * .6), (.05, shimmer([91, 96], .3, .4, .04, glock) * .5)), .4, .12)
@snd()
def wand_nature(k): return tail(mix((0, stick(.5, 50, 200, 26) * .45), (0, grit(.7, 120, 1000, 6500, lambda u: np.sin(np.pi * u)) * .8), *[(.1 + i * .07, bubble(R(500, 900), .06) * .4) for i in range(5)], (.35, harp(79, .5, .5) * .8)), .5, .14)
@snd()
def wand_fizzle(k): d = 1.; n = int(d * SR); return mix((0, sweep(d, [(0, 3200), (.3, 1500), (1, 300)], 1.2) * (np.abs(smooth(n, 28)) ** 1.5) * np.linspace(1, 0, n) * 2.4), (0, sine(np.linspace(700, 90, n)) * (np.abs(smooth(n, 22)) > .3) * np.linspace(.5, 0, n) * .4), (.86, wand_pop(1)[:int(.2 * SR)] * .35))
@snd()
def heal(k): return tail(mix((0, shimmer([67, 71, 74, 79, 83], 1.3, .8, .09, harp)), (.1, choir(74, .7, .5, 'oo', 4, .2, .5)), (0, glow(55, 1.3, .5, 1))), 1.1, .24)
@snd()
def revive(k): return tail(mix((0, thud(70, 48, .09, .4)), (.28, thud(72, 48, .09, .4) * 1.1), (.4, rise(.5, 200, 3500)), (.85, shimmer([60, 67, 72, 76, 79, 84], 1.6, .9, .05, harp)), (.85, choir(72, .9, .7, 'ah', 5, .1, .6))), 1.2, .24)
@snd()
def sparkle(k): return tail(shimmer([R(88, 91), 95, 91, 98, 100, 96, 103], .6, .6, .038, glock), .8, .2, 9000)
@snd()
def levelup(k): return tail(mix((0, shimmer([60, 64, 67, 72], .6, .9, .09, harp)), (.36, shimmer([76, 79, 84, 88], 1.6, .9, .02, celesta)), (.36, section(60, .8, .8, 'violin', 5, .03, .5) + section(67, .8, .7, 'violin', 5, .03, .5) + section(76, .8, .7, 'violin', 5, .03, .5)), (.36, timp(43, .8, .7)), (.36, cym(.8, .4) * .6)), 1.2, .22)
@snd()
def curse(k): d = 1.6; n = int(d * SR); return tail(mix((0, section(40, 1.1, .8, 'cello', 4, .1, .4, .9) + section(41, 1.1, .8, 'cello', 4, .1, .4, .9) * .9 + section(46, 1.1, .6, 'viola', 4, .12, .4)), (0, throat(d, [95, 80, 62], [([420, 340], 5, 1), ([900, 700], 6, .6)], .12, .6) * hump(n, .7) * 1.3), (.1, glow(39, 1.4, .8, -3))), 1.6, .3, 2600, 1.5)
@snd()
def splash(k): return mix((0, sweep(.8, [(0, 600), (.08, 3600), (1, 700)], .6) * E(T(.8), .01, .16) * 2), (0, thud(130, 50, .07, .4)), *[(R(.08, .75), bubble(R(300, 1500), R(.05, .12)) * R(.2, .6)) for _ in range(16)])
@snd()
def dodge(k): return mix((0, sweep(.32, [(0, 350), (.4, 1500), (1, 420)], 1.1) * hump(int(.32 * SR), 2) * 1.5), (.02, bp(noise(.2 * SR), 1800, 6000) * np.abs(smooth(int(.2 * SR), 50)) * hump(int(.2 * SR)) * .4), (.22, thud(100, 55, .03, .2) * .5))
@snd()
def down(k): return tail(mix((0, thud(130, 45, .11, .6) * 1.2 + lp(noise(.6 * SR), 900) * ex(T(.6), .03)), (.16, thud(100, 50, .06, .4) * .6), (.05, section(45, .7, .6, 'cello', 4, .05, .5, .8) * .7 + section(51, .7, .5, 'cello', 4, .05, .5, .8) * .6)), .8, .2, 3000)
@snd()
def reveal_good(k): return tail(mix((0, rise(.55, 250, 5000)), (.5, shimmer([72, 79, 84, 88, 91], 1.8, 1, .035, celesta)), (.5, harp(48, 1.5, .9) + harp(55, 1.5, .8)), (.52, choir(76, 1., .6, 'ah', 5, .12, .7)), (.5, triangle(0, .7))), 1.4, .24)
@snd()
def reveal_bad(k): return tail(mix((0, rise(.4, 250, 1800)), (.4, lead([(0, .28, 55, .8), (.3, .28, 54, .75), (.6, .9, 53, .8)] if False else [], 'bassoon') if False else section(55, .22, .8, 'cello', 3, .02, .1)), (.68, section(54, .22, .8, 'cello', 3, .02, .1)), (.96, section(53, .7, .8, 'cello', 3, .03, .4, vib=2.4)), (1.5, wand_pop(1)[:int(.2 * SR)] * .3)), .7, .16)

# ---- animals and worse
@snd(3)
def cat_meow(k): d = [.62, .42, .8][k - 1]; n = int(d * SR); c = [[430, 700, 640, 470], [560, 760, 600], [380, 620, 690, 560, 400]][k - 1]; return throat(d, c, [([500, 1100, 900, 600], 5, 1.2), ([1500, 2300, 1900, 1300], 7, .9), (3600, 6, .3)], .012, .035, .004, tilt=5200) * hump(n, .45)
@snd()
def cat_purr(k): d = 2.; n = int(d * SR); t = T(d)[:n]; b = .62 + .38 * np.sin(P2 * t / 1.0); p = np.maximum(0, np.sin(P2 * 25 * t)) ** 6; return (bp(noise(n), 60, 420) * p * 3 + reson(p, 130, 60) * .8) * b
LOOP['cat_purr'] = True
@snd(2)
def owl(k): h = lambda d, f, v: np.pad(sine(f * (1 + .02 * hump(int(d * SR)))) * hump(int(d * SR), .7) * v + bp(noise(d * SR), 250, 900)[:int(d * SR)] * hump(int(d * SR)) * .08, (0, 10)); return tail(mix((0, h(.22, 392, .8)), (.4, h(.09, 385, .5)), (.52, h(.62, 380 if k == 1 else 350, 1))), 2., .4, 2500, 2.)
@snd(3)
def crow(k): c = lambda d: throat(d, [430, 520, 380], [(1150, 4, 1), (1900, 5, .9), (3000, 6, .4)], .22, .35, tilt=6000) * hump(int(d * SR), .4); return tail(mix(*[(i * .34, c(R(.2, .27)) * (1 - .12 * i)) for i in range([2, 3, 1][k - 1])]), 1.2, .2, 4500, 1.6)
@snd(2)
def rat(k): return mix(*[(i * R(.08, .13), sine(np.linspace(R(3000, 3800), R(4200, 5200), int(.05 * SR))) * hump(int(.05 * SR)) * R(.4, 1)) for i in range(4 + k)], (.1, grit(.5, 60, 1500, 6000) * .4))
@snd(4)
def hoof(k): return tail(clay(R(520, 680), .035, 1) + np.pad(thud(170, 85, .03, .25), (0, int(.25 * SR)))[:int(.5 * SR)] * .8 + bp(noise(.5 * SR), 1200, 5000) * ex(T(.5), .007) * .6, .5, .16)
@snd()
def unicorn_neigh(k): d = 1.5; n = int(d * SR); return tail(throat(d, [620, 1050, 980, 860, 700, 520], [([900, 1700, 1300, 900], 4, 1), ([2400, 3000, 2300], 6, .7)], .03, .1, .055, tilt=6500) * hump(n, .5) + shimmer([96, 100, 103], 1, .3, .16, glock)[:n] * .3, 1.2, .24, 7000)
@snd()
def unicorn_snort(k): d = .55; n = int(d * SR); return bp(noise(n), 300, 3800) * E(T(d), .02, .14) * (1 + .8 * np.sin(P2 * 34 * T(d))) * 1.3 + thud(90, 60, .08, d) * .3
@snd()
def unicorn_chime(k): return tail(shimmer([84, 91, 96, 99], 2., .7, .11, glock) + 0, 1.8, .34, 9000)
def troll(d, f0, form, r=.16): n = int(d * SR); a = throat(d, f0, form, r, .16, tilt=2200); b = throat(d, [f * .5 for f in f0], form, r, .05, tilt=1400); return tail((a + b * .9) * hump(n, .35), .7, .16, 3000)
@snd(6)
def troll_voice(k): v = [(500, 800), (380, 950), (600, 1000), (330, 700), (450, 1300), (560, 760)][k - 1]; d = R(.22, .4); f = R(68, 86); return troll(d, [f, f * R(1.05, 1.25), f * .85], [([v[0] * .8, v[0]], 5, 1), ([v[1], v[1] * .85], 6, .7), (2100, 6, .2)])
@snd()
def troll_roar(k): return troll(1.5, [70, 118, 104, 60], [([380, 720, 640, 400], 3.5, 1.2), ([900, 1300, 1100, 800], 5, .8), (2400, 5, .35)], .3)
@snd()
def troll_laugh(k): return mix(*[(i * .24, troll(.2, [96 - 5 * i, 82 - 4 * i], [(560, 5, 1), (1000, 6, .7)]) * (1 - .1 * i)) for i in range(5)])
@snd(2)
def serpent_hiss(k): d = [1.2, .8][k - 1]; n = int(d * SR); return bp(noise(n), 2600, 9500) * hump(n, .6) * (1 + .35 * smooth(n, 26)) + bp(noise(n), 700, 1600) * hump(n, 1.5) * .22
@snd()
def serpent_roar(k): d = 1.7; n = int(d * SR); return tail(serpent_hiss(1)[:n] * .6 if False else mix((0, throat(d, [120, 210, 180, 85], [([600, 1100, 700], 3, 1), ([1700, 2600, 1500], 4, .8)], .28, .9, tilt=4200) * hump(n, .4)), (.1, serpent_hiss(1) * .9), (0, thud(70, 38, .4, 1.4) * .8)), 1.4, .24, 4500, 1.6)
@snd()
def serpent_move(k): d = 1.3; n = int(d * SR); return grit(d, 330, 700, 4200, lambda u: np.sin(np.pi * u) * (.5 + .5 * abs(np.sin(9 * u))), 30, 300) * 1.1 + lp(noise(n), 240) * hump(n) * .7
def beast(d, f0, f1, f2, r=.34, b=.5): n = int(d * SR); a = throat(d, f0, [(f1, 3, 1.2), (f2, 4, .8), (2600, 4, .3)], r, b, tilt=2800); s = throat(d, [f * .5 for f in f0], [([v * .7 for v in f1], 3, 1)], r, .1, tilt=1200); return tail(np.tanh((a + s) * 1.6) * hump(n, .35) + lp(noise(n), 110) * hump(n) * .7, 2., .3, 3500, 2.)
@snd(2)
def dragon_roar(k): return beast(2.4, [58, 104, 92, 70, 44], [420, 820, 700, 380], [1100, 1700, 1300, 900]) if k == 1 else beast(1.9, [80, 130, 88, 50], [500, 900, 420], [1300, 1900, 1000])
@snd()
def dragon_growl(k): return beast(2., [40, 46, 36], [300, 380, 280], [800, 900, 700], .5, .35)
@snd()
def dragon_hurt(k): return beast(1.1, [120, 190, 90], [700, 1100, 500], [1700, 2400, 1200], .3)
@snd()
def dragon_breath(k): d = 2.4; n = int(d * SR); return mix((0, sweep(.5, [(0, 300), (1, 1500)], .8) * np.linspace(0, 1, int(.5 * SR)) ** 2), (.45, sweep(d, [(0, 700), (.1, 2200), (.7, 1300), (1, 300)], .5) * E(T(d), .06, 1.) * 2 + lp(noise(n), 170) * E(T(d), .06, 1.) * 2.4 + grit(d, 110, 800, 6000, lambda u: 1 - u) * 1.2))
@snd()
def dragon_storm(k): return tail(mix((0, cast_storm(1)), (.2, thunder(1) * .9)), .4, .05)
@snd(3)
def dragon_wing(k): d = .75; n = int(d * SR); return mix((0, sweep(d, [(0, 120), (.4, 520), (1, 140)], .7) * hump(n, 1.8) * 2.6), (.3, lp(noise(.25 * SR), 1500) * ex(T(.25), .03) * .6), (.28, thud(80, 38, .09, .5) * .9))
@snd()
def dragon_step(k): return tail(mix((0, thud(95, 30, .2, 1.) * 1.8 + lp(noise(SR), 500) * ex(T(1.), .05)), (.05, grit(.7, 60, 600, 5000, lambda u: (1 - u) ** 2) * .8)), 1., .2, 2500, 1.5)
@snd(2)
def phoenix_cry(k): d = 1.1; n = int(d * SR); f = [[900, 1900, 1600, 2300, 1400], [1200, 2100, 1300]][k - 1]; return tail(throat(d, f, [([1800, 3000, 2200], 3, 1), (4200, 4, .5)], .02, .05, .02, tilt=8000) * hump(n, .5) * .9 + sine(np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(f)), f)) * hump(n, .6) * .4, 1.8, .32, 7000, 1.6)
@snd()
def phoenix_sing(k): return tail(mix(*[(o, _whistle(m, d) * v) for o, m, d, v in ((0, 84, .3, .7), (.3, 88, .25, .8), (.55, 91, .5, 1), (1.1, 89, .22, .7), (1.32, 86, .8, .9))]), 2., .34, 8000)
def _whistle(m, d): n = int((d + .06) * SR); t = np.arange(n) / SR; return sine(hz(m) * (1 + .006 * np.sin(P2 * 5.4 * t) - .05 * np.exp(-t / .02))) * hump(n, .4) + .1 * bp(noise(n), 1500, 6000) * hump(n)
@snd()
def phoenix_rebirth(k): return tail(mix((0, grit(1.1, 60, 900, 7000, lambda u: u)), (.4, rise(.8, 300, 6000) * 1.2), (1.15, cast_fire(1)), (1.2, shimmer([72, 79, 84, 88, 91, 96], 2, 1, .04, celesta)), (1.2, choir(79, 1.2, .8, 'ah', 6, .06, .8))), 1.2, .15)
@snd(3)
def wight_screech(k): d = R(.8, 1.1); n = int(d * SR); return tail(mix((0, throat(d, [320, 760, 690, 410], [([900, 1700, 1200], 3, 1), (2900, 5, .7)], .3, .7, tilt=7000) * hump(n, .4)), (0, stick(d, 90, 260, 40, 300, 3500) * .7)), 1.6, .28, 5000, 1.5)
@snd(3)
def tree_groan(k): d = R(1.4, 2.); return tail(stick(d, R(9, 14), R(20, 30), 7, 60, 1400, ((110, 40), (240, 60), (520, 110), (900, 200))) * 1.6 + 0, 1.2, .2, 2000, 1.5)
@snd()
def tree_fall(k): return tail(mix((0, stick(1.1, 14, 90, 14, 80, 2400, ((160, 50), (430, 90), (1000, 200)))), (.7, wood_crack(1) * .9), (1.1, sweep(.9, [(0, 300), (1, 1300)], .7) * np.linspace(0, 1, int(.9 * SR)) ** 2 * 1.3), (1.95, thud(90, 28, .3, 1.5) * 2 + lp(noise(1.5 * SR), 700) * ex(T(1.5), .09) * 1.4), (2., grit(1.3, 160, 600, 6500, lambda u: (1 - u) ** 2) * 1.2)), 1.4, .22, 3000, 1.8)
@snd()
def wisp(k): return tail(mix((0, glow(88, .7, .5, 5)), (.12, glow(95, .6, .35, -4)), (0, sweep(.8, [(0, 2500), (1, 5500)], 2.5) * hump(int(.8 * SR), 1.5) * .35)), 1.6, .4, 8000)
@snd()
def rope_snap(k): return tail(mix((0, stick(.3, 60, 420, 30) * .5), (.29, hp(noise(.15 * SR), 1200) * ex(T(.15), .006) * 1.5 + thud(300, 110, .03, .15)), (.31, sweep(.3, [(0, 3000), (1, 500)], 1.5) * hump(int(.3 * SR), 1.5) * .9)), .5, .14)
@snd()
def gate(k): return tail(mix((0, stick(.9, 22, 55, 10, 300, 4200, ((640, 40), (1380, 70), (2650, 120))) * .8), (.95, metal(160, .5, 1, 1.4) + thud(110, 45, .09, .6)), (1., metal(243, .3, .7, 1.) * .5)), 1.2, .22)
@snd()
def chain(k): return tail(mix(*[(R(0, .5), metal(R(900, 2300), R(.05, .12), R(.4, 1), .4) * R(.3, .8)) for _ in range(16)]), .6, .14, 7000)
@snd(2)
def thunder(k): d = [3.2, 2.4][k - 1]; n = int(d * SR); roll = np.clip(smooth(n, 6, 0, 1.4), 0, 2) * E(T(d), .04, d * .33); return tail(mix((0, hp(noise(.4 * SR), 500) * ex(T(.4), .05) * (1.3 if k == 2 else .5)), (.02, lp(noise(n), 190) * roll * 4 + lp(noise(n), 700, 1) * roll ** 2 * .8), (.02, thud(70, 27, .5, 2.) * 1.2)), 1.8, .2, 1800, 2.2)
@snd(3)
def drip(k): return tail(mix((0, bubble(R(900, 1500), .07)), (0, hp(noise(.02 * SR), 3000) * ex(T(.02), .002) * .2)), 1.6, .3, 6000, 1.2)

# ---- the panel: small real things from a shop counter, never beeps
@snd()
def ui_move(k): return wood(1500, .009, .6, .06) * .8 + hp(noise(.06 * SR), 3500) * ex(T(.06), .003) * .2
@snd()
def ui_click(k): return mix((0, wood(820, .016, .9, .1) + metal(2600, .012, .5, .1) * .25), (.035, wood(1050, .01, .6, .08) * .4))
@snd()
def ui_back(k): return mix((0, wood(680, .018, .8, .1)), (.045, wood(520, .02, .7, .1) * .7))
@snd()
def ui_open(k): return mix((0, paper(1) * .7), (.05, thud(190, 120, .02, .1) * .4))
@snd()
def ui_close(k): return mix((0, paper(2)[::-1] * .6), (.24, thud(150, 80, .03, .2) * .7 + wood(240, .025, .6, .2) * .4))
@snd()
def ui_error(k): return mix((0, wood(190, .05, .9, .2) + thud(140, 90, .03, .2) * .6), (.12, wood(170, .05, .9, .25) + thud(130, 80, .03, .25) * .6))
@snd()
def ui_tick(k): return metal(3600, .012, .6, .06) * .5 + wood(1900, .006, .6, .06) * .6
@snd()
def ui_stamp(k): return tail(mix((0, sweep(.07, [(0, 600), (1, 1500)]) * hump(int(.07 * SR), 2) * .3), (.07, thud(170, 68, .045, .3) * 1.2 + wood(230, .03, 1, .3) * .6 + lp(noise(.3 * SR), 1400) * ex(T(.3), .008) * .7), (.2, stick(.06, 200, 90, 30, 500, 3000) * .3)), .3, .1)
@snd()
def ui_clue(k): return tail(mix((0, quill(1)[:int(.18 * SR)] * .5), (.14, celesta(79, .5, .7)), (.24, celesta(86, .9, .8))), .7, .16)
@snd()
def ui_ready(k): return tail(mix((0, ui_stamp(1) * .5), (.09, _jingle(1865, 3, .07) * .6)), .4, .1)

# ---- short pieces of music, all from the shop's own tune (music.py): a rising fourth, a step back
def chord(ms, d, v, inst, **k): return sum(_fit(inst(m, d, v, **k), d + 1.4) for m in ms)
def _fit(x, d): n = int(d * SR); return np.pad(x, (0, max(0, n - len(x))))[:n]
@snd()
def sting_sold(k): return tail(mix((0, shimmer([67, 72, 71, 76], .5, .9, .1, pizz)), (.42, chord([60, 67, 72, 76], .9, .8, harp)), (.42, glock(88, .8, .7) * .8), (.5, coins(1) * .5)), .9, .2)
@snd()
def sting_hushed(k): return tail(mix((0, bellm(233, 3., .5, size=.6) * .8), (.0, chord([53, 54], 1.8, .6, strings, att=.5, trem=1)), (.5, glow(77, 1.5, .5, -1)), (0, lp(noise(2.4 * SR), 300) * hump(int(2.4 * SR)) * .3)), 2.4, .4, 2500, 2.)
@snd()
def sting_wrong(k): return tail(mix((0, _fit(pizz(60, .2, 1), 1)), (.17, _fit(pizz(59, .2, 1), 1)), (.34, _fit(pizz(53, .4, 1), 1) + _fit(pizz(47, .4, 1), 1)), (.34, thud(100, 60, .05, .4) * .6)), .7, .16)
@snd()
def sting_raid(k): return tail(mix((0, bellm(147, 3.5, 1, size=.9)), *[(i * .24, timp(38, .3, .7 + .06 * i)) for i in range(6)], (.1, chord([50, 53, 57], 1.6, .9, strings, att=.03, trem=1)), (1.44, timp(38, 1, 1)), (1.44, bigdrum(1, .8))), 1.6, .24)
@snd()
def sting_dawn(k): return tail(mix((0, chord([48, 55], 3, .5, strings, att=.7)), (.3, shimmer([60, 64, 67, 72, 76, 79], 2, .6, .22, harp)), (1.6, _whistle(91, .16) * .25), (1.8, _whistle(94, .12) * .22), (1.95, _whistle(91, .3) * .25)), 1.6, .26)
@snd()
def sting_night(k): return tail(mix((0, chord([45, 52, 57, 60], 2.6, .5, strings, att=.6)), (.2, celesta(76, 1, .6)), (.75, celesta(72, 1, .55)), (1.3, celesta(69, 2, .6)), (2.1, owl(2) * .22)), 1.8, .28)
@snd()
def sting_legend(k): return tail(mix((0, rise(.8, 200, 5000)), *[(i * .1, timp(43, .2, .4 + .07 * i)) for i in range(8)], (.8, chord([48, 55, 60, 64, 67, 72], 2.6, 1, strings, att=.04, trem=0)), (.8, choir(72, 2, 1, 'ah', 8, .05, 1.) + _fit(choir(79, 2, .9, 'ah', 8, .05, 1.), 3.65)), (.8, cym(1, .9)), (.8, shimmer([84, 88, 91, 96, 100, 103], 2, .8, .06, glock) * .7), (.8, bigdrum(1, 1) * 1.2)), 1.8, .26)
@snd()
def sting_fail(k): return tail(mix((0, chord([57, 60], .5, .7, strings, att=.03)), (.5, chord([56, 59], .5, .65, strings, att=.03)), (1., chord([50, 53, 57], 1.6, .7, strings, att=.05)), (1., timp(38, 1, .6))), 1.4, .24)
@snd()
def sting_upgrade(k): return tail(mix((0, chop(1) * .5), (.2, chop(2) * .55), (.4, chop(3) * .6), (.62, chord([60, 64, 67, 72], 1.2, .9, harp)), (.62, glock(91, 1, .8)), (.62, chord([48, 60, 67], 1., .7, strings, att=.04)), (.8, sparkle(1) * .4)), .9, .18)
@snd()
def sting_letter(k): return tail(mix((0, paper(1) * .7), (.22, wax_seal(1)[:int(.4 * SR)] * .5), (.5, celesta(74, .6, .7)), (.66, celesta(79, 1.2, .8))), .7, .16)
@snd()
def sting_name(k): return tail(mix((0, bellm(98, 5, .8, size=1.3)), (.0, chord([38, 45, 46], 3.4, .6, strings, att=1.2, trem=1)), (.9, choir(62, 2., .6, 'mm', 6, .7, 1.) + 0), (2.2, cast_hushed(1) * .4)), 2.8, .36, 2400, 2.2)

# ---- things that go on: made longer than needed, build.py joins the ends
@snd(loop=True)
def lathe_loop(k): d = 3.; n = int(d * SR); w = .75 + .25 * np.sin(P2 * 5 * T(d)[:n]); return (lp(noise(n), 260) * .7 + reson(noise(n), 118, 14) * 1.2 + bp(noise(n), 900, 3600) * .16 * (1 + .6 * smooth(n, 30))) * w + sum(_at(n, i * .2 + R(-.006, .006), wood(R(300, 340), .02, .5, .12) * .35) for i in range(15))
def _at(n, t, x): y = np.zeros(n); i = int(max(0, t) * SR); y[i:i + len(x)] += x[:max(0, n - i)]; return y
@snd(loop=True)
def core_loop(k): d = 4.; n = int(d * SR); t = T(d)[:n]; return sum(np.sin(P2 * f * t + p) * (.6 + .4 * np.sin(P2 * r * t + p)) * a for f, p, r, a in ((110, 0, .5, .5), (110.5, 1, .25, .4), (165, 2, .75, .25), (220.5, 0, 1., .16), (331, 1, .5, .07))) + bp(noise(n), 1500, 5000) * (np.abs(smooth(n, 3)) ** 2) * .10
@snd(loop=True)
def rune_loop(k): d = 3.; n = int(d * SR); return hp(noise(n), 2200) * (.35 + .25 * smooth(n, 9)) * .5 + grit(d, 45, 1200, 8000) * .9 + lp(noise(n), 260) * .4
@snd(loop=True)
def charge_loop(k): d = 2.; n = int(d * SR); t = T(d)[:n]; return sum(np.sin(P2 * f * t) * (.6 + .4 * np.sin(P2 * r * t)) * a for f, r, a in ((220, 8, .5), (221.5, 7, .4), (440.5, 9, .25), (662, 11, .12))) + bp(noise(n), 1800, 6000) * (.5 + .5 * np.sin(P2 * 8 * t)) * .15
@snd(loop=True)
def ember_loop(k): d = 4.; return grit(d, 22, 900, 7000) * 1.4 + lp(noise(int(d * SR)), 200) * .25
@snd(loop=True)
def heartbeat_loop(k): d = 1.; n = int(d * SR); return _at(n, .05, thud(75, 42, .07, .4)) + _at(n, .3, thud(66, 40, .06, .4) * .7)
def _far(x, f=1200): return lp(x, f, 1)
def _talk(n, m, f):
    y = np.zeros(n)
    for _ in range(m): d = R(.12, .3); a = R(.9, 1.6) * f; q = throat(d, [a, a * R(.85, 1.2)], [(R(350, 750), 5, 1), (R(900, 1900), 6, .6)], .03, .1) * hump(int(d * SR), .6); y += _at(n, R(0, n / SR - .35), q * R(.2, 1))
    return y
@snd(loop=True)
def murmur(k): d = 7.; n = int(d * SR); return tail(_far(_talk(n, 60, 130) + _talk(n, 40, 190), 1500), 1.1, .3, 2500, 1.4)[:n]
@snd(loop=True)
def amb_street(k): d = 14.; n = int(d * SR); w = lp(noise(n), 420, 1) * (.5 + .3 * smooth(n, .5)) * .6; return tail(w + _far(_talk(n, 34, 150), 1000) * .35 + sum(_at(n, R(0, 13), hoof(1) * .12) for _ in range(9)) + _at(n, 4.2, _far(crow(1), 1800) * .1) + _at(n, 9.5, _far(bellm(196, 3, .5, size=.7), 1400) * .1), 1.2, .15)[:n]
@snd(loop=True)
def amb_shop(k): d = 12.; n = int(d * SR); return lp(noise(n), 240, 1) * .35 + grit(d, 5, 900, 5000) * .7 + sum(_at(n, i * 1. + .02, clock_tick(1)[:int(.8 * SR)] * .16) for i in range(12)) + _at(n, 3.4, creak(1) * .12) + _at(n, 8.7, creak(2) * .1) + _at(n, 6.1, teacup(1) * .03)
@snd(loop=True)
def amb_night(k):
    d = 14.; n = int(d * SR); y = lp(noise(n), 300, 1) * (.4 + .3 * smooth(n, .4)) * .5; t = T(d)[:n]
    for f, r, a in ((4300, 17, .05), (3900, 15, .035)): y += np.sin(P2 * f * t) * np.maximum(0, np.sin(P2 * r * t)) ** 3 * np.clip(smooth(n, 1.2) * 2, 0, 1) * a
    return y + _at(n, 5., owl(1) * .1)
@snd(loop=True)
def amb_wind(k): d = 14.; n = int(d * SR); c = 420 + 260 * smooth(n, .55); return sweepf(noise(n), c, 1.4, 'band', 256) * (.7 + .45 * smooth(n, .5)) * 1.3 + lp(noise(n), 170) * .5 + sweepf(noise(n), c * 2.6, 6, 'band', 256) * np.clip(smooth(n, .4), 0, 1) * .4
@snd(loop=True)
def amb_rain(k): d = 10.; n = int(d * SR); return bp(noise(n), 1200, 9000) * .35 + lp(noise(n), 500) * .2 + grit(d, 260, 1800, 9000, None, 20, 120) * .8 + sum(_at(n, R(0, 9.8), bubble(R(700, 1900), .05) * R(.04, .2)) for _ in range(90))
@snd(loop=True)
def amb_storm(k): d = 16.; n = int(d * SR); return _fit(amb_rain(1), 10.)[np.arange(n) % int(10. * SR)] * 0 + bp(noise(n), 900, 8000) * (.4 + .15 * smooth(n, .8)) * .8 + sweepf(noise(n), 380 + 260 * smooth(n, .7), 1.3, 'band', 256) * 1.2 + _at(n, 3., thunder(1) * .5) + _at(n, 10.5, thunder(2) * .3)
@snd(loop=True)
def amb_water(k): d = 9.; n = int(d * SR); return sweepf(noise(n), 900 + 350 * smooth(n, 1.2), .7, 'band', 256) * (.35 + .2 * smooth(n, .7)) + sum(_at(n, R(0, 8.8), bubble(R(350, 1100), R(.06, .14)) * R(.05, .25)) for _ in range(45))
@snd(loop=True)
def amb_river(k): d = 9.; n = int(d * SR); return bp(noise(n), 300, 3800) * (.6 + .1 * smooth(n, 2)) * .7 + lp(noise(n), 260) * .5 + sum(_at(n, R(0, 8.8), bubble(R(300, 900), R(.05, .12)) * R(.05, .22)) for _ in range(110))
@snd(loop=True)
def amb_forest(k):
    d = 16.; n = int(d * SR); y = sweepf(noise(n), 1500 + 600 * smooth(n, .5), .6, 'band', 256) * (.3 + .25 * smooth(n, .45)) * .6 + lp(noise(n), 260) * .15
    for _ in range(9): o = R(0, 14.5); b = R(80, 96); y += sum(_at(n, o + j * R(.09, .16), _whistle(b + R(-3, 3), R(.05, .11)) * R(.03, .1)) for j in range(int(R(2, 6))))
    return y + _at(n, 7.5, tree_groan(1) * .06)
@snd(loop=True)
def amb_fire(k): d = 9.; n = int(d * SR); return lp(noise(n), 320, 1) * (.6 + .3 * smooth(n, 5)) * .8 + grit(d, 16, 700, 6500) * 1.6 + sum(_at(n, R(0, 8.6), crack(1)[:int(.15 * SR)] * R(.05, .25)) for _ in range(7))
@snd(loop=True)
def amb_hush(k): d = 14.; n = int(d * SR); t = T(d)[:n]; return lp(noise(n), 130) * .5 + sum(np.sin(P2 * f * t + 3 * smooth(n, .3)) * (.5 + .5 * np.sin(P2 * r / d * t)) * a for f, r, a in ((55, 1, .3), (58.3, 2, .2), (233, 3, .035), (247, 2, .03))) + _at(n, 6., cast_hushed(1) * .07)

# ---- people, who talk nonsense with great conviction. Each voice: pitch, how much it sings, throat size, gravel, breath
WHO = dict(ambrose=(118, .22, .96, .05, .10), hollow=(92, .05, .92, .02, .34), brack=(84, .12, .86, .16, .08), pip=(265, .38, 1.24, .02, .07), tansy=(205, .30, 1.13, .02, .10), hushed=(148, .02, 1.0, .0, .9), low=(98, .16, .92, .06, .08), high=(228, .26, 1.16, .02, .09), old=(152, .30, 1.0, .11, .22), young=(190, .32, 1.1, .02, .08))
SYL = [((750, 1150), (420, 900), .15), ((330, 2100), (620, 1750), .13), ((500, 900), (330, 780), .17), ((600, 1700), (300, 2250), .14), ((380, 820), (740, 1200), .15), ((560, 1850), (480, 1000), .12)]
def _voice(who):
    f, sing, size, gr, br = WHO[who]
    def v(k):
        a, b, d = SYL[k - 1]; d *= 1.25 if who in ('old', 'hollow', 'brack') else 1.; n = int(d * SR); up = [1, 1 + sing, 1 - sing * .5, 1 + sing * .6, 1 - sing * .7, 1 + sing * .3][k - 1]
        y = throat(d, [f * (1 + (up - 1) * .3), f * up, f * (1 + (up - 1) * .5)], [([a[0] * size, b[0] * size], 6, 1), ([a[1] * size, b[1] * size], 8, .75), (2600 * size, 7, .25), (3500 * size, 7, .12)], gr, br * .6, .006, tilt=4200) * hump(n, .45)
        on = [None, 'k', None, 't', 'm', 's'][k - 1]  # how the syllable starts
        if on in ('k', 't'): c = bp(noise(.03 * SR), 1400 if on == 'k' else 3200, 4200 if on == 'k' else 8000) * ex(T(.03), .007) * .5; y = mix((0, c), (.018, y))
        if on == 's': y = mix((0, bp(noise(.07 * SR), 4200, 9000) * hump(int(.07 * SR)) * .2), (.055, y))
        if who == 'hushed': y = hp(y, 500) * .8 + y[::-1] * .25
        return y
    return v
for w in WHO: S['v_' + w] = _voice(w); VAR['v_' + w] = 6; LOOP['v_' + w] = False
S['saw'] = S.pop('saw_'); VAR['saw'] = VAR.pop('saw_'); LOOP['saw'] = LOOP.pop('saw_')
