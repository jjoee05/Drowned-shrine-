"""The Crooked Wand: ten cues built from one tune. Usage: music.py <cue|all> <outdir>
The Crooked Theme: a rising fourth, then a stumble - down a tritone and up a semitone (D G# A). Hollow's motif is that same stumble which never climbs back up.
Day has it in the major (G C# D), the workshop smooths it, the mission marches it, the ending finally resolves it."""
import sys
from score import *
OUT = {}
def cue(f): OUT[f.__name__] = f; return f
TH = """A4 D5 E5 | F5:2 E5 | D5 G#4 A4 | Bb4:3 , | G4 Bb4 D5 | E5:2 D5 | C5 F#4 G4 | A4:3 ,
        A4 D5 E5 | F5:2 G5 | A5 D5 F5 | G5:2 Eb5 , | D5 Bb4 G4 | C#5 E5 A4 | D5:3 | -:3"""
THC = "Dm Dm/F Bb Gm/Bb | Gm C7 C7/E A7 | Dm Bb/D Bb Eb | Gm/Bb A7 Dm Dm"
TB = """C5 F5 A5 | G5:2 F5 | E5 D5 A4 | C5:3 , | D5 F5 Bb5 | A5:2 G5 | D5 E5 F5 | E5 C#5 A4 ,"""
TBC = "F C/E Dm Am | Bb F/A Gm7 A7"
def dynm(d, t): return f"({d}) " + t
@cue
def title():
    s = Song('title', 116, 3, 60, dict(t60=2.4, pre=.03, size=1.6, sd=3), tempo=[(0, .9), (20, .96), (30, 1), (120, 1.0), (165, 1.03), (174, .9), (180, .84), (212, .97)])
    # 1-8: a music box in an empty street
    a = dynm('p', TH[:TH.index('A4 D5 E5 | F5:2 G5')])
    s.play('musicbox', mel(a, 0, 12), g=1, p=.12, rev=.55); s.play('harp', [n for n in arp(chords("Dm Dm/F Bb Gm/Bb Gm C7 C7/E A7", 3), [0, None, 2, None, 3, None], .5, 3, 57, .35, 2.5)], g=-3, p=-.3, rev=.5)
    s.play('strings', pad(chords("Dm:6 Bb:3 Gm:3 Gm:3 C7:6 A7:3", 3), 3, 52, .28), g=-6, p=-.1, rev=.6, att=.8, rel=.9, players=4, spread=.3)
    # 9-24: clarinet has the tune, the strings breathe
    c = chords(THC, 3, 24); s.play('clarinet', mel(dynm('mp', TH.replace('A5 D5 F5', '(<) A5 D5 F5 (mf)')), 24), g=2.5, p=-.22, rev=.38)
    bs, cc = oompah(c, 3, 41, 59, 3, .46); s.play('pizz', bs, g=1, p=.18, rev=.3); s.play('harp', cc, g=-7, p=.38, rev=.4)
    s.play('strings', pad(c, 4, 56, .38), g=-4.5, p=0, rev=.5, spread=.5, att=.3, rel=.5)
    s.play('celesta', mel("(p) -:9 | -:2 D6 | -:6 | -:3 | -:1 E6 C#6 | -:9 | -:2 Bb5 | -:9 | D6 A5 F5 | D5:3", 24), g=-3, p=.45, rev=.5)
    s.play('cello', mel("(mp) D3:3 | F3:2 G3 | Bb3:3 | G3:2 A3 | Bb3:3 | C4:2 Bb3 | E3:3 | A3:2 G3 , | F3:3 | D3:2 F3 | Bb3:3 | Bb3:2 G3 | G3:3 | A3:3 | D3:6", 24), g=-3, p=.3, rev=.4)
    # 25-32: the window lights come on (B), violins
    c = chords(TBC, 3, 72); s.play('violin', mel(dynm('mf', TB), 72), g=-1, p=-.32, rev=.42); s.play('strings', mel(dynm('mf', TB), 72), g=-3.5, p=-.45, rev=.5, att=.09, players=6)
    s.play('strings', pad(c, 4, 57, .5), g=-3.5, spread=.5, rev=.5, att=.25); s.play('harp', arp(c, [0, 1, 2, 3, 4, 3], .5, 3, 58, .5, 1.6, 41), g=-1.5, p=.35, rev=.42)
    s.play('horn', mel("(p) A3:3 | C4:3 | D4:3 | C4:3 , | (mp) D4:3 | C4:2 A3 | Bb3:3 | A3:3", 72), g=-5, p=.25, rev=.55); s.play('clarinet', mel("(mp) -:3 | - C5 D5 | C5:3 | -:3 | - Bb4 C5 | C5:3 | Bb4:3 | A4 G4 E4", 72), g=-2, p=-.1, rev=.4)
    # 33-48: full tune, theme in octaves, cello sings against it
    c = chords(THC, 3, 96); full = "(f) " + TH; s.play('strings', mel(full, 96), g=-1, p=-.4, rev=.45, att=.08, players=7); s.play('violin', mel(full, 96), g=-3, p=-.25, rev=.4); s.play('flute', mel("(mf) " + TH, 96, 12), g=-9, p=.1, rev=.45); s.play('celesta', mel("(mf) " + TH, 96, 12), g=-5, p=.4, rev=.45)
    bs, cc = oompah(c, 3, 38, 60, 4, .6); s.play('pizz', bs, g=2.5, p=.15); s.play('pizz', cc, g=-6, p=.35); s.play('strings', pad(c, 4, 55, .6), g=-3.5, spread=.5, rev=.45, att=.18)
    s.play('cello', mel("(f) F4:2 E4 | D4:2 C#4 | D4:3 | G3 Bb3 D4 | (<) Eb4 D4 C4 | Bb3:2 C4 | E4:3 | C#4 E4 G4 , (f) | F4:2 E4 | D4:2 Bb3 | F4:3 | G4 Eb4 Bb3 | Bb3:2 D4 | E4:2 C#4 | D4:3 | A3:3", 96), g=0, p=.35, rev=.35)
    s.play('timp', [(b, 1, near(x, 41), .4, '', 0) for b, _, _, _, x in c[::2]], g=-6, p=.1, rev=.5)
    s.play('triangle', [(96 + i * 6 + 2, 1, 60, .4, '', 0) for i in range(8)], g=-6, p=.5, rev=.5); s.play('cym', [(96, 1, 60, .35, '', 0)], g=-9, p=0, rev=.5)
    s.play('choir', pad(c[8:], 3, 65, .4), g=-8, spread=.4, rev=.7, vowel='oo')
    # 49-60: it empties again; the last bars lean back into the box
    c = chords("Bb F/A Gm7 A7 | Dm Bb Gm/Bb A7sus4 A7 Dm:9".replace('A7sus4', 'Asus4'), 3, 144); s.play('clarinet', mel("(mp) D5 F5 Bb5 | A5:2 G5 | D5 E5 F5 | E5 C#5 A4 , | (p) D5:2 E5 | F5 D5 Bb4 | G4:3 | A4:2 G4 , | E4:3 | D4:6", 144), g=2, p=-.2, rev=.45)
    s.play('strings', pad(c, 4, 55, .36), g=-4, spread=.45, rev=.6, att=.4, rel=.7); s.play('harp', arp(c[:-1], [0, 1, 2, 3, 2, 1], .5, 3, 58, .38, 1.8, 43), g=-3, p=.35, rev=.5); s.play('musicbox', mel("(p) D6 G#5 A5 | D6:6", 171), g=0, p=.12, rev=.6); s.play('pizz', bassline(c, 40, .4), g=0, p=.1)
    return s.render(-17)
DA = "D5 G5 A5 | B5:2 A5 | G5. C#5 D5 | E5:3 , | C5 E5 G5 | F#5:2 E5 | D5. G#4 A4 | C5:2 - | D5 G5 A5 | B5:2 C6 | D6 B5 G5 | E5:2 C6 , | B5 A5 G5 | F#5 A4 F#5 | G5:2 - | -:3"
DAC = "G Em G/D C | Am D7 D7 D7/F# | G Em G7/F C/E | G/D D7 G D7"
DB = "E5 B5 A5 | G5:2 F#5 | E5 B5 A5 | G5:3 , | C5 A5 G5 | F#5:2 E5 | D5. C#5 D5 | D#5:2 - | E5 B5 A5 | G5:2 A5 | B5 D6 B5 | A5:2 G5 , | E5 A5 C6 | B5 A5 F#5 | A5 F#5 D5 | C5 A4 F#4"
DBC = "Em B7/D# Em/D A7/C# | Am/C D7 G B7 | Em B7/D# G/D A7/C# | Am/C Am6 D7 D7"
@cue
def day():
    s = Song('day', 170, 3, 100, dict(t60=1.15, pre=.012, size=.9, sd=5), human=.007, tempo=[(0, .96), (8, 1), (186, 1), (191, .93), (194, 1), (242, .96), (246, .98), (293, 1), (300, .95)])
    def rhythm(txt, st, v=.5, cc=60, chord='pizz', g=-4):
        c = chords(txt, 3, st); b, k = oompah(c, 3, 41, cc, 3, v); s.play('pizz', b, g=2, p=.12, rev=.2); s.play(chord, k, g=g, p=.34 if chord == 'pizz' else -.35, rev=.25); return c
    rhythm("G G/B D7/A D7", 0); s.play('tick', [(b, .2, 60, .5 if b % 3 else .7, '', 0) for b in range(12)], g=-8, p=-.5, rev=.3, f=2300); s.play('clarinet', mel("(mp) -:6 | - D4. E4. | F#4. A4. C5.", 0), g=0, p=-.2)
    # A: celesta alone in the window
    rhythm(DAC, 12, .46); s.play('celesta', mel("(mf) " + DA, 12), g=2, p=-.12, rev=.32)
    s.play('bassoon', mel("(mp) -:9 | - G3. E3. | -:9 | -  A3. F#3. | -:9 | - C4. G3. | -:6 | G3. D3. G2.  | -:3", 12), g=-2, p=.42, rev=.25)
    # A': clarinet, celesta doing cartwheels, viola line
    c = rhythm(DAC, 60, .5); s.play('clarinet', mel("(mf) " + DA.replace('B5:2 C6', 'B5 A5 C6').replace('-:3', 'D5. F#5. A5.'), 60), g=2, p=-.25, rev=.25)
    s.play('celesta', arp(c, [None, 2, 3, 4, 3, 2], .5, 3, 76, .4, .8), g=-6, p=.4, rev=.4); s.play('strings', mel("(mp) B4:3 | E4:2 F#4 | G4:3 | C5 B4 A4 | A4:3 | C5:2 A4 | F#4:3 | A4:2 - | B4:3 | G4:2 A4 | B4:2 F4 | E4:2 G4 | D5:3 | C5:2 A4 | B4:3 | A4 B4 C5", 60), g=-4, p=.25, rev=.35, att=.09, players=4)
    s.play('tamb', [(60 + i * 3 + k, .2, 60, .35, '', 0) for i in range(16) for k in (1, 2)], g=-11, p=.5)
    # B: strings get wistful about the rent
    c = chords(DBC, 3, 108); s.play('strings', mel("(mf) " + DB, 108), g=1, p=-.35, rev=.35, att=.07, players=6); s.play('violin', mel("(mf) " + DB, 108), g=-3, p=-.22, rev=.3)
    b, k = oompah(c, 3, 40, 59, 3, .45); s.play('pizz', b, g=2, p=.12, rev=.2); s.play('harp', k, g=-6, p=.38, rev=.35); s.play('cello', mel("(mp) G3:3 | F#3:3 | G3:3 | C#4:2 E4 , | E4:3 | C4:2 A3 | B3:3 | A3:2 F#3 , | (<) G3:3 | B3:3 | D4:3 | (mf) E4:2 C#4 | C4:3 | F#4:2 E4 | D4:3 | A3:3", 108), g=-2, p=.3, rev=.3)
    s.play('flute', mel("(mp) -:9 | - G5. A5. | -:9 | - B4. D#5. | -:9 | - C#6. A5. | -:6 | -:3 | D5:.5 E5:.5 F#5:.5 A5:.5 C6:.5 D6:.5", 108), g=-4, p=.15, rev=.35)
    # A'' short: everyone, half as long
    TA = "(f) D5 G5 A5 | B5:2 C6 | D6 B5 G5 | E5:2 C6 , | B5 A5 G5 | F#5 A4 F#5 | G5. D5. G5. | -:3"; c = rhythm("G Em G7/F C/E | G/D D7 G G7", 156, .6, 62); s.play('strings', mel(TA, 156), g=0, p=-.35, rev=.3, att=.05, players=6); s.play('celesta', mel(TA, 156, 12), g=-3, p=.3, rev=.35); s.play('clarinet', mel("(mf) B4 D5 F#5 | G5:2 E5 | F5 D5 B4 | G4:2 E5 , | D5 C5 B4 | C5 F#4 A4 | B4. G4. B4. | -  F4. G4.", 156), g=0, p=-.05); s.play('triangle', [(156 + i * 3, 1, 60, .5, '', 0) for i in range(8)], g=-5, p=.5)
    # Trio in C: the bassoon has bought a hat
    tr = "C C F/A C/G | Dm G7 G7 C | C C7/Bb F/A Fm/Ab | C/G G7 C C"; c = chords(tr, 3, 180); b, k = oompah(c, 3, 45, 64, 3, .4); s.play('pizz', k, g=-3, p=.35, rev=.25); s.play('pizz', [(x, d, m - 12 if m > 43 else m, v, a, q) for x, d, m, v, a, q in b], g=0, p=.1, rev=.2)
    s.play('bassoon', mel("(f) C3. E3. G3. | C4:2 B3. | A3. D#3 E3 | G3:2 - | F3. A3. D4. | B3:2 A3. | G3. C#3 D3 | E3:2 - | C3. E3. G3. | C4:2 Bb3. | A3. C4. F4. | D4 C4 Ab3 | G3. E3. C4. | B3 A3 G3 | C4. G3. C3. | -:3", 180), g=5, p=-.1, rev=.22)
    s.play('celesta', mel("(mp) -:9 | E6:.5 D6:.5 C6. G5. | -:9 | G5. A5. B5. | -:9 | C6:.5 B5:.5 Ab5. F5. | -:9 | C6. - -", 180), g=0, p=.42, rev=.4); s.play('tick', [(180 + i * 3 + k, .2, 60, .55 if k else .8, '', 0) for i in range(16) for k in ((0, 2) if i % 2 else (0,))], g=-5, p=-.45, f=1250, dec=.03, rev=.25)
    s.play('strings', pad(c, 3, 60, .3), g=-9, spread=.4, rev=.4)
    # a rush up the stairs, and home
    s.play('strings', mel("(mf) (<) D4 E4 F#4 | A4 C5 D5 | E5 F#5 A5 | (f) C6 - -", 228), g=-1, p=-.3, att=.05, rev=.3); rhythm("D7 D7/F# D7/A D7", 228, .55); s.play('cym', [(237, 1, 60, .3, '', 0)], g=-12, swell=.0)
    c = rhythm(DAC, 240, .62, 62); s.play('strings', mel("(f) " + DA, 240), g=1, p=-.38, rev=.32, att=.05, players=7); s.play('flute', mel("(f) " + DA, 240, 12), g=-7, p=.12, rev=.35); s.play('celesta', mel("(f) " + DA, 240, 12), g=-3, p=.38, rev=.35)
    s.play('clarinet', mel("(f) B4:3 | E4 G4 B4 | C#5 G4 B4 | C5 B4 A4 , | A4 C5 E5 | C5:2 A4 | F#4. F4 F#4 | A4 F#4 D4 | B4:3 | G4 B4 E5 | F5 D5 B4 | G4:2 E5 , | D5:3 | C5:2 A4 | B4. G4. D4. | G4. - -", 240), g=0, p=-.1, rev=.25)
    s.play('bassoon', mel("(mf) G3. - G2. | E3. - B2. | D3. - G3. | C3:2 - | A2. - E3. | D3. - F#3. | D3. C#3 D3 | F#3:2 - | G3. - D3. | E3. - B2. | F3. - D3. | E3:2 - | D3. - G3. | D3. - F#3. | G3. D3. B2. | G2. - -", 240), g=0, p=.4, rev=.2)
    s.play('strings', pad(c, 3, 58, .45), g=-6, spread=.4, rev=.35); s.play('tamb', [(240 + i * 3 + k, .2, 60, .4, '', 0) for i in range(15) for k in (1, 2)], g=-9, p=.5); s.play('triangle', [(240 + i * 6, 1, 60, .5, '', 0) for i in range(8)], g=-5, p=.55)
    c = chords("Em A7 D7 D7", 3, 288); b, k = oompah(c, 3, 41, 60, 3, .5); s.play('pizz', b + k, g=-1, p=.2, rev=.25); s.play('celesta', mel("(mf) - B5. G5. | - C#6. A5. | - C6. A5. | F#5. D5. -", 288), g=0, p=-.1, rev=.35)
    return s.render(-16)
@cue
def dawn():
    s = Song('dawn', 84, 4, 40, dict(t60=1.9, pre=.02, size=1.2, sd=7), human=.012, tempo=[(0, .94), (12, 1), (60, 1), (63, .9), (66, 1), (94, 1), (96, .92), (100, 1), (154, 1), (160, .86)])
    A = "(mp) C5 F5 A5:2 | G5:1.5 F5:.5 G5:2 , | E5 D5 A4:2 | C5:4 , | D5 F5 Bb5:2 | A5:1.5 G5:.5 F5:2 , | F5 D5 Bb4:2 | C5:3 - | (<) C5 F5 A5:2 | G5:1.5 E5:.5 C#5:2 , | D5 F5 A5:2 | (mf) C6:1.5 A5:.5 F5:2 , | D5 F5 Bb5:2 | A5 G#5 F5:2 | (<) C5 A5 G5:2 | (mp) F5:3 -"
    AC = "Fadd9 C/E Dm Am7 | Bb F/A Gm7 C7 | F A7/E Dm F7/C | Bb Bdim7 F/C:2 C7:2 F"
    c = chords(AC, 4, 0); s.play('harp', arp(c, [0, 1, 2, 3, 4, 3, 2, 1], .5, 4, 58, .42, 2, 41), g=1, p=.3, rev=.4)
    s.play('celesta', mel(A.split('(<)')[0], 0), g=-1, p=-.15, rev=.45); s.play('strings', pad(c[8:], 4, 57, .34), g=-4, spread=.5, rev=.5, att=.5, rel=.6); s.play('clarinet', mel("(mp) " + "(<)".join(A.split('(<)')[1:]), 32), g=2, p=-.22, rev=.35)
    # the bench joins in: taps, a plane, a sip of tea
    s.play('tick', [(b + o, .2, 60, v, '', 0) for b in range(16, 60, 4) for o, v in ((1, .5), (2.5, .35), (3, .55))], g=-8, p=.5, f=900, dec=.035, rev=.35); s.play('shaker', [(b + o, .2, 60, .5, '', 0) for b in range(32, 62, 2) for o in (0, .5, 1, 1.5)], g=-12, p=-.5)
    s.play('pizz', bassline(c[4:], 41, .5, .9), g=1, p=.08, rev=.25)
    # middle: a thought about the rent, then a better thought
    M = "Dm Bb/D C/E F | Gm7 A7 Dm:2 Dm/C:2 Bb:2 C7:2"; c = chords(M, 4, 64); s.play('flute', mel("(mp) A5:1.5 F5:.5 D5:2 | F5:1.5 D5:.5 Bb4:2 , | G5:1.5 E5:.5 C5:2 | A4 C5 F5:2 , | (<) Bb5:1.5 A5:.5 G5 F5 | E5:1.5 C#5:.5 A4 G5 | (mf) F5:2 E5:2 | D5:2 (mp) E5 G5", 64), g=1, p=.12, rev=.42)
    s.play('strings', pad(c, 4, 57, .42), g=-2.5, spread=.5, rev=.45, att=.35); s.play('cello', mel("(mp) D3:3 E3 | D3:3 F3 | E3:3 G3 | A3:2 F3:2 , | G3:3 Bb3 | A3:2 C#3:2 | D3:2 C3:2 | Bb2:2 C3:2", 64), g=0, p=.3, rev=.35); s.play('harp', arp(c, [0, None, 2, 3, None, 3, 2, None], .5, 3, 60, .4, 2, 43), g=-1, p=.35, rev=.42)
    s.play('tick', [(b + o, .2, 60, v, '', 0) for b in range(64, 94, 4) for o, v in ((1, .4), (3, .5))], g=-9, p=.5, f=900, dec=.035, rev=.35)
    # reprise: strings take it, the clarinet answers, the workshop hums
    c = chords(AC, 4, 96); s.play('strings', mel(A.replace('(mp)', '(mf)', 1), 96), g=0, p=-.35, rev=.42, att=.12, players=6); s.play('celesta', mel(A, 96, 12), g=-6, p=.4, rev=.5); s.play('strings', pad(c, 4, 55, .42), g=-4, spread=.5, rev=.45, att=.3)
    s.play('clarinet', mel("(mp) -:2 C5 E5 | E5:2 C5:2 , | F4 A4 F5:2 | E5:2 G4:2 , | F5:2 D5:2 | C5:2 A4:2 , | -:1 F4 G4 A4 | Bb4 G4 E4:2 , | A4:2 C5:2 | C#5:2 E4 G4 | A4:2 F5:2 | Eb5:2 C5:2 , | Bb4:2 D5:2 | D5:2 B4:2 | A4:2 Bb4:2 | A4:3 -", 96), g=0, p=-.05, rev=.35)
    s.play('harp', arp(c, [0, 1, 2, 3, 4, 3, 2, 1], .5, 4, 58, .4, 2, 41), g=-1, p=.35, rev=.4); s.play('pizz', bassline(c, 41, .52, .9), g=2, p=.1, rev=.25); s.play('tick', [(b + o, .2, 60, v, '', 0) for b in range(96, 156, 4) for o, v in ((1, .5), (2.5, .35), (3, .55))], g=-8, p=.5, f=900, dec=.035, rev=.35)
    s.play('shaker', [(b + o, .2, 60, .5, '', 0) for b in range(96, 156, 2) for o in (0, .5, 1, 1.5)], g=-12, p=-.5); s.play('horn', mel("(p) -:32 | F3:4 | E3:4 | D3:4 | F3:4 , | D3:4 | D3:4 | C3:4 | F3:3 -", 96), g=-6, p=.2, rev=.55)
    return s.render(-17)
@cue
def closing():
    s = Song('closing', 92, 3, 40, dict(t60=2.1, pre=.02, size=1.2, sd=9), human=.014, tempo=[(0, .94), (24, 1), (45, .9), (48, 1), (93, .92), (96, .96), (114, .85), (120, .8)])
    A = "(mp) A4 D5 E5 | F5:2 E5 | D5 G#4 A4 | Bb4:3 , | G4 Bb4 D5 | E5:2 D5 | C5 F#4 G4 | A4:3 , | (<) A4 D5 E5 | F5:2 G5 | (mf) A5 D5 F5 | G5:2 Eb5 , | (<) D5 Bb4 G4 | C#5 E5 A4 | (mp) D5:3 | -:3"
    AC = "Dm F/C Bb Gm | Gm/Bb C7 Am7b5 D7 | Gm Bb/F Bb Eb | Gm/Bb A7 Dm Dm"; c = chords(AC, 3); 
    def lh(c, v=.36): return [x for b, d, r, p, bs in c for x in ([(b, 2.8, near(bs, 41), v * 1.1, '', 0)] + [(b + q, 1.2, m, v * .75, '', 0) for q in (1, 2) for m in voicing(p, 3, 56)])]
    s.play('piano', lh(c), g=0, p=-.1, rev=.35); s.play('piano', mel(A, 0), g=4, p=.02, rev=.38)
    s.play('strings', pad(c[8:], 3, 55, .3), g=-5, spread=.5, rev=.5, att=.5, rel=.6)
    c2 = chords("F C/E Dm Am | Bb F/A Gm7 A7 | F C/E Dm F7/C | Bb Gm A7sus4 A7".replace('A7sus4', 'Asus4'), 3, 48); s.play('piano', lh(c2, .38), g=0, p=-.1, rev=.35); s.play('cello', mel("(mf) C4 F4 A4 | G4:2 F4 | E4 D4 A3 | C4:3 , | D4 F4 Bb4 | A4:2 G4 | D4 E4 F4 | E4 C#4 A3 , | (<) C4 F4 A4 | C5:2 G4 | (f) A4 F4 D4 | Eb4:3 , | D4 F4 G4 | (<) Bb4:2 G4 | (mp) D4:3 | C#4:3", 48), g=2, p=-.2, rev=.35)
    s.play('reed', pad(c2, 3, 62, .32), g=-3, spread=.4, rev=.4); s.play('strings', pad(c2, 4, 57, .36), g=-4, spread=.5, rev=.5, att=.4); s.play('celesta', mel("(p) -:9 | - G5 E5 | -:9 | - E5 C#5 | -:9 | - A5 F5 | -:3 | -:3 | - D6 A5 | G5 E5 C#5", 48), g=-3, p=.45, rev=.5)
    # and then someone very polite comes in
    s.play('strings', [(96, 24, 38, .3, '', 0), (96, 24, 45, .26, '', 0), (102, 18, 50, .2, '', 0), (108, 12, 51, .16, '', 0)], g=-2, rev=.6, att=1.5, rel=1.5, players=4)
    s.play('celesta', mel("(mp) D5 G#4:5 | -:3 | D5 G#4:5 | (p) F5 E5 G#4:4", 98), g=2, p=.2, rev=.7); s.play('piano', [(96, 4, 38, .4, '', 0), (108, 4, 34, .36, '', 0), (117, 3, 33, .3, '', 0)], g=2, rev=.5); s.play('tick', [(96 + i, .2, 60, .5 - .2 * (i % 2), '', 0) for i in range(24)], g=-10, p=.55, f=1500, dec=.02, rev=.5)
    return s.render(-18)
@cue
def night():
    s = Song('night', 58, 4, 30, dict(t60=3.6, pre=.04, size=2.2, bright=5200, sd=11), human=.03)
    prog = chords("Dm9:8 Bbmaj7:8 Gm9:8 A7sus4:4 A7b9:4 | Dm9:8 Eb:8 Bbmaj7:4 Gm6:4 A7sus4:4 A7:4 | Dm9:8 Fmaj7:8 Ebmaj7:8 Gm6:4 A7:4 | Dm9:16 Bb:4 Asus4:4".replace('A7sus4', 'Asus4'), 4)
    s.play('strings', pad(prog, 4, 52, .3, .5), g=-1, spread=.6, rev=.6, att=1.6, rel=1.8, players=5); s.play('strings', [(b, d + .5, near(bs, 36), .3, '', 0) for b, d, r, p, bs in prog], g=-1, rev=.5, att=1.4, rel=1.6, players=3)
    s.play('harp', arp(prog, [0, None, 1, None, 2, 3, None, None, 4, None, 3, None, None, 2, None, None], .5, 4, 62, .4, 3, 45), g=1, p=.35, rev=.55)
    s.play('flute', mel("(p) -:8 | A4 D5 E5:2 | (<) F5:3 E5 | (mp) D5:1.5 G#4:.5 A4:2 | -:4 | -:4 | (p) G4 Bb4 D5:2 | E5:3 -", 0), g=2, p=-.25, rev=.6)
    s.play('cello', mel("(mp) A3 D4 E4:2 | F4:3 G4 | G4:2 Eb4:2 | Bb3:4 , | (<) D4 F4 A4:2 | G4:1.5 F4:.5 E4 D4 | (mp) E4:2 D4:2 | C#4:4", 32), g=0, p=.25, rev=.5)
    s.play('flute', mel("(mp) A5:3 F5 | E5:1.5 D5:.5 A4:2 , | C5 F5 A5:2 | G5:4 , | (<) G5:1.5 F5:.5 D5:2 | Bb4 D5 G5:2 | (p) E5 D5 Bb4:2 | A4:4", 64), g=1, p=-.3, rev=.6)
    s.play('celesta', mel("(p) -:6 A5 D6 | -:12 | -:2 F6 E6 -:2 | -:10 | -:3 G#5 A5:3 | -:9 | D6:.5 Bb5:.5 G5 -:6 | -:11 | A5 D6 E6:2 | F6:4 | -:10 | D6 G#5 A5:4 | -:8", 0), g=-1, p=.45, rev=.75)
    s.play('choir', [(96, 8, 62, .3, '', 0), (96, 8, 69, .28, '', 0), (104, 8, 65, .3, '', 0), (104, 8, 74, .24, '', 0), (112, 4, 62, .26, '', 0), (112, 4, 70, .24, '', 0), (116, 4, 64, .24, '', 0), (116, 4, 69, .24, '', 0)], g=-5, spread=.4, rev=.8, vowel='oo', att=1.2, rel=1.5)
    s.play('musicbox', mel("(p) A5 D6 E6:2 | F6:3 E6 | D6:1.5 G#5:.5 A5:4", 98), g=-3, p=.1, rev=.8); s.play('timp', [(b, 1, 38, .25, '', 0) for b in (0, 48, 64, 96)], g=-4, rev=.6)
    return s.render(-19)
@cue
def hushed():
    s = Song('hushed', 84, 4, 24, dict(t60=3.0, pre=.03, size=1.8, bright=5500, sd=13), human=.006)
    s.play('tick', [(i, .2, 60, .75 if i % 2 == 0 else .5, '', 0) for i in range(96) if not 60 <= i < 64], g=-3, p=.3, f=1450, dec=.018, rev=.4)
    s.play('pizz', mel("(mf) " + "D2. -:2 Eb2. | -:1 D2. -:2 | D2. -:1.5 Ab1:.5 A1. | -:3 Eb2. | " * 6, 0), g=5, p=0, rev=.35)
    dr = [(0, 24, (38, 45, 51)), (24, 16, (38, 44, 50)), (40, 20, (36, 43, 51)), (64, 16, (38, 45, 51, 56)), (80, 16, (33, 45, 52, 58))]
    for b, d, ms in dr: s.play('strings', [(b, d, m, .34, '', 0) for m in ms], g=-1, spread=.5, rev=.5, att=1.8, rel=1.6, players=4)
    s.play('strings', [(b, d, m, v, '', 0) for b, d, m, v in ((16, 7, 74, .3), (16, 7, 75, .28), (32, 7, 73, .32), (32, 7, 74, .3), (48, 11, 77, .4), (50, 9, 78, .38), (64, 15, 80, .36), (68, 11, 81, .36), (72, 7, 74, .34), (84, 11, 75, .3), (84, 11, 76, .3))], g=-5, spread=.7, rev=.6, trem=11, att=2.0, rel=1.2, vib=.2)
    s.play('bassclar', mel("(mf) D4 G#3:4.5 -:2.5 | F4:.5 E4:.5 G#3:4 -:3 | -:8 | (mp) D4 G#3:3 Bb3 A3:.5 G#3:4.5 , -:6 | (mf) F3:1.5 E3:.5 G#2:5 -:1 | -:8 | D4 G#3:6 -:1 | (p) D4 G#3:7", 8), g=5, p=-.3, rev=.5)
    s.play('choir', [(b, d, m, .34, '', 0) for b, d, m in ((40, 8, 50), (40, 8, 51), (44, 12, 57), (64, 12, 56), (64, 12, 62), (66, 14, 63), (80, 14, 58), (80, 14, 64))], g=-4, spread=.5, rev=.8, vowel='mm', att=1.8, rel=1.6)
    s.play('celesta', mel("(p) D6 G#5:3 | -:12 | D6 G#5:3 | -:8 | Eb6 G#5:3 | -:28 | D6 G#5:3 | -:8 | A5 Eb5:3", 12), g=0, p=.5, rev=.8); s.play('timp', [(b, 1, m, v, '', 0) for b, m, v in ((0, 38, .4), (39.5, 38, .3), (40, 38, .5), (63.5, 38, .4), (64, 38, .6), (80, 33, .45))], g=0, rev=.5)
    return s.render(-18)
def ost(cs, pat, step=.5, c=50, v=.6):
    out = []
    for b, d, r, p, bs in cs:
        base = near(r, c); k = 0; third = (p[1] - r) % 12 if len(p) > 1 else 3
        lut = {'1': 0, '3': third, '5': 7, '8': 12, 'b': 1, '7': -1, '4': 5, '6': 8, 'x': 15}
        while k * step < d - .01:
            q = pat[k % len(pat)]
            if q != '-': out.append((b + k * step, step, base + lut[q], v * (1.2 if k % 8 in (0, 3, 6) else .85), '', 0))
            k += 1
    return out
MT = "A4:1.5 D5:1.5 E5 | F5:3 E5 | D5:1.5 G#4:1.5 A4 | Bb4:4 , | G4:1.5 Bb4:1.5 D5 | E5:3 D5 | C5:1.5 F#4:1.5 G4 | A4:4 ,"
MT2 = "A4:1.5 D5:1.5 E5 | F5:3 G5 | A5:1.5 D5:1.5 F5 | G5:4 , | Bb5:1.5 A5:1.5 G5 | F5:1.5 E5:1.5 C#5 | D5:4 | -:4"
@cue
def mission():
    s = Song('mission', 134, 4, 48, dict(t60=1.8, pre=.02, size=1.3, sd=15), human=.005)
    A = "Dm Bb/D Bb Gm | Gm C7 C7 A7"; A2 = "Dm Dm/C Bb Eb | Gm A7 Dm Dm"
    c = chords("Dm:8 Dm:8 " + A + ' ' + A2, 4, 0); s.play('strings', ost(c, '1-5133b1', .5, 50, .55), g=0, p=.3, rev=.25, spicc=True); s.play('strings', ost(c[2:], '8---5---', .5, 50, .5), g=-3, p=-.3, rev=.25, spicc=True)
    s.play('pizz', [(b + o, .4, near(bs, 38), .7, '', 0) for b, d, r, p, bs in c for k in range(int(d // 4)) for o in (k * 4, k * 4 + 1.5, k * 4 + 3)], g=3, p=.1, rev=.2); s.play('bigdrum', [(b + o, 1, 60, v, '', 0) for b in range(16, 80, 4) for o, v in ((0, .55), (1.5, .35), (3, .45))], g=-5, rev=.4, f=58, dec=.35)
    s.play('clarinet', mel("(mf) " + MT, 16), g=0, p=-.2, rev=.3); s.play('bassoon', mel("(mf) " + MT, 16, -12), g=0, p=.05, rev=.3)
    s.play('horn', mel("(mf) (<) " + MT2 + " (f)", 48, -12), g=1, p=.15, rev=.42); s.play('violin', mel("(mf) (<) " + MT2 + " (f)", 48), g=-3, p=-.35, rev=.35); s.play('strings', pad(c[10:], 4, 57, .45), g=-6, spread=.5, rev=.4, att=.1); s.play('shaker', [(b * .5, .2, 60, .6 if b % 2 else .4, '', 0) for b in range(32, 160)], g=-12, p=-.4)
    # middle: into the trees, holding your breath
    B_ = "Bb:8 F/A:8 Eb:8 A7:8"; c = chords(B_, 4, 80); s.play('strings', ost(c, '1-------5---3---', .5, 50, .45), g=0, p=.3, spicc=True, rev=.3); s.play('strings', pad(c, 4, 60, .4), g=-3, spread=.6, trem=9, rev=.45, att=.8); s.play('flute', mel("(mf) D5:1.5 F5:1.5 Bb5 | A5:3 F5 , | C5:1.5 F5:1.5 A5 | G5:3 F5 , | Eb5:1.5 G5:1.5 Bb5 | (<) C6:3 Bb5 | A5:1.5 G5:1.5 E5 | (f) C#5:3 A4", 80), g=2, p=-.15, rev=.4)
    s.play('celesta', arp(c, [0, 2, 3, 2, 4, 3, 2, 1], .5, 4, 74, .36, 1), g=-5, p=.45, rev=.45); s.play('timp', mel("(mp) Bb2 -:6 F2 | A2 -:6 A2 | Eb3 -:6 Bb2 | (<) A2 - A2 - A2 A2 A2:.5 A2:.5 (f) A2", 80, -0), g=1, rev=.4); s.play('cym', [(108, 1, 60, .5, '', 0)], g=-8, swell=1.6, rev=.5)
    # everyone at once
    c = chords(A + ' ' + A2, 4, 112); s.play('strings', ost(c, '18513851', .5, 50, .7), g=1, p=.3, spicc=True, rev=.25); s.play('strings', mel("(f) " + MT + ' ' + MT2, 112), g=1, p=-.4, rev=.35, att=.05, players=7); s.play('horn', mel("(ff) " + MT + ' ' + MT2, 112, -12), g=1, p=.2, rev=.45)
    s.play('trombone', [(b, d * .9, near(r, 45), .8, '', i) for i, (b, d, r, p, bs) in enumerate(c)], g=-2, p=.35, rev=.4); s.play('trombone', [(b, d * .9, near(bs, 34), .8, '', i) for i, (b, d, r, p, bs) in enumerate(c)], g=-1, p=.4, rev=.4); s.play('strings', pad(c, 4, 60, .6), g=-5, spread=.5, rev=.4, att=.08)
    s.play('bigdrum', [(b + o, 1, 60, v, '', 0) for b in range(112, 176, 4) for o, v in ((0, .8), (1.5, .5), (3, .65))], g=-3, rev=.4, f=55, dec=.4); s.play('timp', [(b + o, 1, near(bs, 41), v, '', 0) for b, d, r, p, bs in c for o, v in ((0, .7), (1.5, .45), (3, .55))], g=-2, rev=.4)
    s.play('snare', [(b + o, .2, 60, v, '', 0) for b in range(112, 176, 4) for o, v in ((0, .5), (.5, .22), (1, .3), (1.5, .5), (2, .25), (2.5, .3), (3, .5), (3.5, .35))], g=-9, p=-.1, rev=.4); s.play('cym', [(112, 1, 60, .7, '', 0), (144, 1, 60, .6, '', 0)], g=-7, rev=.45)
    s.play('flute', mel("(f) " + "-:8 | D6:.5 F6:.5 D6:.5 A5:.5 D6:2 | -:4 | -:8 | E6:.5 G6:.5 E6:.5 C6:.5 G5:2 | A5:.5 B5:.5 C#6:.5 E6:.5 A6:2", 112), g=-6, p=0, rev=.4)
    c = chords("Dm:8 Dm:8", 4, 176); s.play('strings', ost(c, '1-5133b1', .5, 50, .5), g=0, p=.3, spicc=True, rev=.25); s.play('pizz', [(176 + k * 4 + o, .4, 38, .65, '', 0) for k in range(4) for o in (0, 1.5, 3)], g=3, p=.1); s.play('timp', [(190.5, 1, 45, .4, '', 0), (191, 1, 45, .5, '', 0), (191.5, 1, 45, .6, '', 0)], g=-1, rev=.4)
    return s.render(-16)
@cue
def dragon():
    s = Song('dragon', 150, 4, 56, dict(t60=2.6, pre=.03, size=2, sd=17), human=.005)
    riff = mel("(f) " + "C3. C3. Db3. C3. G2. - F#2 G2 | " * 1, 0, 0, .5)
    def low(st, n, tr=(0,) * 32, g=0): 
        for i in range(n): s.play('strings', [(st + i * 4 + b, d, m - 12 + tr[i % len(tr)], v, a, p) for b, d, m, v, a, p in riff], g=1 + g, p=.3, spicc=True, rev=.25); s.play('trombone', [(st + i * 4 + b, d, m - 12 + tr[i % len(tr)], v * .9, a, k) for k, (b, d, m, v, a, p) in enumerate(riff) if k in (0, 2, 4, 5)], g=-4 + g, p=.35, rev=.35)
    def drums(st, n, v=.8, g=0): s.play('bigdrum', [(st + i * 4 + o, 1, 60, v * w, '', 0) for i in range(n) for o, w in ((0, 1), (.75, .4), (1.5, .8), (2.5, .5), (3, .8), (3.5, .45))], g=-1 + g, p=-.1, spread=.3, rev=.4, f=50, dec=.45, snap=.8); s.play('tick', [(st + i * 4 + o, 1, 60, .6, '', 0) for i in range(n) for o in (1, 2, 3.25)], g=-7 + g, p=.5, f=620, dec=.03, rev=.4)
    drums(0, 8); low(0, 8, (0, 0, 0, 0, 0, 0, 1, -1)); s.play('trombone', mel("(f) -:16 | (<) C3:4 | Db3:4 | (ff) F#3:4 | G3:4", 0), g=0, p=.2, rev=.45)
    # brass state the danger: the crooked step as a threat
    P = "Cm Cm Ab Ab | Fm Fm Db G7 | Cm Cm Ab Fm | Db G7 Cm Cm"; c = chords(P, 4, 32); T_ = "G3:1.5 C4:1.5 D4 | Eb4:4 | C4:1.5 F#3:1.5 G3 | Ab3:4 , | Ab3:1.5 C4:1.5 Eb4 | F4:4 | Db4:1.5 G3:1.5 Ab3 | G3:3 B3 , | G3:1.5 C4:1.5 D4 | Eb4:3 F4 | G4:1.5 C4:1.5 Eb4 | F4:4 , | Ab4:1.5 G4:1.5 F4 | G4:2 D4:2 | C4:6 -:2"
    drums(32, 16, .9); low(32, 16, (0, 0, -4, -4, 5, 5, 1, -5, 0, 0, -4, 5, 1, -5, 0, 0)); s.play('horn', mel("(ff) " + T_, 32), g=3, p=-.2, rev=.42); s.play('trombone', mel("(f) " + T_, 32), g=0, p=.15, rev=.42); s.play('strings', pad(c, 4, 62, .6), g=-3, trem=12, spread=.6, rev=.4, att=.1)
    s.play('strings', ost(c[8:], '185x8583', .5, 60, .6), g=-3, p=-.4, spicc=True, rev=.3); s.play('cym', [(32, 1, 60, .8, '', 0), (64, 1, 60, .7, '', 0)], g=-5, rev=.45); s.play('timp', [(b + o, 1, near(bs, 40), v, '', 0) for b, d, r, p, bs in c for o, v in ((0, .85), (3, .6))], g=0, rev=.4)
    # it lands, and looks at you
    c = chords("Fm:8 Cm:8 Db:8 G7b9:8", 4, 96); s.play('choir', pad(c, 4, 62, .62), g=1, spread=.5, rev=.65, vowel='oh', att=.6, rel=.8); s.play('strings', pad(c, 3, 48, .5), g=-1, rev=.5, att=.5, spread=.3); s.play('violin', mel("(f) C5:3 Ab4 | F5:1.5 E5:.5 F5:2 , | Eb5:3 G4 | C5:1.5 F#4:1.5 G4 , | (<) Ab5:3 F5 | Eb5:1.5 Db5:1.5 C5 | (ff) B4:1.5 D5:1.5 F5 | Ab5:4", 96), g=0, p=-.3, rev=.45); s.play('cello', mel("(f) F3:2 Ab3:2 | C4:4 , | G3:2 C4:2 | Eb4:4 , | F4:2 Db4:2 | Ab3:4 | G3:2 B3:2 | D4:4", 96), g=1, p=.3, rev=.4)
    s.play('bigdrum', [(96 + i * 4 + o, 1, 60, v, '', 0) for i in range(8) for o, v in (((0, .6), (.5, .35)) if i < 6 else ((0, .8), (1, .6), (2, .8), (3, .9)))], g=0, rev=.5, f=46, dec=.6); s.play('cym', [(124, 1, 60, .8, '', 0)], g=-5, swell=1.5, rev=.4)
    # up on its back: everything, with the choir on the tune
    c = chords(P, 4, 128); drums(128, 16, 1, 1); low(128, 16, (0, 0, -4, -4, 5, 5, 1, -5, 0, 0, -4, 5, 1, -5, 0, 0), 1); s.play('choir', mel("(ff) " + T_, 128, 12), g=3, p=-.05, rev=.5, vowel='ah', att=.09, rel=.3); s.play('choir', mel("(f) " + T_, 128), g=1, p=.1, rev=.5, vowel='ah', att=.09, rel=.3); s.play('horn', mel("(ff) " + T_, 128), g=2, p=.2, rev=.4)
    s.play('strings', ost(c, '185x8583', .5, 60, .75), g=0, p=-.4, spicc=True, rev=.3); s.play('strings', pad(c, 4, 58, .65), g=-4, spread=.5, trem=12, rev=.4, att=.08); s.play('bell', [(128, 4, 60, .8, '', 0), (160, 4, 60, .8, '', 0)], g=-3, p=.4, rev=.5); s.play('cym', [(128, 1, 60, .9, '', 0), (144, 1, 60, .6, '', 0), (160, 1, 60, .8, '', 0)], g=-4, rev=.45); s.play('timp', [(b + o, 1, near(bs, 40), v, '', 0) for b, d, r, p, bs in c for o, v in ((0, .9), (1.5, .6), (3, .7))], g=0, rev=.4)
    drums(192, 8, .75); low(192, 8, (0, 0, 1, 0, 0, 0, 1, -1)); s.play('strings', mel("(mf) G5:4 | F#5:4 | G5:4 | Ab5:4 , | (<) G5:4 | Ab5:4 | B5:4 | (ff) D6:3 -", 192), g=-3, p=-.3, trem=13, rev=.45); return s.render(-15.5)
@cue
def finale():
    s = Song('finale', 140, 4, 64, dict(t60=2.4, pre=.028, size=1.8, sd=19), human=.005, tempo=[(0, 1), (126, 1), (128, .82), (158, .82), (162, 1), (254, 1), (256, .97)])
    # Hollow walks in
    s.play('tick', [(i, .2, 60, .8 if i % 2 == 0 else .55, '', 0) for i in range(32)], g=-3, p=.3, f=1450, dec=.018, rev=.4); s.play('choir', mel("(f) D4:2 G#3:6 | F4 E4 G#3:6 | D4:2 G#3:4 F3 E3 | (ff) G#3:6 -:2", 0), g=3, rev=.6, vowel='oo', att=.2, p=-.1); s.play('choir', mel("(f) D5:2 G#4:6 | F5 E5 G#4:6 | D5:2 G#4:4 F4 E4 | (ff) G#4:6 -:2", 0), g=0, rev=.6, vowel='oo', att=.2, p=.2)
    s.play('strings', [(0, 32, 38, .5, '', 0), (0, 16, 50, .4, '', 0), (16, 16, 51, .4, '', 0)], g=1, rev=.5, att=1.2); s.play('strings', ost(chords("Dm:16 Ddim:16", 4), '1--1--b-', .5, 38, .6), g=2, p=.25, spicc=True, rev=.3); s.play('bell', [(0, 4, 50, .9, '', 0), (16, 4, 50, .9, '', 0)], g=1, rev=.6, p=.3); s.play('bigdrum', [(b + o, 1, 60, v, '', 0) for b in (24, 28) for o, v in ((0, .6), (1, .5), (2, .7), (3, .8), (3.5, .9))], g=-2, rev=.4)
    # the shop fights back
    A = "Dm Bb/D Bb Gm | Gm C7 C7 A7 | Dm Dm/C Bb Eb | Gm A7 Dm A7"; c = chords(A, 4, 32); s.play('strings', ost(c, '18513851', .5, 50, .75), g=1, p=.3, spicc=True, rev=.25); s.play('horn', mel("(ff) " + MT + ' ' + MT2, 32, -12), g=2, p=.15, rev=.42); s.play('strings', mel("(f) " + MT + ' ' + MT2, 32), g=1, p=-.4, att=.05, rev=.35, players=7)
    def big(st, n, v=.85): s.play('bigdrum', [(st + i * 4 + o, 1, 60, v * w, '', 0) for i in range(n) for o, w in ((0, 1), (1.5, .7), (2.5, .5), (3, .8))], g=-1, rev=.4, spread=.3, f=52, dec=.42, snap=.8); s.play('snare', [(st + i * 4 + o, .2, 60, w, '', 0) for i in range(n) for o, w in ((0, .5), (.5, .22), (1, .32), (1.5, .5), (2, .25), (2.5, .3), (3, .5), (3.5, .4))], g=-9, rev=.4)
    big(32, 16); s.play('trombone', [(b, d * .9, near(bs, 36), .85, '', i) for i, (b, d, r, p, bs) in enumerate(c)], g=1, p=.35, rev=.4); s.play('choir', pad(c, 4, 64, .55), g=-1, spread=.5, rev=.55, vowel='ah', att=.12, rel=.3); s.play('cym', [(32, 1, 60, .8, '', 0), (64, 1, 60, .7, '', 0)], g=-5, rev=.45); s.play('timp', [(b + o, 1, near(bs, 41), v, '', 0) for b, d, r, p, bs in c for o, v in ((0, .85), (3, .6))], g=0, rev=.4); s.play('trombone', mel("(f) -:12 | D4 G#3:3 | -:12 | (ff) D4 G#3:3 | -:12 | Eb4 A3:3", 32), g=1, p=-.1, rev=.45)
    # he turns it all quiet
    c = chords("Bbm Gb Ebm F7 | Bbm Gb Cm7b5 F7", 4, 96); s.play('strings', pad(c, 4, 58, .5), g=-1, spread=.6, trem=12, rev=.45, att=.2); s.play('bassclar', mel("(ff) Bb3:1.5 E3:4.5 -:2 | Db4 C4 E3:6 | Bb3:1.5 E3:4.5 Gb3 F3 | E3:4 F3:3 -", 96), g=5, p=-.2, rev=.45); s.play('strings', ost(c, '1-1b1-17', .5, 46, .65), g=2, p=.3, spicc=True, rev=.25); big(96, 7, .7); s.play('cym', [(120, 1, 60, .7, '', 0)], g=-5, swell=2.6, rev=.5); s.play('choir', pad(c, 3, 62, .5), g=-1, spread=.4, rev=.6, vowel='oo', att=.4)
    # a twig. the first one we ever sold
    s.play('musicbox', mel("(mp) A5 D6 E6:2 | F#6:3 E6 | D6:1.5 G#5:.5 A5:2 | B5:4 , | G5 B5 D6:2 | E6:3 D6 | C#6:1.5 E#5:.5 F#5:2 | A5:4", 128), g=4, p=.1, rev=.65); s.play('strings', pad(chords("Dadd9:8 G:4 G:4 Em7:8 F#7:4 A7:4", 4, 128), 4, 57, .34), g=-2, spread=.5, rev=.6, att=1, rel=1); s.play('harp', arp(chords("Dadd9:8 G:8 Em7:8 F#7:4 A7:4", 4, 128), [0, 1, 2, 3, 4, 3, 2, 1], .5, 4, 62, .4, 2, 45), g=-1, p=.35, rev=.5); s.play('timp', [(156 + i * .25, .3, 45, .2 + i * .045, '', 0) for i in range(16)], g=1, rev=.4); s.play('cym', [(156, 1, 60, .7, '', 0)], g=-4, swell=1.9, rev=.5)
    # and the whole Lane answers, in the major
    MJ = "A4:1.5 D5:1.5 E5 | F#5:3 E5 | D5:1.5 G#4:1.5 A4 | B4:4 , | G4:1.5 B4:1.5 D5 | E5:3 D5 | C#5:1.5 G4:1.5 E5 | A4:4 , | A4:1.5 D5:1.5 E5 | F#5:3 G5 | A5:1.5 D5:1.5 F#5 | G5:2 B5:2 , | A5:1.5 F#5:1.5 D5 | E5:1.5 G5:1.5 C#5 | D5:4 | -:4"; c = chords("D Bm Bm/D G | G/B A7 A7/C# D7 | G A/G F#m Bm | Em A7 D D".replace("D7 | G A/G F#m Bm | Em A7 D D", "A7 | D D/F# D/F# G | D/A A7 D A7"), 4, 160)
    s.play('strings', mel("(ff) " + MJ, 160), g=2, p=-.4, att=.05, rev=.38, players=8); s.play('horn', mel("(ff) " + MJ, 160, -12), g=2, p=.15, rev=.42); s.play('choir', mel("(f) " + MJ, 160), g=1, p=0, rev=.5, vowel='ah', att=.09, rel=.3); s.play('celesta', mel("(f) " + MJ, 160, 12), g=-3, p=.4, rev=.4)
    s.play('strings', ost(c, '18513851', .5, 50, .75), g=0, p=.3, spicc=True, rev=.25); s.play('trombone', [(b, d * .9, near(bs, 38), .85, '', i) for i, (b, d, r, p, bs) in enumerate(c)], g=1, p=.35, rev=.4); s.play('strings', pad(c, 4, 60, .65), g=-3, spread=.5, rev=.4, att=.07); big(160, 16, .9); s.play('timp', [(b + o, 1, near(bs, 41), v, '', 0) for b, d, r, p, bs in c for o, v in ((0, .9), (1.5, .5), (3, .65))], g=0, rev=.4); s.play('cym', [(160, 1, 60, .95, '', 0), (192, 1, 60, .8, '', 0)], g=-3, rev=.45); s.play('bell', [(160, 4, 62, .8, '', 0), (176, 4, 57, .7, '', 0), (192, 4, 62, .8, '', 0)], g=-1, p=.4, rev=.5)
    s.play('trombone', mel("(f) F#3:4 | D4:3 C#4 | B3:4 | D4:4 , | D4:4 | C#4:3 B3 | A3:4 | C#4:4 , | F#3:4 | A3:4 | F#3:4 | G3:4 , | A3:4 | C#4:4 | D4:4 | C#4:4", 160), g=0, p=.05, rev=.42)
    # it isn't over: back round, darker
    c = chords("Bb C Dm Dm | Bb Gm A7 A7", 4, 224); s.play('strings', ost(c, '18513851', .5, 50, .7), g=1, p=.3, spicc=True, rev=.25); s.play('horn', mel("(f) F4:1.5 D4:1.5 Bb3 | G4:3 E4 | F4:1.5 G#3:1.5 A3 | D4:4 , | F4:1.5 D4:1.5 Bb3 | G4:3 Bb4 | A4:4 | (ff) C#4:3 -", 224), g=2, p=.15, rev=.42); s.play('strings', pad(c, 4, 60, .6), g=-3, spread=.5, trem=12, rev=.4, att=.1); big(224, 8, .85); s.play('trombone', [(b, d * .9, near(bs, 36), .85, '', i) for i, (b, d, r, p, bs) in enumerate(c)], g=1, p=.35, rev=.4)
    return s.render(-15.5)
@cue
def ending():
    s = Song('ending', 96, 3, 72, dict(t60=2.6, pre=.03, size=1.7, sd=21), human=.012, tempo=[(0, .86), (20, .92), (45, .88), (48, .96), (93, .92), (96, 1), (141, .94), (144, 1.04), (186, 1), (192, .88), (207, .75), (216, .66)])
    E_ = "A4 D5 E5 | F#5:2 E5 | D5 G#4 A4 | B4:3 , | G4 B4 D5 | E5:2 D5 | C#5 G4 E5 | A4:3 , | A4 D5 E5 | F#5:2 G5 | A5 D5 F#5 | G5:2 B5 , | A5 F#5 D5 | E5 G5 C#5 | D5:3 | -:3"; EC = "D Bm G Em | G/B A7 A7/C# F#m7 | D D7/F# D/F# G | D/A A7 D D"
    def lh(c, v=.36): return [x for b, d, r, p, bs in c for x in ([(b, 2.9, near(bs, 40), v * 1.1, '', 0)] + [(b + q * .5, 1.4, m, v * .72, '', 0) for q, m in zip((1, 2, 3, 4, 5), (lambda V: [V[0], V[1], V[2], V[1] + 0, V[0]])(voicing(p, 3, 56)))])]
    c = chords(EC, 3); s.play('piano', lh(c), g=0, p=-.12, rev=.4); s.play('piano', mel("(p) " + E_.replace('A5 D5 F#5', '(<) A5 D5 F#5 (mp)'), 0), g=4, p=.05, rev=.42); s.play('strings', pad(c[8:], 4, 57, .3), g=-4, spread=.5, rev=.55, att=.7, rel=.8)
    # names, one at a time, on a sign
    c = chords("A F#m7 Bm F#m | G D/F# Em7 A7 | A F#m7 Bm D7/C | G Gm6 D/A A7", 3, 48); B2 = "(mp) E5 A5 C#6 | B5:2 A5 | F#5 D5 B4 | C#5:3 , | (<) D5 G5 B5 | A5:2 F#5 | E5 F#5 G5 | (mf) E5 C#5 A4 , | E5 A5 C#6 | E6:2 B5 | D6 B5 F#5 | (<) A5:3 , | B5 D6 G5 | Bb5:2 G5 | (f) F#5:2 E5 | C#5 D5 E5"; s.play('violin', mel(B2, 48), g=0, p=-.3, rev=.42); s.play('strings', mel(B2, 48), g=-3, p=-.4, rev=.5, att=.14, players=5); s.play('strings', pad(c, 4, 57, .42), g=-3, spread=.5, rev=.5, att=.35); s.play('harp', arp(c, [0, 1, 2, 3, 4, 3], .5, 3, 59, .45, 1.8, 41), g=0, p=.35, rev=.45); s.play('horn', mel("(p) -:24 | A3:3 | C#4:3 | D4:2 B3 | A3:3 , | (mp) B3:2 D4 | D4:2 Bb3 | A3:3 | G3:3", 48), g=-3, p=.2, rev=.55); s.play('celesta', mel("(p) -:5 E6 | -:5 C#6 | -:5 F#6 | -:5 A6 | -:5 E6 | -:5 G#6 | -:5 D7 | -:5 E6", 48), g=0, p=.45, rev=.6)
    # full: tune in the violins, crooked step and all, cello against it, the choir at last with something to say
    c = chords(EC, 3, 96); s.play('strings', mel("(f) " + E_, 96), g=2, p=-.4, rev=.42, att=.09, players=8); s.play('violin', mel("(f) " + E_, 96), g=-3, p=-.25, rev=.4); s.play('horn', mel("(f) " + E_, 96, -12), g=-1, p=.2, rev=.5); s.play('choir', pad(c, 4, 65, .55), g=0, spread=.5, rev=.6, vowel='ah', att=.25, rel=.5); s.play('celesta', mel("(mf) " + E_, 96, 12), g=-4, p=.42, rev=.5)
    s.play('cello', mel("(f) F#4:2 E4 | D4:2 C#4 | B3 D4 F#4 | G4 F#4 E4 , | D4:2 B3 | C#4:2 E4 | G4:2 E4 | C#4 A3 C#4 , | F#4:2 A4 | C4:2 E4 | A3 D4 A4 | B4 G4 D4 , | F#4:2 A4 | G4:2 E4 | F#4 D4 A3 | D3:3", 96), g=1, p=.32, rev=.38); s.play('harp', arp(c, [0, 1, 2, 3, 4, 3], .5, 4, 60, .55, 1.6, 38), g=0, p=.38, rev=.42); s.play('strings', bassline(c, 38, .6), g=0, p=.2, rev=.4, att=.12); s.play('timp', [(b, 1, near(bs, 40), .5, '', 0) for b, _, _, _, bs in c], g=-3, rev=.5); s.play('cym', [(96, 1, 60, .6, '', 0)], g=-6, rev=.5); s.play('strings', pad(c, 4, 57, .55), g=-4, spread=.5, rev=.5, att=.2)
    c = chords(EC.replace('F#m7', 'D7'), 3, 144); EF = "(ff) " + E_.replace('D5:3 | -:3', 'D5:3 | D5:3'); s.play('strings', mel(EF, 144), g=2, p=-.4, rev=.42, att=.08, players=8); s.play('flute', mel(EF, 144, 12), g=-5, p=.1, rev=.45); s.play('choir', mel("(ff) " + E_, 144), g=2, p=0, rev=.55, vowel='ah', att=.12, rel=.4); s.play('choir', pad(c, 4, 60, .6), g=0, spread=.6, rev=.6, vowel='ah', att=.2); s.play('horn', mel("(ff) F#4:2 E4 | D4:2 C#4 | B3 D4 F#4 | G4 F#4 E4 , | D4:2 B3 | C#4:2 E4 | G4:2 E4 | C4 A3 C4 , | F#4:2 A4 | C4:2 E4 | A3 D4 A4 | B4 G4 D4 , | F#4:2 A4 | G4:2 E4 | F#4:3 | F#4:3", 144), g=2, p=.25, rev=.5)
    s.play('trombone', [(b, d * .95, near(bs, 38), .7, '', i) for i, (b, d, r, p, bs) in enumerate(c)], g=0, p=.35, rev=.45); s.play('timp', [(b + o, 1, near(bs, 40), v, '', 0) for b, _, _, _, bs in c[:14] for o, v in ((0, .75), (2, .45))], g=-1, rev=.5); s.play('harp', arp(c, [0, 1, 2, 3, 4, 5], .5, 4, 60, .6, 1.6, 38), g=0, p=.4, rev=.42); s.play('cym', [(141, 1, 60, .6, '', 0), (168, 1, 60, .7, '', 0)], g=-5, swell=1.7, rev=.5); s.play('celesta', arp(c, [4, 3, 2, 3, 2, 1], .5, 4, 79, .5, .9), g=-5, p=.45, rev=.5); s.play('strings', pad(c, 5, 57, .65), g=-3, spread=.6, rev=.5, att=.12); s.play('bell', [(144, 4, 62, .7, '', 0), (168, 4, 57, .6, '', 0), (180, 4, 62, .7, '', 0)], g=-3, p=.35, rev=.55)
    # the shop at closing time: box and one clarinet, and this time the step goes up
    s.play('musicbox', mel("(mp) A5 D6 E6 | F#6:2 E6 | D6 G#5 A5 | D6:6", 192), g=3, p=.12, rev=.6); s.play('strings', pad(chords("D:6 Bm:3 Gadd9:3 D:9", 3, 192), 4, 57, .32), g=-2, spread=.5, rev=.6, att=.8, rel=1.4); s.play('clarinet', mel("(p) F#4:3 | G4:3 | F#4:3 | E4 F#4:5", 192), g=1, p=-.2, rev=.5)
    return s.render(-17)
if __name__ == '__main__':
    import time
    which = sys.argv[1]; out = sys.argv[2]; os.makedirs(out, exist_ok=True)
    for k, f in OUT.items():
        if which not in ('all', k) and k not in which.split(','): continue
        t = time.time(); x = f(); assert np.isfinite(x).all(); np.save(f'{out}/{k}.npy', x.astype(np.float32)); wav(f'{out}/{k}.wav', x)
        print(k, f'{len(x) / SR:.1f}s', 'LUFS', round(lufs(x), 1), 'peak', round(float(np.abs(x).max()), 2), 'seam', round(float(np.abs(x[0] - x[-1]).max()), 4), f'({time.time() - t:.0f}s)', flush=True)
