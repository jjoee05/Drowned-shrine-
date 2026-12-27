# Draws the game's reading font from skeleton strokes, the same way letters.js cuts the big carved capitals.
# Run: python3 web/src/ui/make-font.py   Needs fontTools. Writes font.js. No other font was used.
import re, math, base64, io, os, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
HERE = os.path.dirname(os.path.abspath(__file__)); G = {}
for m in re.finditer(r"""(?:^|[\s,{])(?:([A-Z])|'(.)'|"(.)"): \[(\d+), ((?:'[^']*'(?:, )?)+)\]""", open(HERE + '/letters.js').read()):
    G[m[1] or m[2] or m[3]] = (int(m[4]), re.findall(r"'([^']*)'", m[5]))
LOW = {
 'a': (62, ['M12 48C22 33 49 34 49 58L49 100', 'M49 65C22 62 8 70 9 84C11 105 41 103 49 85']), 'b': (70, ['M12 -4L12 100', 'M12 54C26 30 62 34 62 69C62 106 24 107 12 86']),
 'c': (58, ['M52 49C40 32 8 34 8 69C8 105 42 106 54 88']), 'd': (70, ['M58 -4L58 100', 'M58 54C44 30 8 34 8 69C8 106 46 107 58 86']),
 'e': (64, ['M10 73L56 62', 'M56 62C54 28 8 28 8 69C8 107 44 107 57 88']), 'f': (42, ['M42 1C27 -9 19 2 19 18L19 100', 'M4 40L38 40']),
 'g': (70, ['M58 38L58 106C58 131 24 135 11 121', 'M58 54C44 30 8 34 8 68C8 105 46 105 58 85']), 'h': (68, ['M12 -4L12 100', 'M12 58C24 32 56 31 56 60L56 100']),
 'i': (24, ['M12 38L12 100', '*12 15']), 'j': (28, ['M16 38L16 108C16 125 6 129 -5 124', '*16 15']), 'k': (60, ['M12 -4L12 100', 'M52 38L14 75', 'M27 64L56 100']), 'l': (24, ['M12 -4L12 100']),
 'm': (98, ['M12 38L12 100', 'M12 58C22 32 49 31 49 60L49 100', 'M49 58C59 32 86 31 86 60L86 100']), 'n': (68, ['M12 38L12 100', 'M12 58C24 32 56 31 56 60L56 100']),
 'o': (76, ['M38 38C-2 38 -2 100 38 100C78 100 78 38 38 38']), 'p': (70, ['M12 38L12 130', 'M12 54C26 30 62 34 62 69C62 106 24 107 12 86']), 'q': (70, ['M58 38L58 130', 'M58 54C44 30 8 34 8 69C8 106 46 107 58 86']),
 'r': (46, ['M12 38L12 100', 'M12 62C18 41 30 36 44 41']), 's': (54, ['M46 48C36 32 8 34 10 53C12 72 48 64 48 84C48 105 14 106 6 90']), 't': (44, ['M20 14L20 82C20 101 32 104 42 97', 'M4 40L39 40']),
 'u': (68, ['M12 38L12 78C12 107 44 106 56 82', 'M56 38L56 100']), 'v': (60, ['M4 38L30 100', 'M56 38L30 100']), 'w': (90, ['M4 38L25 100', 'M45 43L25 100', 'M45 43L65 100', 'M86 38L65 100']), 'x': (58, ['M6 38L52 100', 'M52 38L6 100']),
 'y': (62, ['M5 38L31 99', 'M57 38L31 99C24 118 16 129 3 126']), 'z': (54, ['M7 40L48 40', 'M48 40L6 98', 'M6 98L50 98'])}
MORE = {
 '0': (66, ['M33 0C-7 0 -7 100 33 100C73 100 73 0 33 0']), '1': (50, ['M30 0L30 100', 'M30 1L10 17']), '2': (64, ['M8 21C14 -8 57 -6 54 27C52 49 24 70 6 98', 'M6 98L58 98']), '3': (62, ['M8 14C18 -7 54 -4 52 24C50 44 34 48 22 48', 'M22 48C67 46 66 105 26 100C16 99 8 94 5 86']),
 '4': (66, ['M46 0L4 70', 'M4 70L62 70', 'M46 0L46 100']), '5': (62, ['M53 2L14 2', 'M14 2L11 45', 'M11 45C26 34 58 38 57 68C56 105 16 107 5 88']), '6': (64, ['M50 3C20 10 6 40 8 70C10 111 58 109 57 70C56 38 18 36 9 64']), '7': (60, ['M5 2L56 2', 'M56 2L22 100']),
 '8': (64, ['M32 0C4 0 2 46 32 47C62 46 60 0 32 0', 'M32 47C-4 48 -4 100 32 100C68 100 68 48 32 47']), '9': (64, ['M14 97C44 90 58 60 56 30C54 -11 6 -9 7 30C8 62 46 64 55 36']),
 '.': (20, ['*10 93']), ',': (22, ['^12 86 5 117']), ':': (22, ['*11 52', '*11 93']), ';': (22, ['*12 52', '^12 86 5 117']), '!': (24, ['M12 0L12 68', '*12 93']), '?': (54, ['M6 16C14 -7 50 -4 48 24C46 44 26 46 26 68', '*26 93']),
 "'": (20, ['^10 -2 9 30']), '\u2019': (20, ['^12 -2 6 30']), '\u2018': (20, ['^14 28 7 -4']), '\u201c': (38, ['^14 28 7 -4', '^32 28 25 -4']), '\u201d': (38, ['^12 -2 6 30', '^30 -2 24 30']), '"': (36, ['^11 -2 10 30', '^27 -2 26 30']),
 '-': (42, ['M6 62L36 62']), '\u2013': (58, ['M4 62L54 62']), '\u2014': (90, ['M4 62L86 62']), '/': (48, ['M42 -4L6 108']), '+': (62, ['M31 32L31 88', 'M4 60L58 60']), '=': (60, ['M6 48L54 48', 'M6 72L54 72']), '\u00d7': (56, ['M9 40L47 80', 'M47 40L9 80']),
 '(': (32, ['M27 -8C2 24 2 84 27 116']), ')': (32, ['M5 -8C30 24 30 84 5 116']), '%': (92, ['M74 0L18 100', 'M22 2C2 2 2 46 22 46C42 46 42 2 22 2', 'M70 54C50 54 50 98 70 98C90 98 90 54 70 54']), '\u00b7': (24, ['*12 60']), '\u2022': (30, ['*15 60']), '\u2026': (76, ['*10 93', '*38 93', '*66 93']), '\u2039': (34, ['M27 38L8 64', 'M8 64L27 90']), '\u203a': (34, ['M7 38L26 64', 'M26 64L7 90'])}
K, UPM, LIFT = 7.15, 1000, 6
def low(y): return y if y > 100 else 100 - (100 - y) * (62 + LIFT) / 62 if y >= 38 else -4 + (y + 4) * (36 - LIFT) / 42
def points(d, fy):
    out = []; x = y = 0
    for op, args in re.findall(r'([MLC])([^MLC]*)', d):
        n = [float(v) for v in args.split()]
        if op == 'M': x, y = n; out.append((x, fy(y)))
        elif op == 'L':
            for i in range(1, 9): out.append((x + (n[0] - x) * i / 8, fy(y + (n[1] - y) * i / 8)))
            x, y = n
        else:
            a, b, c, e, f, g = n
            for i in range(1, 23):
                t = i / 22; u = 1 - t; out.append((u**3 * x + 3*u*u*t*a + 3*u*t*t*c + t**3 * f, fy(u**3 * y + 3*u*u*t*b + 3*u*t*t*e + t**3 * g)))
            x, y = f, g
    return out
def strokes(d, bold, fy):
    if d[0] == '*': x, y = map(float, d[1:].split()); r = 9.2 * (1 + (bold - 1) * 0.6); y = fy(y); return [[(x, y - r), (x - r * 0.88, y), (x, y + r), (x + r * 0.88, y)]]
    if d[0] == '^': a, b, c, e = map(float, d[1:].split()); h = 8 * (1 + (bold - 1) * 0.6); return [[(a - h, b), (c, e), (a + h, b)] if e > b else [(a + h, b), (c, e), (a - h, b)]]
    p = points(d, fy); run = [0]
    for i in range(1, len(p)): run.append(run[-1] + math.dist(p[i], p[i-1]))
    closed = math.dist(p[0], p[-1]) < 0.5; L = []; R = []
    for i, q in enumerate(p):
        a, b = p[max(0, i-1)], p[min(len(p)-1, i+1)]
        if closed and i in (0, len(p)-1): a, b = p[-2], p[1]
        dx, dy = b[0]-a[0], b[1]-a[1]; l = math.hypot(dx, dy) or 1; end = min(run[i], run[-1]-run[i])
        w = (7.4 + 6.6 * (abs(dy)/l) ** 1.3 + (0 if closed else 7 * max(0, 1 - end/20) ** 2)) * bold / 2; nx, ny = -dy/l*w, dx/l*w
        L.append((q[0]+nx, q[1]+ny)); R.append((q[0]-nx, q[1]-ny))
    return [L[:-1], R[:0:-1]] if closed else [L + R[::-1]]
def build(bold, style):
    space = 8.5; names, cmap, glyphs, adv = ['.notdef', 'space'], {32: 'space', 160: 'space'}, {}, {}
    pen = TTGlyphPen(None); glyphs['.notdef'] = pen.glyph(); glyphs['space'] = TTGlyphPen(None).glyph(); adv['.notdef'] = 300; adv['space'] = round(35 * K)
    alls = {k: (v, lambda y: y) for k, v in {**G, **MORE}.items()}; alls.update({k: (v, low) for k, v in LOW.items()})
    for ch, ((w, ds), fy) in alls.items():
        n = 'uni%04X' % ord(ch); pen = TTGlyphPen(None)
        for d in ds:
            for c in strokes(d, bold, fy):
                pts = [(round((x + space / 2) * K), round((100 - y) * K)) for x, y in c]; pen.moveTo(pts[0]); [pen.lineTo(q) for q in pts[1:]]; pen.closePath()
        g = pen.glyph(); 
        if g.numberOfContours > 0: g.flags[0] |= 0x40 # strokes overlap on purpose
        names.append(n); cmap[ord(ch)] = n; glyphs[n] = g; adv[n] = round((w + space + (bold - 1) * 9) * K)
    fb = FontBuilder(UPM, isTTF=True); fb.setupGlyphOrder(names); fb.setupCharacterMap(cmap); fb.setupGlyf(glyphs)
    gt = fb.font['glyf']; fb.setupHorizontalMetrics({n: (adv[n], getattr(gt[n], 'xMin', 0) or 0) for n in names}); fb.setupHorizontalHeader(ascent=940, descent=-260)
    fb.setupNameTable({'familyName': 'Shrine', 'styleName': style}); fb.setupOS2(sTypoAscender=940, sTypoDescender=-260, usWinAscent=1000, usWinDescent=300, sxHeight=round(68*K), sCapHeight=round(100*K)); fb.setupPost()
    u = lambda c: 'uni%04X' % ord(c); pairs = []
    for left, right, v in [('T', 'aceogqsu', -70), ('T', 'mnprvwxyz', -46), ('V', 'aceogqs', -46), ('W', 'aceogqs', -30), ('Y', 'aceogqsu', -64), ('F', 'aeo.,', -34), ('P', 'aeo.,', -34), ('L', 'TVWYy\u2019', -56), ('A', 'TVWYvwy\u2019', -46), ('rvwy', '.,', -44), ('r', 'aceogdq', -12), ('k', 'aceogdq', -16), ('f', 'aceogdq', -10)]:
        for a in left:
            for b in right: pairs.append(f'pos {u(a)} {u(b)} {v};')
    from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
    addOpenTypeFeaturesFromString(fb.font, 'feature kern {\n' + '\n'.join(pairs) + '\n} kern;')
    if len(sys.argv) > 1: fb.font.save(f'{sys.argv[1]}/Shrine-{style}.ttf')
    fb.font.flavor = 'woff'; o = io.BytesIO(); fb.font.save(o); return base64.b64encode(o.getvalue()).decode()
r, b = build(1, 'Regular'), build(1.3, 'Bold')
open(HERE + '/font.js', 'w').write("// Made by make-font.py from this game's own strokes. Do not edit by hand.\nconst face = (w, d) => `@font-face{font-family:Shrine;font-weight:${w};font-display:block;size-adjust:107%;src:url(data:font/woff;base64,${d}) format('woff')}`;\nexport const FONT = face('100 500', '" + r + "') + face('600 900', '" + b + "');\n")
print('letters', len(G), 'size', len(r) // 1024, len(b) // 1024, 'KB')
