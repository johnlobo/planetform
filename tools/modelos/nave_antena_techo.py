# Antena del techo de la nave: base, mástil con travesaños, plato orientable y baliza apagada.
# Origen en el techo (centro de la base).
import math
import kit


def build(arg=None):
    m = kit.Model("nave_antena_techo")
    box, cyl, beam = m.box, m.cyl, m.beam
    cyl(0.6, 0.45, 0.35, (0, 0.17, 0), "carbon", "metal", verts=8, bevel=0.01)
    cyl(0.12, 0.12, 2.8, (0, 1.7, 0), "acero", "metal", verts=6)
    for y in (0.9, 1.7, 2.5):
        box((0.9 - 0.2 * (y > 2), 0.05, 0.05), (0, y, 0), "oscuro")
    # Plato inclinado hacia el cielo.
    cyl(0.1, 0.8, 0.4, (0.25, 3.25, 0), "blanco", "metal", verts=10, rot=(0, 0, -35), bevel=0.01)
    beam((0.0, 3.1, 0), (0.55, 3.75, 0), 0.05, "acero", "metal")
    cyl(0.07, 0.07, 0.12, (0.58, 3.8, 0), "rojo_oscuro", verts=6)
    # Cables caídos hasta el casco.
    beam((0.0, 0.6, 0.15), (0.0, 0.35, 0.5), 0.04, "negro")
    # Antena látigo torcida.
    beam((-0.3, 0.3, -0.2), (-0.9, 1.7, -0.4), 0.04, "gris", "metal")
    return m
