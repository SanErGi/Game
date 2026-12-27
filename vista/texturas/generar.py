# Genera las texturas de la pradera (se repiten sin costuras). Uso: python3 generar.py <carpeta>. Necesita numpy y Pillow.
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
random.seed(4); np.random.seed(4)
N = 2048
def tile_noise(n, octavas, semilla):
    rng = np.random.default_rng(semilla); out = np.zeros((n, n)); amp = 1.0
    for c in octavas:
        g = rng.random((c, c)); t = np.arange(n) * c / n; i = t.astype(int); f = t - i; f = f*f*(3-2*f)
        a, b = i % c, (i + 1) % c
        fx, fy = f[None, :], f[:, None]
        out += amp * ((g[a][:, a]*(1-fx)+g[a][:, b]*fx)*(1-fy) + (g[b][:, a]*(1-fx)+g[b][:, b]*fx)*fy); amp *= .55
    return (out - out.min()) / (out.max() - out.min())
col = Image.new("RGB", (N, N), (52, 60, 26)); alt = Image.new("L", (N, N), 0)
dc, da = ImageDraw.Draw(col), ImageDraw.Draw(alt)
TOTAL = 9000
for k in range(TOTAL):
    t = k / TOTAL
    x, y, a = random.random()*N, random.random()*N, random.random()*math.tau
    largo, ancho = random.uniform(90, 200), random.uniform(9, 17)
    giro = random.uniform(-.7, .7)
    pts, w = [], []
    px, py = x, y
    for s in range(7):
        pts.append((px, py)); w.append(ancho*(1-(s/6)**2.2)*(.7+.3*min(1, s/2)))
        ang = a + giro*s/6; px += math.cos(ang)*largo/6; py += math.sin(ang)*largo/6
    base = .50 + .42*t + random.uniform(-.07, .07)
    seco = random.random() < .07
    c = np.array((168, 156, 92) if seco else (random.uniform(104, 134), random.uniform(142, 160), random.uniform(50, 70)))*base
    def lado(sg):
        r = []
        for s in range(7):
            q, p = pts[min(s+1, 6)], pts[max(s-1, 0)]
            d = math.hypot(q[0]-p[0], q[1]-p[1]) or 1
            r.append((pts[s][0]-sg*(q[1]-p[1])/d*w[s]/2, pts[s][1]+sg*(q[0]-p[0])/d*w[s]/2))
        return r
    L, R = lado(1), lado(-1)
    xs = [q[0] for q in pts]; ys = [q[1] for q in pts]
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            if max(xs)+ox < -20 or min(xs)+ox > N+20 or max(ys)+oy < -20 or min(ys)+oy > N+20: continue
            m = lambda P: [(u+ox, v+oy) for u, v in P]
            # Dos mitades de distinto tono: el nervio central de la hoja.
            dc.polygon(m(L+pts[::-1]), fill=tuple(int(v) for v in c*1.07))
            dc.polygon(m(R+pts[::-1]), fill=tuple(int(v) for v in c*.92))
            da.polygon(m(L+R[::-1]), fill=int(40+200*t))
def borroso(im, r):
    g = Image.fromarray(np.pad(np.asarray(im), ((64, 64), (64, 64)) + (((0, 0),) if im.mode == "RGB" else ()), mode="wrap")).filter(ImageFilter.GaussianBlur(r))
    return g.crop((64, 64, 64+N, 64+N))
h = np.asarray(borroso(alt, 3), float); amplio = np.asarray(borroso(alt, 26), float)
c = np.asarray(col, float) * np.clip(1 + (h-amplio)/255*.9, .55, 1.25)[..., None]
Image.fromarray(np.clip(c, 0, 255).astype("uint8")).resize((1024, 1024), Image.LANCZOS).save(sys.argv[1]+"/hierba_color.jpg", quality=90)
gx, gy = np.roll(h, -2, 1)-np.roll(h, 2, 1), np.roll(h, -2, 0)-np.roll(h, 2, 0)
n = np.dstack((-gx*.022, gy*.022, np.ones_like(h))); n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n*.5+.5)*255).astype("uint8")).resize((1024, 1024), Image.LANCZOS).save(sys.argv[1]+"/hierba_normal.jpg", quality=92)
m = np.dstack([tile_noise(256, o, s) for o, s in (((3, 7, 15), 1), ((5, 11, 23), 2), ((16, 32, 64), 3))])
Image.fromarray((m*255).astype("uint8")).save(sys.argv[1]+"/manchas.png")
