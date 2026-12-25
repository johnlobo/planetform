# Musgo: mancha baja de montículos verdes con briznas. Cabe en 1,4 x 1,4 m y sube unos 0,3 m.
import math
import kit

MONTICULOS = [(0, 0, 0.5, "verde"), (0.35, 0.25, 0.32, "verde_oscuro"), (-0.4, 0.2, 0.3, "verde"),
              (0.1, -0.4, 0.34, "verde_luz"), (-0.3, -0.35, 0.26, "verde_oscuro"), (0.45, -0.25, 0.24, "verde")]


def build():
    m = kit.Model("musgo")
    for x, z, r, color in MONTICULOS:
        m.sphere(r, (x, 0.0, z), color, segs=7, rings=3, scale=(1.0, 0.45, 1.0))
    for k in range(18):
        a = k * 2.4
        d = 0.15 + (k * 0.037) % 0.5
        x, z = math.cos(a) * d, math.sin(a) * d
        m.cyl(0.03, 0.0, 0.1 + 0.05 * (k % 3), (x, 0.2, z), "verde_luz" if k % 4 == 0 else "verde", verts=4, rot=(10 * (k % 3), k * 40, 0))
    return m
