# Asiento del puente con respaldo, reposacabezas, apoyabrazos y pedestal. Origen en el centro del
# cojín (a 0,4 sobre la cubierta); mira a -X; el respaldo queda a +X.
import kit


def build(arg=None):
    m = kit.Model("nave_asiento")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((0.8, 0.18, 0.8), (0, 0.0, 0), "carbon", bevel=0.05)
    box((0.12, 1.0, 0.8), (0.4, 0.55, 0), "carbon", rot=(0, 0, 8), bevel=0.04)
    box((0.16, 0.3, 0.45), (0.5, 1.15, 0), "negro", rot=(0, 0, 8), bevel=0.04)
    for z in (-0.46, 0.46):
        box((0.6, 0.06, 0.1), (0.05, 0.3, z), "oscuro", bevel=0.02)
        box((0.08, 0.3, 0.08), (0.1, 0.15, z), "acero", "metal")
    cyl(0.08, 0.08, 0.3, (0, -0.24, 0), "acero", "metal", verts=6)
    cyl(0.35, 0.4, 0.06, (0, -0.4, 0), "oscuro", "metal", verts=8)
    box((0.7, 0.02, 0.06), (0, 0.11, -0.2), "rojo_oscuro")
    box((0.04, 0.02, 0.5), (0.35, 0.8, 0), "naranja", rot=(0, 0, 8))
    return m
