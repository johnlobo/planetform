# Uso: python3 tools/texturas/suelo.py textures/suelo  (necesita numpy, pillow y scipy)
# Genera texturas de suelo estilizadas y repetibles (sin costuras).
# R = brillo del detalle (0,5 = sin cambio), G/B = normal (x, y), A = altura.
import numpy as np, sys
from PIL import Image
from scipy.spatial import cKDTree
N = 512
rng = np.random.default_rng(7)
yy, xx = np.mgrid[0:N, 0:N] / N

def norm(a):
    a = a - a.min(); return a / (a.max() + 1e-9)

def fbm(beta, lo=1, seed=0):
    r = np.random.default_rng(seed)
    f = np.fft.fftfreq(N) * N
    k = np.sqrt(f[None, :] ** 2 + f[:, None] ** 2)
    k[0, 0] = 1
    amp = k ** (-beta / 2) * (k >= lo)
    ph = np.exp(2j * np.pi * r.random((N, N)))
    return norm(np.real(np.fft.ifft2(amp * ph)))

def voronoi(n, seed=0, jitter_warp=None):
    r = np.random.default_rng(seed)
    pts = r.random((n, 2))
    t = cKDTree(pts, boxsize=1.0)
    q = np.stack([yy.ravel(), xx.ravel()], 1)
    if jitter_warp is not None:
        q = (q + jitter_warp.reshape(-1, 2)) % 1.0
    d, i = t.query(q, k=2)
    return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), i[:, 0].reshape(N, N)

def warp(amount, seed):
    a = fbm(2.6, seed=seed) - 0.5; b = fbm(2.6, seed=seed + 1) - 0.5
    return np.stack([a, b], -1) * amount

def pebbles(count, rmin, rmax, seed):
    # Piedrecitas redondeadas: devuelve altura (0..1) y máscara.
    r = np.random.default_rng(seed)
    h = np.zeros((N, N)); m = np.zeros((N, N))
    for _ in range(count):
        cx, cy = r.random(2) * N
        rad = r.uniform(rmin, rmax)
        sq = r.uniform(0.6, 1.0); ang = r.uniform(0, np.pi)
        R = int(rad * 1.3) + 2
        ix = (np.arange(int(cx) - R, int(cx) + R)) % N
        iy = (np.arange(int(cy) - R, int(cy) + R)) % N
        gx, gy = np.meshgrid(np.arange(int(cx) - R, int(cx) + R) - cx, np.arange(int(cy) - R, int(cy) + R) - cy)
        u = gx * np.cos(ang) + gy * np.sin(ang); v = (-gx * np.sin(ang) + gy * np.cos(ang)) / sq
        d = np.sqrt(u * u + v * v) / rad
        dome = np.sqrt(np.clip(1 - d * d, 0, 1))
        sub = h[np.ix_(iy, ix)]
        h[np.ix_(iy, ix)] = np.maximum(sub, dome * r.uniform(0.6, 1.0))
        m[np.ix_(iy, ix)] = np.maximum(m[np.ix_(iy, ix)], (d < 1).astype(float))
    return h, m

def normal(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-dx, -dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n

def save(name, albedo, h, strength):
    n = normal(h, strength)
    img = np.stack([np.clip(albedo, 0, 1), n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, norm(h)], -1)
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(sys.argv[1] + f"/{name}.png")
    # Vista previa: detalle iluminado desde arriba a la izquierda.
    light = np.array([-0.5, -0.5, 0.7]); light /= np.linalg.norm(light)
    lit = np.clip((n @ light), 0, 1) * 0.6 + 0.4
    prev = np.clip(albedo * 2 * lit, 0, 1)
    Image.fromarray((prev * 255).astype(np.uint8)).save(sys.argv[1] + f"/prev_{name}.png")

def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)

# Llanura de polvo: grano fino, piedrecitas y alguna grieta suave.
grain = fbm(0.6, seed=1); soft = fbm(2.2, seed=2)
ph, pm = pebbles(160, 3, 9, 3)
f1, f2, _ = voronoi(14, 4, warp(0.05, 5))
crack = 1 - smooth(0.0, 0.012, f2 - f1)
h = 0.25 * soft + 0.08 * grain + 0.5 * ph - 0.25 * crack
alb = 0.5 + 0.10 * (grain - 0.5) + 0.12 * (soft - 0.5) + 0.06 * ph - 0.10 * pm * (1 - ph) - 0.12 * crack
save("polvo", alb, h, 6)

# Desierto de óxido: costra cuarteada en placas pequeñas con bordes algo levantados.
f1, f2, cid = voronoi(130, 6, warp(0.025, 7))
edge = f2 - f1
plate = smooth(0.0, 0.02, edge)
curl = 1 - smooth(0.0, 0.05, edge)
crack = 1 - smooth(0.0, 0.006, edge)
cellv = np.random.default_rng(8).random(130)[cid]
grain = fbm(0.7, seed=9)
h = 0.5 * plate + 0.15 * curl * plate + 0.08 * grain
alb = 0.5 + 0.05 * (cellv - 0.5) + 0.08 * (grain - 0.5) - 0.2 * crack + 0.04 * curl * plate
save("oxido", alb, h, 5)

# Campo de hielo: ondulaciones suaves e irregulares (sin rayas regulares que
# de lejos se ven como líneas), escarcha y fracturas finas.
soft = fbm(2.4, seed=14)
swell = fbm(2.0, lo=2, seed=26)
f1, f2, _ = voronoi(9, 11, warp(0.04, 12))
frac = 1 - smooth(0.0, 0.004, f2 - f1)
spark = (fbm(0.0, seed=13) > 0.82).astype(float)
h = 0.25 * swell + 0.25 * soft - 0.2 * frac
alb = 0.5 + 0.03 * (swell - 0.5) + 0.07 * (soft - 0.5) - 0.12 * frac + 0.08 * spark
save("hielo", alb, h, 3)

# Salar: costra de sal en placas poligonales con bordes levantados y granos claros.
f1, f2, cid = voronoi(45, 30, warp(0.03, 31))
edge = f2 - f1
ridge = 1 - smooth(0.0, 0.035, edge)
seam = 1 - smooth(0.0, 0.006, edge)
cellv = np.random.default_rng(32).random(45)[cid]
grain = fbm(0.4, seed=33)
h = 0.3 + 0.35 * ridge + 0.1 * (cellv - 0.5) + 0.06 * grain - 0.1 * seam
alb = 0.5 + 0.05 * (cellv - 0.5) + 0.07 * (grain - 0.5) + 0.05 * ridge - 0.08 * seam
save("sal", alb, h, 5)

# Mesetas de basalto: grava oscura angulosa.
f1, f2, cid = voronoi(600, 15, warp(0.01, 16))
edge = f2 - f1
stone = smooth(0.0, 0.01, edge)
cellv = np.random.default_rng(17).random(600)[cid]
grain = fbm(0.5, seed=18)
dome = smooth(0.0, 0.03, edge)
h = stone * (0.3 + 0.3 * dome) + 0.05 * grain
alb = 0.5 + 0.08 * (cellv - 0.5) - 0.13 * (1 - stone) + 0.06 * (grain - 0.5)
save("basalto", alb, h, 5)

# Roca (laderas, con proyección triplanar): estratos y grietas.
wp = warp(0.12, 19)
strata = 0.5 + 0.5 * np.sin(2 * np.pi * (yy * 7 + wp[..., 0] * 3))
band = np.floor((yy + wp[..., 1] * 0.4) * 11) / 11
f1, f2, _ = voronoi(18, 20, warp(0.06, 21))
crack = 1 - smooth(0.0, 0.01, f2 - f1)
rough = fbm(1.4, seed=22)
h = 0.3 * strata + 0.3 * rough + 0.2 * band - 0.4 * crack
alb = 0.5 + 0.08 * (strata - 0.5) + 0.12 * (rough - 0.5) + 0.06 * (band - 0.5) - 0.2 * crack
save("roca", alb, h, 6)

# Nieve: montículos suaves y brillo.
soft = fbm(2.8, seed=23); spark = (fbm(0.0, seed=24) > 0.85).astype(float)
h = soft + 0.03 * fbm(0.8, seed=25)
alb = 0.5 + 0.06 * (soft - 0.5) + 0.05 * spark
save("nieve", alb, h, 5)
