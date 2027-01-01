/* A* de tools/paseantes.py, en C porque son decenas de miles de caminos. Lo compila y lo llama él solo. */
#include <stdlib.h>
#include <math.h>
typedef struct { float f; int c; } N;
static N *q; static int n, cap; static float *g; static int *de; static char *ya;
static void mete(float f, int c) {
  if (n == cap) { cap = cap ? cap * 2 : 4096; q = realloc(q, cap * sizeof(N)); }
  int i = n++; while (i && q[(i - 1) / 2].f > f) { q[i] = q[(i - 1) / 2]; i = (i - 1) / 2; } q[i].f = f; q[i].c = c; }
static N saca(void) {
  N r = q[0], u = q[--n]; int i = 0;
  for (;;) { int h = 2 * i + 1; if (h >= n) break; if (h + 1 < n && q[h + 1].f < q[h].f) h++; if (q[h].f >= u.f) break; q[i] = q[h]; i = h; }
  q[i] = u; return r; }
/* coste: W*H, 0 = no se pisa. Deja en «sale» las casillas del camino, del final al principio, y devuelve cuántas son. */
int camino(const float *coste, int W, int H, int a, int b, int *sale) {
  static int tam = 0; int t = W * H;
  if (t > tam) { g = realloc(g, t * sizeof(float)); de = realloc(de, t * sizeof(int)); ya = realloc(ya, t); tam = t; }
  for (int i = 0; i < t; i++) { g[i] = 1e9f; ya[i] = 0; }
  const int dx[8] = {1, -1, 0, 0, 1, 1, -1, -1}, dy[8] = {0, 0, 1, -1, 1, -1, 1, -1}; int bx = b % W, by = b / W;
  n = 0; g[a] = 0; de[a] = -1; mete(0, a);
  while (n) {
    int c = saca().c, x = c % W, y = c / W; if (c == b) break; if (ya[c]) continue; ya[c] = 1;
    for (int k = 0; k < 8; k++) {
      int u = x + dx[k], v = y + dy[k]; if (u < 0 || v < 0 || u >= W || v >= H) continue;
      int m = v * W + u; if (ya[m] || coste[m] <= 0) continue;
      if (k > 3 && (coste[y * W + u] <= 0 || coste[v * W + x] <= 0)) continue;
      float w = g[c] + (k > 3 ? 1.42f : 1.0f) * coste[m];
      if (w < g[m]) { g[m] = w; de[m] = c; int ex = abs(u - bx), ey = abs(v - by); mete(w + (ex > ey ? ex + .42f * ey : ey + .42f * ex), m); } } }
  if (g[b] >= 1e9f) return 0;
  int l = 0; for (int c = b; c >= 0; c = de[c]) sale[l++] = c; return l; }
