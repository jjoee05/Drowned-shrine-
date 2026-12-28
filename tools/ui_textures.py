# Paints the surfaces the panels are made of: paper, folds, torn edges, wax, wood, brass, soft shadow. All our own, from noise. Owner: panels.
# python3 tools/ui_textures.py  -> assets/images/ui_*.png  (deploy.py uploads them; UI/Theme.luau looks fine without, and real with)
# Overlays are black or white with alpha, so one picture suits every tone. "tint" pictures are grey and take ImageColor3.
import numpy as np
from PIL import Image
from scipy import ndimage as nd
OUT = "assets/images/"
R = np.random.default_rng(312)
def noise(n, beta, m=None, ax=1.0, ay=1.0):  # tileable 1/f^beta noise, 0 mean, unit deviation; ax, ay stretch it
    m = m or n
    fy, fx = np.meshgrid(np.fft.fftfreq(m) * m * ay, np.fft.fftfreq(n) * n * ax, indexing="ij")
    f = np.sqrt(fx * fx + fy * fy); f[0, 0] = 1
    s = np.fft.fft2(R.standard_normal((m, n))) / f ** beta; s[0, 0] = 0
    v = np.real(np.fft.ifft2(s)); return v / v.std()
def blur(a, s, wrap=True): return nd.gaussian_filter(a, s, mode="wrap" if wrap else "nearest")
def save(name, a): Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png", optimize=True)
def overlay(v, dark=(58, 34, 12), light=(255, 250, 235)):  # v<0 darkens, v>0 lightens; |v| = alpha
    a = np.zeros(v.shape + (4,)); n = v < 0
    for i in range(3): a[..., i] = np.where(n, dark[i], light[i])
    a[..., 3] = np.clip(np.abs(v), 0, 1) * 255; return a
def relief(h, k, a=2.3):  # light from the upper left
    gy, gx = np.gradient(h); return -(gx * np.cos(a - 1.57) + gy * np.sin(a - 0.6)) * k
def strokes(n, count, lo, hi, curl, wid=1):  # hair-fine fibres that wrap round the tile
    a = np.zeros((n * 2, n * 2))
    from PIL import ImageDraw
    im = Image.new("L", (n * 2, n * 2), 0); d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y, t, l = R.uniform(0, n), R.uniform(0, n), R.uniform(0, 6.28), R.uniform(lo, hi); p = [(x * 2, y * 2)]
        for _ in range(9): t += R.normal(0, curl); x += np.cos(t) * l / 9; y += np.sin(t) * l / 9; p.append((x * 2, y * 2))
        for ox in (-2 * n, 0, 2 * n):
            for oy in (-2 * n, 0, 2 * n): d.line([(q[0] + ox, q[1] + oy) for q in p], fill=int(R.uniform(90, 255)), width=wid)
    return np.asarray(im.resize((n, n), Image.LANCZOS), float) / 255
# paper: laid pulp, felt marks, fibres
n = 512
pulp = noise(n, 0.55); cloud = noise(n, 1.7)
h = blur(pulp, 0.8) * 0.5 + blur(noise(n, 0.2), 1.3) * 1.2
v = relief(h, 0.10) + cloud * 0.022 + blur(pulp, 2) * 0.03
v -= strokes(n, 150, 14, 60, 0.35) * 0.20; v += strokes(n, 190, 10, 50, 0.4) * 0.22
fl = R.random((n, n)); v -= blur((fl > 0.9996).astype(float), 1.0) * 1.5
save("ui_paper", overlay(v))
# folds: opened out from a pocket. a cross of creases, a lesser one, crumple, damp, foxing. stretched over the whole sheet
n = 1024; yy, xx = np.mgrid[0:n, 0:n] / n
v = np.zeros((n, n))
def crease(pos, axis, k, w=0.0022):
    c, o = (xx, yy) if axis == 0 else (yy, xx)
    wob = blur(noise(n, 1.6), 3); line = pos + wob[n // 3, :][(o * (n - 1)).astype(int)] * 0.0016
    d = c - line; wear = 0.55 + 0.45 * np.clip(blur(noise(n, 1.2), 2), -1, 1)
    return k * wear * (np.exp(-((d + w) / w) ** 2) * 0.75 - np.exp(-((d - w * 0.7) / w) ** 2) * 0.8) + k * 0.16 * (np.exp(-np.abs(d) / 0.05) * np.sign(-d))
v += crease(0.497, 0, 0.42) + crease(0.338, 1, 0.40) + crease(0.671, 1, 0.42)
pts = R.random((34, 2)); d = np.sort(np.stack([np.hypot(xx - p[0], yy - p[1]) for p in pts]), 0)  # crumple facets
hgt = np.zeros((n, n))
for p in pts: a = R.uniform(0, 6.28); hgt += np.maximum(0, 0.12 - np.abs((xx - p[0]) * np.cos(a) + (yy - p[1]) * np.sin(a))) * np.exp(-((xx - p[0]) ** 2 + (yy - p[1]) ** 2) / 0.03)
v += relief(blur(hgt, 1.6, False), 1) * 9
damp = blur(noise(n, 2.1), 4); edge = np.minimum.reduce([xx, yy, 1 - xx, 1 - yy])
v -= np.clip(0.15 - edge * 1.5 + damp * 0.03, 0, 1) * 1.1
for cx, cy, r, k in ((0.86, 0.10, 0.16, 0.13), (0.10, 0.93, 0.2, 0.12)):  # tide marks
    q = np.hypot(xx - cx, yy - cy) + damp * 0.012; v -= k * np.exp(-((q - r) / 0.006) ** 2) + 0.05 * (q < r)
for _ in range(60): x, y, r = R.random(), R.random(), R.uniform(0.0008, 0.0035); v -= 0.28 * np.exp(-(((xx - x) ** 2 + (yy - y) ** 2) / r ** 2)) * R.uniform(0.3, 1)
save("ui_folds", overlay(v, (92, 52, 18)))
# a torn sheet, nine-slice (margins 128 of 1024): grey, takes a tint. smooth inside, all the character at the rim
wob = blur(noise(n, 1.15), 0.7) * 3.6 + blur(noise(n, 0.5), 1.0) * 1.6
e = np.minimum.reduce([xx, yy, 1 - xx, 1 - yy]) * n
cut = e - 15 + wob; al = np.clip(cut * 0.8, 0, 1)
core = np.clip((cut - 5 + blur(noise(n, 0.7), 1.2) * 1.8) / 3, 0, 1)  # the pale torn fibre, then the printed face
lum = 0.96 - 0.10 * np.exp(-cut / 26) - 0.05 * np.exp(-cut / 80)
lum = lum * core + (1.0 - 0.20 * ((xx + yy) > 1)) * (1 - core)
lum -= np.exp(-((cut - 7) / 2.6) ** 2) * 0.17; lum = np.where((yy * n > n - 40) | (xx * n > n - 40), lum - np.exp(-cut / 7) * 0.14, lum)
g = np.clip(lum, 0, 1) * 255
save("ui_sheet", np.dstack([g, g, g, al * 255]))
# soft shadow, nine-slice (margins 60 of 128)
m = np.zeros((128, 128)); m[34:94, 34:94] = 1; m = blur(m, 11, False); s = np.zeros((128, 128, 4)); s[..., 0], s[..., 1], s[..., 2] = 14, 7, 3; s[..., 3] = m / m.max() * 255; save("ui_shadow", s)
# sealing wax: a thick puddle with a pressed dish, lit from the upper left. ui_wax = tint, ui_wax_shine = the wet lights
for idx in (1, 2):
    n = 512; Y, X = (np.mgrid[0:n, 0:n] - n / 2) / (n / 2); r = np.hypot(X, Y); t = np.arctan2(Y, X)
    rim = 0.86; 
    for k in range(2, 9): rim = rim + R.normal(0, 0.036 / k ** 0.6) * np.cos(k * t + R.uniform(0, 6.28))
    for _ in range(2): a = R.uniform(-3.1, 3.1); rim = rim + 0.075 * np.exp(-((np.angle(np.exp(1j * (t - a)))) / 0.2) ** 2)
    q = r / rim; H = np.sqrt(np.clip(1 - np.clip((q - 0.72) / 0.28, 0, 1) ** 2, 0, 1)) * 0.20
    dish = 1 / (1 + np.exp(-(r - 0.60) / 0.014)); H = H * (0.55 + 0.45 * dish) + 0.03 * np.exp(-((r - 0.655) / 0.035) ** 2)
    H += blur(noise(n, 1.8), 5) * 0.004 * (r > 0.6) + blur(noise(n, 1.1), 2) * 0.0011
    H += 0.004 * np.exp(-((r - 0.53) / 0.012) ** 2)
    H = blur(H, 1.6, False); gy, gx = np.gradient(H * n / 2); N = np.dstack([-gx * 1.5, -gy * 1.5, np.ones((n, n))]); N /= np.linalg.norm(N, axis=2, keepdims=True)
    L = np.array([-0.52, -0.62, 0.58]); L /= np.linalg.norm(L); dif = np.clip(N @ L, 0, 1)
    V = np.array([0, 0, 1.0]); hv = L + V; hv /= np.linalg.norm(hv); sp = np.clip(N @ hv, 0, 1)
    ao = 1 - 0.38 * np.exp(-((r - 0.585) / 0.03) ** 2)
    lum = (0.26 + 0.92 * dif) * ao * (1 - 0.35 * np.clip((q - 0.86) / 0.14, 0, 1) * ((X + Y) > 0)) + blur(noise(n, 1.5), 3) * 0.012
    al = np.clip((1 - q) * n * 0.36, 0, 1); g = np.clip(lum, 0, 1) * 255
    save(f"ui_wax{idx}", np.dstack([g, g, g, al * 255]))
    shine = sp ** 46 * 0.75 + sp ** 9 * 0.10 + 0.14 * np.clip(N @ np.array([0.5, 0.62, 0.6]), 0, 1) ** 12
    save(f"ui_wax_shine{idx}", np.dstack([np.full((n, n), 255), np.full((n, n), 240), np.full((n, n), 226), np.clip(shine, 0, 1) * al * 255]))
# wood: long grain, pores, a knot that the grain walks round; and the same board turned upright
n = 512; yy, xx = np.mgrid[0:n, 0:n] / n
warp = noise(n, 1.9, ax=3.2, ay=0.8) * 0.018; kx, ky = 0.68, 0.36; kd = np.hypot((xx - kx) * 0.42, yy - ky)
yw = yy + warp + 0.055 * np.exp(-(kd / 0.055) ** 2) * np.sign(yy - ky)
rings = np.sin(yw * 2 * np.pi * 9 + noise(n, 2.2, ax=4) * 0.8); fine = noise(n, 0.35, ax=26, ay=0.5)
v = -0.12 * np.clip(rings, 0, 1) ** 3 + 0.04 * np.clip(-rings, 0, 1) + fine * 0.055
pores = blur((R.random((n, n)) > 0.985).astype(float), (0.35, 5.5)); v -= np.clip(pores * 11 - 0.25, 0, 1) * 0.42
v -= 0.55 * np.exp(-(kd / 0.017) ** 2) + 0.22 * np.exp(-((kd - 0.028) / 0.006) ** 2) + 0.12 * np.exp(-((kd - 0.043) / 0.005) ** 2)
v += relief(blur(fine, (0.7, 3)), 0.05); v -= strokes(n, 12, 30, 150, 0.05) * 0.16; v += strokes(n, 9, 30, 120, 0.05) * 0.14
o = overlay(v, (24, 11, 4), (255, 214, 160)); save("ui_wood", o); save("ui_wood_v", o.transpose(1, 0, 2)[:, ::-1])
# brass: brushed, scratched, thumbed, a little green where nobody polishes
v = noise(n, 0.3, ax=30, ay=0.5) * 0.045 + noise(n, 1.9) * 0.05 - strokes(n, 46, 14, 110, 0.05) * 0.26 + strokes(n, 40, 14, 120, 0.05) * 0.34
o = overlay(v, (70, 38, 6), (255, 246, 214)); pat = np.clip(blur(noise(n, 2.0), 7) - 1.1, 0, 1) * 0.35
for i, c in enumerate((52, 92, 74)): o[..., i] = o[..., i] * (1 - pat) + c * pat
o[..., 3] = np.maximum(o[..., 3], pat * 120); save("ui_brass", o)
# the shadow under a seal, soft
im = np.asarray(Image.open(OUT + "ui_wax1.png"), float)[..., 3]; s = np.zeros((512, 512, 4)); s[..., 0], s[..., 1], s[..., 2] = 14, 7, 3
s[..., 3] = np.clip(blur(im, 13, False) * 0.9, 0, 255); Image.fromarray(s.astype(np.uint8), "RGBA").resize((256, 256), Image.LANCZOS).save(OUT + "ui_wax_shadow.png", optimize=True)
# ribbon: a silk weave with a slow ripple across it
n = 256; yy, xx = np.mgrid[0:n, 0:n]
v = np.sin(xx * np.pi / 2) * np.sin(yy * np.pi / 2) * 0.05 + noise(n, 0.4, ax=1, ay=14) * 0.05 + np.sin(xx / n * 2 * np.pi * 2 + noise(n, 2.2) * 0.35) * 0.17
save("ui_cloth", overlay(v, (20, 2, 4), (255, 236, 214)))
