# Colector de lluvia: embudo ancho sobre un depósito de cristal; el agua sube con lo recogido (grupo Agua).
import kit


def build():
    m = kit.Model("colector")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((0.9, 0.2, 0.9), (0, 0.1, 0), "gris", bevel=0.02)
    # Depósito abierto: marco con la base de agua dentro.
    for k in range(4):
        import math
        a = k * math.pi / 2 + math.pi / 4
        box((0.04, 0.9, 0.04), (math.cos(a) * 0.37, 0.65, math.sin(a) * 0.37), "acero", "metal")
    cyl(0.38, 0.38, 0.03, (0, 1.1, 0), "acero", "metal", verts=8)
    cyl(0.38, 0.38, 0.03, (0, 0.2, 0), "acero", "metal", verts=8)
    # Agua: nace en y = 0,22 y se estira hacia arriba.
    m.pivot("Agua", (0, 0.22, 0))
    cyl(0.32, 0.32, 0.85, (0, 0.645, 0), "azul", "brillo", verts=8, g="Agua")
    # Embudo y borde, con cuatro patas en V.
    cyl(0.12, 0.8, 0.6, (0, 1.45, 0), "naranja", "metal", verts=8, bevel=0.01)
    cyl(0.84, 0.84, 0.06, (0, 1.78, 0), "oscuro", verts=8)
    cyl(0.14, 0.14, 0.25, (0, 1.2, 0), "acero", "metal", verts=6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            beam((sx * 0.45, 0.1, sz * 0.4), (sx * 0.62, 1.25, sz * 0.62), 0.06, "gris", "metal")
    # Grifo.
    cyl(0.04, 0.04, 0.2, (0.0, 0.3, -0.45), "acero", "metal", verts=6, axis="z")
    return m
