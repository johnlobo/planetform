# Estantería de la bodega, caída (2,6 x 1,0 x 0,7): dos laterales y varias baldas con cajas.
# Origen en el centro de la balda inferior.
import kit


def build(arg=None):
    m = kit.Model("nave_estanteria")
    box, cyl = m.box, m.cyl
    for sx in (-1.2, 1.2):
        box((0.08, 1.0, 0.7), (sx, 0.5, 0), "carbon", "metal", bevel=0.01)
    for y in (0.04, 0.5, 0.95):
        box((2.6, 0.08, 0.7), (0, y, 0), "gris", "metal", bevel=0.01)
    box((2.4, 0.05, 0.04), (0, 0.5, -0.36), "oscuro")
    box((0.5, 0.3, 0.4), (-0.7, 0.2, 0.0), "marron", bevel=0.02)
    box((0.4, 0.2, 0.5), (0.1, 0.18, 0.0), "azul", bevel=0.02)
    box((0.3, 0.3, 0.3), (0.8, 0.67, 0.0), "marron", rot=(0, 20, 0), bevel=0.02)
    cyl(0.1, 0.1, 0.3, (-0.5, 0.67, 0.1), "naranja_gas", "metal", verts=6)
    return m
