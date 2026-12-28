#!/usr/bin/env python3
"""python3 audio/build.py [--music DIR] [--only sfx]
Makes assets/audio/*.ogg and src/shared/gen/Sounds.luau from audio/sfx.py (every short sound and bed), tools/forge_sound.py, tools/bench_sound.py and the cues of audio/music.py.
--music DIR: use cues already rendered there by `python3 audio/music.py all DIR` (about four minutes of work); without it they are rendered now. Needs numpy, scipy, gcc, ffmpeg. Same input, same output.
The game plays pieces out of a few long files (at most 8, so that the upload is quick). Loudness is set here by kind, so the game's own numbers can stay near 1. Owner: furnace chat."""
import os, sys, subprocess, zlib
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); sys.path.insert(0, 'audio')
import numpy as np, sfx, sfx_own, dsp
from dsp import SR, hp, shelf, fade
from scipy.io import wavfile
A = sys.argv; OUT = 'assets/audio'; TMP = 'build/audio'; os.makedirs(OUT, exist_ok=True); os.makedirs(TMP, exist_ok=True)
# how loud (dB, loudest 60 ms, ear-weighted) and how far away it can be heard (studs): first match wins
KIND = [(('wight_purr', 'snore', 'creak_soft', 'charge', 'candle', 'chalk'), -23, 60), (('wight_die', 'wight_wake'), -14, 160), (('raid_bell', 'tree_', 'hushed_reveal', 'wand_explode', 'slam', 'cast_big'), -12, 260), (('hit_tick', 'dodged', 'ward_ready'), -20, 60), (('parry', 'hit_weak'), -14, 90), (('ui_tick', 'ui_move'), -25, 40), (('ui_',), -20, 40), (('step_carpet', 'step_grass'), -27, 45), (('step_',), -24, 55), (('cat_purr', 'clock_tick', 'heartbeat'), -26, 30), (('teacup', 'quill', 'paper', 'match', 'drip', 'rat', 'ui'), -22, 45), (('v_hushed',), -21, 60), (('v_',), -18, 60), (('amb_hush', 'amb_shop'), -31, 90), (('amb_storm', 'amb_rain'), -25, 90), (('amb_', 'murmur'), -28, 90),
        (('lathe_loop', 'core_loop', 'rune_loop', 'charge_loop', 'ember_loop'), -24, 60), (('dragon_roar', 'explode', 'tree_fall', 'thunder', 'dragon_step', 'troll_roar', 'serpent_roar', 'bell_tower'), -11, 260), (('dragon', 'troll', 'serpent', 'wight', 'phoenix', 'unicorn'), -14, 160), (('sting_',), -15, 200), (('forge_door_slam', 'forge_ptoo', 'forge_iron_ring'), -15, 70), (('forge_', 'bench_'), -19, 60), (('cast_', 'hit', 'ward', 'reveal'), -15, 120), (('coin', 'creak', 'carve', 'saw', 'flick', 'wood'), -19, 70), (('',), -16.5, 90)]
def kind(n): return next((d, r) for ks, d, r in KIND if any(n.startswith(k) for k in ks))
def ear(x): y = hp(shelf(np.asarray(x), 1500, 4.), 70, 1); b = int(.06 * SR); y = np.pad(y, (0, b)); c = np.cumsum(np.insert(y * y, 0, 0)); return 10 * np.log10(max((c[b:] - c[:-b]).max() / b, 1e-12))
def small(x):
    """a phone or a television has no real bass: where a sound lives down there, its own overtones are added, so the weight is still heard"""
    x = hp(np.asarray(x, float), 34, 2); hi = hp(x, 260, 2); r = np.sum(hi ** 2) / max(np.sum(x ** 2), 1e-12)
    if r > .3: return x
    b = dsp.lp(x, 260, 2); m = np.abs(b).max() or 1; o = hp(np.tanh(4 * b / m) + .5 * np.abs(np.tanh(3 * b / m)), 240, 2); o = dsp.lp(o, 1600, 1); return x * .8 + o * m * (.3 - r) * 5
def level(n, x):
    x = small(x); x = x * dsp.db(kind(n)[0] - ear(x)); pk = np.abs(x).max()
    if pk > .7: x = np.where(np.abs(x) > .55, np.sign(x) * (.55 + .33 * np.tanh((np.abs(x) - .55) / .33)), x)  # a sharp hit is rounded off, not turned down
    return x
def trim(x, floor=-58):
    x = x - np.mean(x); a = np.abs(x); t = a.max() * dsp.db(floor); i = np.nonzero(a > t)[0]; b, e = max(0, i[0] - int(.002 * SR)), min(len(x), i[-1] + int(.02 * SR)); return fade(x[b:e], .0015, min(.03, (e - b) / SR / 4))
def loop(x):
    """the end melts into the beginning: equal power, so the bed does not dip"""
    x = np.asarray(x, float); n = int(min(1.2, len(x) / SR * .18) * SR); k = np.linspace(0, np.pi / 2, n); y = x[:len(x) - n].copy(); y[:n] = x[:n] * np.sin(k) + x[len(x) - n:] * np.cos(k); return y
def takes():
    for n, f in sfx.S.items():
        for k in range(1, sfx.VAR[n] + 1): dsp.seed(f'{n}{k}'); yield n, k, sfx.VAR[n], f(k), sfx.LOOP.get(n, False)
    for tool, pre in (('tools/forge_sound.py', 'forge_'), ('tools/bench_sound.py', '')):  # the makers' own voices, written one by one
        if not os.path.exists(tool): continue
        d = 'build/film/snd'; os.makedirs(d, exist_ok=True); [os.remove(f'{d}/{q}') for q in os.listdir(d)]
        subprocess.run([sys.executable, tool, 'none', '--each'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for q in sorted(os.listdir(d)): sr, x = wavfile.read(f'{d}/{q}'); x = x / 32768.; yield pre + q[:-4], 1, 1, (x if x.ndim == 1 else x.mean(1)), False
def group(n, lp): return 'amb' if lp else 'sfx2' if n.startswith(('v_', 'dragon', 'troll', 'serpent', 'wight', 'phoenix', 'unicorn', 'sting', 'cast', 'thunder', 'tree', 'explode', 'bell_tower', 'levelup', 'revive', 'heal', 'curse', 'reveal')) else 'sfx1'
def ogg(name, x, q):
    p = f'{TMP}/{name}.wav'; wavfile.write(p, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16)); subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-i', p, '-c:a', 'libvorbis', '-q:a', str(q), '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', f'{OUT}/{name}.ogg']); return os.path.getsize(f'{OUT}/{name}.ogg') / 1e6
files, at, regions, variants, music = {}, {}, {}, {}, {}
GAP = np.zeros(int(.12 * SR))
def put(f, parts):
    files.setdefault(f, [np.zeros((int(.1 * SR),) + parts[0].shape[1:])]); at.setdefault(f, int(.1 * SR)); s = at[f]
    for p in parts: files[f].append(p); at[f] += len(p)
    return s
for n, k, of, x, lp in takes():
    f = group(n, lp); key = f'{n}_{k}' if of > 1 else n
    if of > 1: variants[n] = of
    if lp: x = loop(level(n, x)); e = int(.06 * SR); s = put(f, [x[-e:], x, x[:e], GAP]) + e  # a little of the other end on both sides, for a player that is a few samples late
    else: x = level(n, trim(np.asarray(x, float))); s = put(f, [x, GAP])
    regions[key] = dict(file=f, start=s / SR, len=len(x) / SR, rolloff=kind(n)[1], loop=lp)
mus = A[A.index('--music') + 1] if '--music' in A else None; CUES = [['title', 'day', 'dawn'], ['closing', 'night', 'hushed'], ['mission', 'dragon'], ['finale', 'ending']]; LOUD = dict(night=.8, hushed=.85, dawn=.9)
if '--only' not in A:
    if not mus: mus = TMP + '/cues'; subprocess.check_call([sys.executable, 'audio/music.py', 'all', mus])
    for i, cs in enumerate(CUES):
        for c in cs:
            x = np.load(f'{mus}/{c}.npy').astype(float); e = int(.06 * SR); f = f'music{i + 1}'; s = put(f, [x[-e:], x, x[:e], np.zeros((int(.3 * SR), 2))]) + e
            music[c] = dict(file=f, start=s / SR, len=len(x) / SR, vol=LOUD.get(c, 1), once=c in ('title', 'ending') and None)
size = {f: ogg(f, np.concatenate(p), 4 if f.startswith('music') else 5 if f != 'amb' else 3) for f, p in files.items()}
num = lambda v: f'{v:.4f}'.rstrip('0').rstrip('.')
L = ['--!nocheck', '-- GENERATED by audio/build.py. Do not edit. Regions are pieces of a few long files; rolloff in studs.', 'return { files = { ' + ', '.join(f'{f} = {{ len = {num(at[f] / SR)} }}' for f in files) + ' }, music = {']
L += [f'\t{c} = {{ file = "{m["file"]}", start = {num(m["start"])}, len = {num(m["len"])}, vol = {m["vol"]} }},' for c, m in music.items()]
L += ['}, variants = {'] + [f'\t{n} = {v},' for n, v in variants.items()] + ['}, regions = {'] + [f'\t{n} = {{ file = "{r["file"]}", start = {num(r["start"])}, len = {num(r["len"])}, rolloff = {r["rolloff"]}{", loop = true" if r["loop"] else ""} }},' for n, r in regions.items()] + ['} }', '']
open('src/shared/gen/Sounds.luau', 'w').write('\n'.join(L))
print(len(regions), 'pieces,', len(music), 'cues;', ', '.join(f'{f} {at[f] / SR:.0f} s {m:.1f} MB' for f, m in size.items()))
