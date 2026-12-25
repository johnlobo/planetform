# Mesa de laboratorio (2,2 x 0,9) con instrumentos. Origen en la cubierta, centro de la mesa.
# "a": microscopio y matraces; "b": analizador con pantalla.
import math
import kit


def build(arg="a"):
    m = kit.Model("nave_mesa")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((2.2, 0.1, 0.9), (0, 0.9, 0), "gris", "metal", bevel=0.015)
    box((2.1, 0.04, 0.8), (0, 0.97, 0), "carbon", bevel=0.01)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((0.08, 0.85, 0.08), (sx * 1.0, 0.43, sz * 0.35), "carbon", "metal")
    box((2.0, 0.05, 0.6), (0, 0.3, 0), "oscuro", bevel=0.01)
    if arg == "a":
        # Microscopio.
        cyl(0.18, 0.2, 0.05, (-0.4, 1.02, 0), "negro", "metal", verts=8)
        beam((-0.4, 1.02, 0.1), (-0.4, 1.45, 0.1), 0.06, "acero", "metal")
        cyl(0.05, 0.05, 0.4, (-0.4, 1.35, -0.05), "negro", "metal", verts=6, rot=(20, 0, 0))
        box((0.3, 0.03, 0.2), (-0.4, 1.1, -0.0), "acero", "metal")
        # Matraces y probetas.
        for k, x in enumerate((0.2, 0.5, 0.8)):
            m.sphere(0.1, (x, 1.13, -0.15 + 0.1 * k), "cian" if k % 2 == 0 else "verde_luz", "brillo", segs=8, rings=4)
            cyl(0.03, 0.03, 0.15, (x, 1.27, -0.15 + 0.1 * k), "vidrio", "metal", verts=6)
        box((0.5, 0.06, 0.25), (0.1, 1.03, 0.22), "blanco", bevel=0.01)
    else:
        box((0.55, 0.4, 0.4), (0.5, 1.2, 0.0), "blanco_calido", "metal", bevel=0.03)
        box((0.4, 0.22, 0.03), (0.5, 1.25, -0.21), "cian", "brillo")
        for k in range(3):
            box((0.07, 0.07, 0.03), (0.34 + k * 0.1, 1.08, -0.21), "verde_luz" if k != 1 else "naranja", "brillo")
        cyl(0.07, 0.07, 0.4, (-0.3, 1.2, 0.1), "vidrio", "metal", verts=6)
        cyl(0.08, 0.08, 0.05, (-0.3, 1.0, 0.1), "acero", "metal", verts=6)
        box((0.4, 0.04, 0.3), (-0.4, 1.02, -0.2), "amarillo")
    return m
