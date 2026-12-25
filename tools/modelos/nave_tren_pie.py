# Pie del tren de aterrizaje: plato con un par de ruedas y un amortiguador. Origen en el suelo.
import kit


def build(arg=None):
    m = kit.Model("nave_tren_pie")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((1.6, 0.14, 1.6), (0, 0.07, 0), "carbon", "metal", bevel=0.03)
    for z in (-0.5, 0.5):
        cyl(0.4, 0.4, 0.3, (0, 0.45, z), "negro", verts=10, axis="z")
        cyl(0.2, 0.2, 0.34, (0, 0.45, z), "acero", "metal", verts=6, axis="z")
    box((0.4, 0.5, 0.15), (0, 0.4, 0), "oscuro", "metal")
    beam((0.0, 0.3, -0.6), (0.0, 0.9, -0.1), 0.06, "gris", "metal")
    beam((0.0, 0.3, 0.6), (0.0, 0.9, 0.1), 0.06, "gris", "metal")
    cyl(0.22, 0.22, 0.3, (0, 0.95, 0), "carbon", "metal", verts=8)
    return m
