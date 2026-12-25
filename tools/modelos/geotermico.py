# Geotérmico: torre sobre una grieta de lava, con anillo azul, tubos y chimenea.
import math
import kit


def build():
    m = kit.Model("geotermico")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Grieta de lava en cruz y brasas.
    box((2.4, 0.04, 0.25), (0, 0.02, 0), "lava", "brillo")
    box((0.25, 0.04, 2.4), (0, 0.02, 0), "lava", "brillo")
    box((0.9, 0.04, 0.12), (0.7, 0.02, 0.55), "lava", "brillo", rot=(0, 35, 0))
    box((0.9, 0.04, 0.12), (-0.7, 0.02, -0.55), "lava", "brillo", rot=(0, 35, 0))
    # Zócalo y torre de tres tramos.
    cyl(1.3, 1.2, 0.2, (0, 0.1, 0), "carbon", verts=8, bevel=0.015)
    cyl(1.05, 0.95, 0.8, (0, 0.6, 0), "gris", "metal", verts=8, bevel=0.01)
    cyl(0.95, 0.88, 0.6, (0, 1.3, 0), "gris", "metal", verts=8, bevel=0.01)
    cyl(0.88, 0.8, 0.6, (0, 1.9, 0), "gris", "metal", verts=8, bevel=0.01)
    cyl(0.95, 0.95, 0.2, (0, 1.6, 0), "azul", verts=8, bevel=0.01)
    cyl(0.84, 0.7, 0.2, (0, 2.3, 0), "oscuro", "metal", verts=8)
    for k in range(8):  # tornillos del anillo
        a = k * math.pi / 4
        box((0.07, 0.07, 0.07), (math.cos(a) * 0.96, 1.6, math.sin(a) * 0.96), "acero", "metal", rot=(0, -math.degrees(a), 0))
    # Chimenea con boca y vapor.
    cyl(0.4, 0.3, 0.8, (0, 2.8, 0), "gris", "metal", verts=6)
    cyl(0.34, 0.34, 0.08, (0, 3.22, 0), "negro", verts=6)
    cyl(0.2, 0.2, 0.04, (0, 3.26, 0), "blanco", "brillo", verts=6)
    # Tubos laterales con bridas y llaves.
    for sx in (-1, 1):
        cyl(0.12, 0.12, 2.0, (sx * 1.05, 1.0, 0), "azul", "metal", verts=6)
        for y in (0.2, 0.9, 1.8):
            cyl(0.18, 0.18, 0.06, (sx * 1.05, y, 0), "acero", "metal", verts=6)
        beam((sx * 0.9, 1.6, 0), (sx * 1.05, 1.6, 0), 0.1, "azul", "metal")
        cyl(0.16, 0.16, 0.04, (sx * 1.05, 2.05, 0), "rojo", verts=8, axis="x")
        box((0.05, 0.3, 0.05), (sx * 1.05, 2.05, 0), "rojo")
    # Escalerilla y panel con luz en el frente (-Z).
    box((0.5, 0.45, 0.12), (0, 0.55, -0.98), "oscuro", bevel=0.015)
    box((0.3, 0.14, 0.02), (0, 0.65, -1.05), "negro")
    box((0.06, 0.06, 0.02), (-0.12, 0.45, -1.05), "lava", "brillo")
    box((0.06, 0.06, 0.02), (0.0, 0.45, -1.05), "luz_calida", "brillo")
    box((0.06, 0.06, 0.02), (0.12, 0.45, -1.05), "verde_luz", "brillo")
    return m
