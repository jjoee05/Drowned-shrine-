/* A voice made of arithmetic: glottal pulses and breath through a throat of five moving resonances. Used by audio/folk_voice.py. No recording of anybody. Owner: characters. */
#include <math.h>
#include <stdlib.h>
#define P2 6.283185307179586
typedef struct { double a, b, c, y1, y2; } Res;
static void set(Res *r, double f, double bw, double sr) { double R = exp(-3.14159265 * bw / sr); r->c = -R * R; r->b = 2 * R * cos(P2 * f / sr); r->a = 1 - r->b - r->c; }
static double run(Res *r, double x) { double y = r->a * x + r->b * r->y1 + r->c * r->y2; r->y2 = r->y1; r->y1 = y; return y; }
static double rnd(unsigned *s) { *s = *s * 1664525u + 1013904223u; return (double)(*s >> 8) / 8388608.0 - 1.0; }
/* tracks: 14 rows of n steps of 1 ms: f0, voice, breath, hiss, hissF, hissBW, F1, F2, F3, B1, nasal, oq, tilt, rough */
void speak(const double *t, int n, double sr, double f4, double f5, unsigned seed, double *out, int len) {
    Res f[5] = {{0}}, nz = {0}, h1 = {0}, h2 = {0};
    double ph = 0, per = 1, jit = 0, shim = 1, lp = 0, last = 0, tl = 0;
#define G(r) (t[(r) * n + i] + (t[(r) * n + j] - t[(r) * n + i]) * q)
    for (int k = 0; k < len; k++) {
        double x = k / sr * 1000; int i = (int)x; if (i > n - 2) i = n - 2; int j = i + 1; double q = x - i; if (q > 1) q = 1;
        double f0 = G(0), av = G(1), ah = G(2), af = G(3), oq = G(11), rough = G(13);
        ph += f0 * (1 + jit) / sr;
        if (ph >= 1) { ph -= 1; jit = rnd(&seed) * (.006 + .05 * rough); shim = 1 + rnd(&seed) * (.03 + .35 * rough); }
        double g = 0; /* flow, then its slope: a soft rise and a quick shut */
        if (ph < oq) { double u = ph / oq; g = u * u * (3 - 2 * u) * (u < .78 ? 1 : (1 - (u - .78) / .22)); }
        double d = (g - last) * sr / f0 * .16; last = g;
        double no = rnd(&seed); lp += (no - lp) * .75;
        double tk = exp(-P2 * G(12) / sr); tl = d * (1 - tk) + tl * tk;
        double s = tl * av * shim + lp * ah * (.35 + .65 * (ph < oq ? 1 : .35)) * .30;
        if ((k & 31) == 0) {
            double b1 = G(9); set(&f[0], G(6), b1, sr); set(&f[1], G(7), 80 + G(7) * .025, sr); set(&f[2], G(8), 130 + G(8) * .02, sr); set(&f[3], f4, 230, sr); set(&f[4], f5, 300, sr);
            set(&nz, 270, 90, sr); set(&h1, G(4), G(5), sr); set(&h2, G(4) * 1.45, G(5) * 1.5, sr);
        }
        double y = s, nn = G(10); y = y * (1 - nn * .72) + run(&nz, s) * nn * .9;
        for (int m = 0; m < 5; m++) y = run(&f[m], y);
        double hs = no * af; y += (run(&h1, hs) * 1.3 + run(&h2, hs) * .6) * .9;
        out[k] = y;
    }
}
