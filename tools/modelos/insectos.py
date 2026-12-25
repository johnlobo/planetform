# Criadero de insectos: colmena de madera sobre patas con tejadillo y flores alrededor. Los insectos van por código.
import math
import kit

PETALOS = ["rojo", "amarillo", "violeta", "blanco"]


def build():
    m = kit.Model("insectos")
    box, cyl = m.box, m.cyl
    box((0.8, 0.7, 0.6), (0, 0.85, 0), "naranja", bevel=0.03)
    for k in range(3):
        box((0.84, 0.02, 0.64), (0, 0.6 + k * 0.2, 0), "marron")
    box((0.95, 0.08, 0.75), (0, 1.24, 0), "marron", bevel=0.01)
    m.prism([(-0.5, 0), (0.5, 0), (0.0, 0.18)], 0.8, (0, 1.28, 0), "rojo_oscuro")
    box((0.3, 0.07, 0.04), (0, 0.6, -0.31), "negro")
    for sx in (-0.3, 0.3):
        for sz in (-0.22, 0.22):
            box((0.06, 0.5, 0.06), (sx, 0.25, sz), "marron")
    box((0.7, 0.04, 0.5), (0, 0.5, 0), "marron")
    # Flores en corro.
    for i in range(8):
        a = math.tau * i / 8 + 0.3
        r = 0.75 + 0.1 * (i % 2)
        x, z = math.cos(a) * r, math.sin(a) * r
        box((0.03, 0.35, 0.03), (x, 0.17, z), "verde")
        box((0.08, 0.02, 0.12), (x, 0.28, z + 0.05), "verde", rot=(0, 0, 25))
        cyl(0.1, 0.1, 0.04, (x, 0.37, z), PETALOS[i % 4], verts=6)
        cyl(0.04, 0.04, 0.05, (x, 0.39, z), "amarillo", verts=5)
    return m
