// plucked string: delay line, fractional tuning (allpass), loss + brightness, stiffness (dispersion allpass), pluck position. gcc -O3 -shared -fPIC
#include <stdlib.h>
#include <math.h>
void pluck(double *out, int n, double f0, double sr, double decay, double bright, double pos, double stiff, unsigned seed, double soft) {
  double period = sr / f0;
  double g = pow(10.0, -3.0 * period / sr / decay);
  double b = bright; // 0..1 : one-zero loss filter weight
  double lp_delay = (1.0 - b) * 0.5;
  int nd = 4; double a = -stiff; double apd = 0;
  if (stiff > 0) apd = nd * (1 - stiff) / (1 + stiff); else nd = 0;
  double tot = period - lp_delay - apd - 1e-9;
  int N = (int)floor(tot - 0.3); double fr = tot - N; double c = (1 - fr) / (1 + fr);
  if (N < 4) N = 4;
  double *d = calloc(N, sizeof(double));
  double *ex = calloc(N, sizeof(double));
  srand(seed);
  double lp = 0;
  for (int i = 0; i < N; i++) { double w = 2.0 * rand() / RAND_MAX - 1; lp += soft * (w - lp); double x = (double)i / N; double tri = x < pos ? x / pos : (1 - x) / (1 - pos); ex[i] = lp * 0.55 + (tri - 0.5) * 0.9; }
  int k = (int)(pos * N); if (k < 1) k = 1;
  double mean = 0;
  for (int i = 0; i < N; i++) { d[i] = ex[i] - 0.7 * ex[(i + N - k) % N]; mean += d[i]; }
  mean /= N; for (int i = 0; i < N; i++) d[i] -= mean;
  double z1 = 0, x1 = 0, y1 = 0, dx[4] = {0}, dy[4] = {0};
  int p = 0;
  for (int i = 0; i < n; i++) {
    double y = d[p]; out[i] = y;
    double v = g * ((1 - (1 - b) * 0.5) * y + (1 - b) * 0.5 * z1); z1 = y;
    for (int j = 0; j < nd; j++) { double o = a * v + dx[j] - a * dy[j]; dx[j] = v; dy[j] = o; v = o; }
    double o = c * v + x1 - c * y1; x1 = v; y1 = o;
    d[p] = o; if (++p >= N) p = 0;
  }
  free(d); free(ex);
}
// lookahead-free smooth gain follower for the limiter
void smoothgain(double *g, int n, double rel) { double e = 1; for (int i = 0; i < n; i++) { if (g[i] < e) e = g[i]; else e += (1 - e) * rel; if (e > g[i]) e = g[i]; g[i] = e; } }
