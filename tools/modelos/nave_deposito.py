# Depósito vertical de la sala de máquinas (r 0,65, 1,6 de alto). Origen en su centro.
import kit


def build(arg=None):
    m = kit.Model("nave_deposito")
    box, cyl = m.box, m.cyl
    cyl(0.65, 0.65, 1.5, (0, 0.0, 0), "blanco_calido", "metal", verts=10, bevel=0.01)
    cyl(0.6, 0.65, 0.12, (0, 0.8, 0), "gris", "metal", verts=10)
    m.sphere(0.6, (0, 0.8, 0), "blanco_calido", "metal", segs=10, rings=3, scale=(1, 0.35, 1))
    for y in (-0.5, 0.3):
        cyl(0.68, 0.68, 0.1, (0, y, 0), "naranja", verts=10)
    for sx in (-1, 1):
        box((0.08, 0.5, 0.08), (sx * 0.5, -0.9, 0.0), "carbon", "metal")
    box((0.7, 0.08, 0.7), (0, -0.82, 0), "carbon", "metal", bevel=0.02)
    cyl(0.07, 0.07, 0.4, (0.3, 0.95, 0.1), "rojo", verts=6)
    box((0.3, 0.5, 0.04), (0, 0.0, -0.66), "amarillo", rot=(0, 0, 0))
    box((0.2, 0.06, 0.05), (0, 0.1, -0.67), "negro")
    return m
