"""Sounds that used to borrow another one's voice (client/Audio.luau STAND_IN). A sound made here under the asked name wins by itself. Same rules as sfx.py. Owner: furnace chat."""
from sfx import *
import sfx
from sfx import _jingle, _coin, _whistle, _at, _fit, _bang
import numpy as np
# ---- the shop and the street
@snd()
def shop_bell(k): return tail(mix((0, modal(1320, 2.2, [1, 2.41, 3.9, 5.7], [1, .5, .3, .12], [.8, .4, .2, .08], 1)), (.16, modal(1335, 1.8, [1, 2.41, 3.9], [1, .5, .3], [.6, .3, .15], .7) * .6), (.36, modal(1320, 1.6, [1, 2.41], [1, .4], [.5, .25], .5) * .35)), .9, .18, 8000)
@snd()
def shop_open(k): return tail(mix((0, metal(860, .06, .8, .3) * .5), (.1, wood(210, .05, 1, .3)), (.18, stick(.6, 40, 95, 12) * .7), (.55, _jingle(1870, 6, .07) * .5), (.7, thud(100, 60, .05, .3) * .5)), .7, .16)
@snd()
def door_bell(k): return tail(mix((0, _jingle(2093, 5, .06)), (.03, metal(610, .04, .5, .2) * .2)), .6, .14, 8000)
@snd()
def whistle(k):
    d = .95; n = int(d * SR); t = T(d)[:n]; pea = .5 + .5 * saw(np.full(n, 31.) * (1 + .1 * smooth(n, 5))); e = np.clip(t / .015, 0, 1) * np.clip((d - t) / .05, 0, 1) * (1 - .9 * ((t > .24) & (t < .31)))
    return tail((sine(2350 * (1 + .02 * pea)) + .7 * sine(2790 * (1 + .02 * pea)) + bp(noise(n), 2000, 5000) * .25) * (.45 + .55 * pea) * e * .5, 1.2, .24, 7000, 1.6)
@snd()
def cat_hiss(k): d = .75; n = int(d * SR); return (bp(noise(n), 1700, 8200) * E(T(d), .03, .3) * (1 + .4 * smooth(n, 40))).view(sfx.Pad) + mix((0, throat(.5, [240, 330, 210], [([800, 1300], 5, 1), (2500, 7, .6)], .35, .7) * hump(int(.5 * SR), .6) * .35), (.6, bp(noise(.05 * SR), 900, 5000) * ex(T(.05), .01) * .8)).view(sfx.Pad)[:n]
@snd()
def hushed_reveal(k): # the shop holds its breath, then something that was never a person lets go of its shape
    d = 1.9; n = int(d * SR); a = lp(noise(n), 900) * np.linspace(0, 1, n) ** 3 * .9
    return tail(mix((0, a), (.2, stick(1.6, 60, 14, 9, 90, 1600, ((180, 50), (420, 90), (1100, 200))) * .6), (1.85, thud(75, 34, .2, 1.2) * 1.2), (1.85, throat(1.5, [150, 92, 60], [([700, 420], 4, 1), ([1500, 900], 5, .7)], .2, 1.2) * hump(int(1.5 * SR), .35)), (1.9, glow(39, 2, .7, -3)), (1.95, _jingle(3100, 5, .11) * .12)), 2., .3, 2800, 1.8)
@snd()
def hushed_die(k): d = 1.5; n = int(d * SR); return tail(mix((0, sweep(d, [(0, 1800), (1, 180)], .8) * np.linspace(1, 0, n) ** 1.5), (0, grit(d, 120, 1200, 8000, lambda u: (1 - u))), (.05, glow(50, 1.3, .6, -9))), 1.4, .26, 3200)
@snd()
def raid_bell(k): return tail(mix(*[(i * .62, bellm(131, 3.2, 1 - .06 * i, size=.8)) for i in range(4)], *[(i * .62, metal(520, .06, .8, .3) * .3) for i in range(4)]), 1.9, .26, 4000, 1.8)
@snd()
def wand_good(k): return tail(mix((0, rise(.18, 700, 4200) * .7), (.16, chord([72, 76, 79], .7, .8, harp)), (.16, glock(96, .7, .8)), (.24, glock(103, .7, .6)), (.2, choir(76, .4, .4, 'ah', 4, .06, .5) * .8)), 1., .22)
@snd()
def wand_explode(k): return tail(mix((0, rise(.12, 900, 6000)), (.11, _bang(1) * 1.1), (.3, stick(.4, 200, 60, 30) * .3), *[(R(.4, 1.5), wood(R(500, 1100), .02, .7, .12) * R(.15, .4)) for _ in range(7)], (1.2, wand_fizzle_(.6))), .6, .14)
def wand_fizzle_(d): n = int(d * SR); return sweep(d, [(0, 2600), (1, 400)], 1.2) * (np.abs(smooth(n, 28)) ** 1.5) * np.linspace(1, 0, n)
@snd()
def candle(k): return mix((0, grit(.12, 400, 2500, 9000) * .8), (.1, sweep(.5, [(0, 3500), (.2, 1200), (1, 500)], .7) * E(T(.5), .02, .12)), (.15, lp(noise(.4 * SR), 260) * hump(int(.4 * SR), 2) * .6))
@snd()
def bell_silver(k): return tail(glock(100, 2, 1) + np.asarray(glock(100.06, 2, .7)) * .8, 1.5, .3, 9000)
@snd()
def lens(k): return tail(mix((0, metal(2100, .03, .6, .12) * .3), (.05, glow(91, .5, .5, 2)), (.08, glock(98, .5, .4) * .6)), .6, .18, 9000)
# ---- fighting at night: every one short, each with its own place between low and high, so a player can tell them apart with eyes shut
@snd(3)
def whoosh(k): d = R(.26, .34); return sweep(d, [(0, 260), (R(.35, .55), R(1500, 2300)), (1, 380)], 1.2) * hump(int(d * SR), 2.2) * 1.4
@snd()
def bolt_pass(k): d = .4; n = int(d * SR); return mix((0, sweep(d, [(0, 3600), (.45, 1900), (1, 700)], 1.8) * hump(n, 3) * 1.6), (0, sine(np.interp(np.linspace(0, 1, n), [0, .4, .6, 1], [880, 860, 560, 540])) * hump(n, 3) * .3))
@snd()
def enemy_cast(k): return tail(mix((0, throat(.45, [105, 160, 120], [([500, 900], 4, 1), ([1300, 700], 5, .7)], .1, 1.2) * hump(int(.45 * SR), .7) * .7), (.3, thud(170, 60, .08, .5)), (.3, sweep(.5, [(0, 2600), (1, 400)], 1.1) * ex(T(.5), .1) * 1.4), (.3, glow(52, .5, .5, -5))), .8, .22, 3800)
@snd()
def cast(k): return tail(mix((0, rise(.1, 600, 3800) * .8), (.09, sweep(.3, [(0, 5000), (1, 900)], 1.3) * ex(T(.3), .05) * 1.4), (.09, thud(230, 95, .05, .3) * .7), (.1, glow(76, .35, .4, 3))), .5, .16)
@snd()
def cast_big(k): return tail(mix((0, rise(.3, 200, 5200) * 1.1), (.28, thud(170, 36, .24, 1.2) * 1.6), (.28, sweep(.9, [(0, 5000), (.15, 1300), (1, 200)], .7) * E(T(.9), .004, .2) * 2), (.3, chord([48, 55, 60], .9, .8, strings, att=.01)), (.3, glock(91, 1, .6) * .6)), 1.3, .24, 5000, 1.5)
@snd(2)
def bolt_hit(k): return tail(mix((0, sweep(.25, [(0, 6500), (1, 1200)], 1.2) * ex(T(.25), .03) * 1.4 + thud(R(230, 270), 95, .045, .25)), (.01, modal(R(980, 1150), .5, [1, 1.5, 2.3], [1, .6, .4], [.09, .07, .05], .8) * .4)), .45, .14)
@snd(2)
def bolt_wood(k): return tail(mix((0, wood(R(240, 300), .05, 1, .3) + hp(noise(.3 * SR), 1500) * ex(T(.3), .008)), (.02, grit(.3, 80, 1500, 7000, lambda u: (1 - u) ** 2) * .7), (0, sweep(.2, [(0, 5000), (1, 1500)]) * ex(T(.2), .03) * .7)), .4, .14)
@snd()
def hit_tick(k): return wood(2100, .01, .9, .08) + metal(4200, .02, .6, .1) * .35
@snd()
def hit_weak(k): return tail(mix((0, modal(1318, .7, [1, 1.5, 2, 3], [1, .7, .5, .3], [.14, .12, .1, .06], 1) * .7), (.05, modal(1976, .6, [1, 1.5, 2], [1, .6, .4], [.14, .1, .07], .9) * .6), (0, thud(200, 80, .05, .3))), .5, .16)
@snd()
def tell_bolt(k): d = .5; n = int(d * SR); return (glow(86, d, .8, 5)[:n] + sweep(d, [(0, 1800), (1, 5200)], 2.4) * .4) * np.linspace(.15, 1, n) ** 1.4
@snd()
def tell_blow(k): d = .55; n = int(d * SR); return stick(d, 26, 75, 10, 90, 1800, ((160, 40), (380, 80), (900, 180))) * np.linspace(.3, 1, n) + lp(noise(n), 260) * np.linspace(0, 1, n) ** 2 * .7
@snd()
def foe_down(k): return tail(mix((0, thud(120, 42, .12, .6) * 1.2), (.03, grit(.6, 90, 700, 5000, lambda u: (1 - u) ** 2) * .8), (.1, harp(55, .6, .8)), (.2, harp(62, .8, .8)), (.2, glock(86, .6, .5) * .5)), .8, .2)
@snd(loop=True)
def charge(k): d = 1.6; n = int(d * SR); t = T(d)[:n]; return sum(np.sin(P2 * f * t) * (.55 + .45 * np.sin(P2 * r * t)) * a for f, r, a in ((330, 10, .5), (331.25, 8.75, .4), (660, 12.5, .25), (990, 15, .12))) + bp(noise(n), 2200, 7000) * (.5 + .5 * np.sin(P2 * 10 * t)) * .18
@snd()
def charge_full(k): return tail(mix((0, modal(1568, .6, [1, 2, 3.01], [1, .5, .25], [.18, .12, .07], 1) * .7), (.02, sweep(.2, [(0, 2500), (1, 6500)], 2) * hump(int(.2 * SR), 2) * .5), (0, thud(180, 110, .03, .2) * .4)), .4, .14, 9000)
@snd()
def parry(k): return tail(mix((0, metal(1240, .3, 1, .9) * .8), (0, hp(noise(.1 * SR), 2500) * ex(T(.1), .006) * 1.4), (.0, thud(260, 120, .04, .2)), (.03, metal(1870, .4, .7, .9) * .4)), .8, .2, 9000)
@snd()
def slam(k): return tail(mix((0, thud(120, 34, .18, 1.) * 1.7 + lp(noise(1. * SR), 900) * ex(T(1.), .04) * 1.4), (.02, grit(.7, 110, 600, 6000, lambda u: (1 - u) ** 2) * .9)), .9, .2, 3000, 1.4)
@snd()
def ward_dead(k): return mix((0, sine(np.linspace(300, 120, int(.35 * SR))) * hump(int(.35 * SR), .6) * .5), (0, thud(150, 80, .05, .3) * .7), (.02, wand_fizzle_(.35) * .7))
@snd()
def ward_ready(k): return tail(mix((0, modal(784, .7, [1, 1.5, 2, 3], [1, .7, .5, .3], [.2, .16, .12, .08], .6) * .5), (.07, modal(1175, .7, [1, 1.5, 2], [1, .7, .4], [.22, .16, .1], .6) * .5)), .5, .16)
@snd()
def dodged(k): return tail(mix((0, sweep(.24, [(0, 900), (.4, 3200), (1, 1400)], 1.6) * hump(int(.24 * SR), 2.4)), (.08, glock(93, .4, .4) * .5)), .4, .12)
@snd()
def mend(k): return tail(mix((0, harp(67, .5, .7)), (.1, harp(74, .7, .7)), (.05, glow(62, .8, .5, 2)), (.12, choir(74, .3, .35, 'oo', 3, .12, .4))), .8, .2)
# ---- the Walking Wood
@snd()
def creak_soft(k): return stick(R(.6, .9), 24, 48, 8, 120, 1700, ((260, 50), (620, 100), (1300, 200))) * .8
@snd()
def grain_read(k): return tail(mix((0, sweep(.7, [(0, 1200), (1, 2600)], 1.8) * hump(int(.7 * SR), 1.4) * .6), *[(i * .11, wood([392, 440, 523, 587, 659][i], .14, .5, .6) * .4) for i in range(5)], (.3, glow(67, .8, .35, 2))), .9, .22)
@snd()
def chalk(k): return mix(*[(i * R(.13, .17), bp(noise(.11 * SR), 1500, 6500) * hump(int(.11 * SR), .5) * (1 + .7 * smooth(int(.11 * SR), 260)) * R(.6, 1)) for i in range(4)], (0, clay(1100, .012, .6) * .3)) * .9
@snd()
def rope(k): d = .7; return stick(d, 70, 130, 26, 250, 3200, ((480, 160), (980, 260), (1900, 500))) * .8 + grit(d, 90, 1200, 6000, lambda u: np.sin(np.pi * u)) * .4
@snd()
def rope_heave(k): return mix((0, rope(1)), (.1, throat(.35, [120, 150, 95], [([480, 420], 5, 1), (1100, 7, .5)], .06, .4) * hump(int(.35 * SR), .7) * .4), (.5, thud(90, 55, .05, .3) * .5))
@snd()
def saw_bind(k): return mix((0, bp(noise(.12 * SR), 900, 6000) * hump(int(.12 * SR), .6)), (.1, stick(.4, 300, 90, 40, 500, 4500, ((900, 80), (1700, 140), (3000, 260)))), (.48, metal(460, .25, .7, .8) * .35))
@snd()
def wedge(k): return tail(mix((0, metal(980, .09, 1, .4) * .6 + wood(320, .05, 1, .4) + thud(210, 90, .04, .4) + hp(noise(.4 * SR), 2000) * ex(T(.4), .005)), (.05, grit(.2, 60, 1500, 7000, lambda u: 1 - u) * .5)), .6, .18)
@snd(2)
def knock_wood(k): f = R(170, 230); return tail(mix((0, wood(f, .07, 1, .5) + thud(f * .8, f * .5, .04, .5) * .6), (.19, wood(f * 1.02, .06, .8, .5) * .7)), .7, .22, 3500)
@snd()
def wind_gust(k): d = 2.2; n = int(d * SR); return sweep(d, [(0, 220), (.35, 760), (.6, 520), (1, 200)], 1.2) * hump(n, 1.6) * 1.6 + grit(d, 120, 1500, 7000, lambda u: np.sin(np.pi * u) ** 2) * .35
@snd()
def tree_split(k): return tail(mix((0, stick(.7, 20, 340, 24, 120, 3000) * .8), (.65, crack(1) * 1.4), (.68, thud(150, 45, .12, .8) * 1.3), (.75, wood_crack(1)[:int(1.1 * SR)] * .6)), 1.1, .22, 4000, 1.5)
@snd()
def tree_crash(k): return tree_fall(1)[int(.9 * SR):]
@snd()
def birds_scatter(k): return tail(mix(*[(R(0, 1.1) ** 1.3, bp(noise(.06 * SR), 500, 3200) * hump(int(.06 * SR), 2) * R(.3, 1)) for _ in range(46)], *[(R(.05, .9), _whistle(R(84, 97), .07) * R(.1, .3)) for _ in range(9)], (.2, crow(3) * .4)), 1.4, .26, 6000, 1.6)
def _wight(d, f0, f1, r=.24, b=.9): n = int(d * SR); return tail(mix((0, throat(d, f0, [(f1, 4, 1), (2300, 6, .4)], r, b, tilt=3000) * hump(n, .5)), (0, stick(d, 30, 70, 14, 100, 2200) * .6)), 1.1, .24, 3500, 1.4)
@snd()
def wight_wake(k): return _wight(1.3, [70, 130, 110], [350, 800, 600])
@snd(3)
def wight_grumble(k): return _wight(R(.4, .7), [R(75, 95), R(85, 120), R(60, 75)], [420, 600, 380], .2, .5)
@snd()
def wight_cry(k): return _wight(.7, [420, 560, 300], [900, 1300, 800], .1, .4)
@snd()
def wight_die(k): return tail(mix((0, _wight(1.2, [260, 150, 60], [900, 500, 300], .3)), (.7, wood_crack(1) * .8), (1.1, grit(.8, 140, 900, 6500, lambda u: (1 - u) ** 2))), .8, .16)
@snd(loop=True)
def wight_purr(k): d = 2.; n = int(d * SR); t = T(d)[:n]; p = np.maximum(0, np.sin(P2 * 19 * t)) ** 4; return stick_loop(n, p) * (.6 + .4 * np.sin(P2 * t / 2))
def stick_loop(n, p): return (reson(p, 240, 60) * 1.2 + reson(p, 610, 110) * .5) + bp(noise(n), 200, 1200) * p * .8
@snd()
def snore_small(k): d = 1.5; n = int(d * SR); t = T(d)[:n]; e = np.where(t < .8, np.sin(np.pi * np.clip(t / .8, 0, 1)), 0); return throat(d, [92, 104, 90, 80], [(480, 5, 1), (1250, 8, .4)], .25, .7) * e * .8 + _whistle_at(n, .9) * .25
def _whistle_at(n, o): return _at(n, o, _whistle(83, .45))
