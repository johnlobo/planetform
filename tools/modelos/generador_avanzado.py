# Generador avanzado: reactor hexagonal con anillos, bobinas y núcleo verde visible.
import math
import kit


def build():
    m = kit.Model("generador_avanzado")
    box, cyl, beam = m.box, m.cyl, m.beam
    cyl(1.05, 1.05, 0.2, (0, 0.1, 0), "carbon", verts=6, bevel=0.015)
    cyl(1.0, 0.9, 1.0, (0, 0.7, 0), "gris", "metal", verts=6, bevel=0.01)
    cyl(0.9, 0.8, 1.0, (0, 1.7, 0), "acero", "metal", verts=6, bevel=0.01)
    cyl(0.8, 0.7, 0.8, (0, 2.6, 0), "gris", "metal", verts=6, bevel=0.01)
    for y, r in ((1.22, 0.95), (2.22, 0.85)):
        cyl(r, r, 0.09, (0, y, 0), "verde", verts=6)
    # Núcleo visible por una ventana central.
    box((0.5, 1.4, 0.08), (0, 1.7, -0.78), "negro", bevel=0.01)
    box((0.34, 1.25, 0.03), (0, 1.7, -0.82), "verde_luz", "brillo")
    # Bobinas de cobre alrededor de la parte alta.
    for k in range(6):
        a = k * math.pi / 3 + math.pi / 6
        cyl(0.1, 0.1, 0.9, (math.cos(a) * 0.82, 1.7, math.sin(a) * 0.82), "cobre", "metal", verts=6)
    cyl(0.5, 0.35, 0.2, (0, 3.1, 0), "oscuro", "metal", verts=6)
    cyl(0.14, 0.14, 0.3, (0, 3.3, 0), "acero", "metal", verts=8)
    cyl(0.2, 0.2, 0.05, (0, 3.46, 0), "verde_luz", "brillo", verts=8)
    # Tuberías.
    beam((0.7, 0.4, 0.7), (0.95, 0.4, 0.1), 0.1, "acero", "metal")
    return m
