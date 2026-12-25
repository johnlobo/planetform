# Vitrina del laboratorio (1,4 x 2,0 x 0,5): armazón con estantes y muestras. El cristal lo pone el código.
# Origen en la cubierta, centro de la base; la parte abierta mira a -Z.
import kit


def build(arg=None):
    m = kit.Model("nave_vitrina")
    box, cyl = m.box, m.cyl
    box((1.4, 2.0, 0.08), (0, 1.0, 0.21), "carbon", "metal")  # fondo
    for sx in (-1, 1):
        box((0.08, 2.0, 0.5), (sx * 0.66, 1.0, 0), "carbon", "metal", bevel=0.01)
    box((1.4, 0.08, 0.5), (0, 0.04, 0), "carbon", "metal")
    box((1.4, 0.08, 0.5), (0, 1.96, 0), "carbon", "metal")
    for y in (0.5, 1.0, 1.5):
        box((1.24, 0.04, 0.42), (0, y, -0.02), "oscuro", "metal")
    # Muestras: cajitas, frascos, una roca.
    for k, (x, y, c) in enumerate(((-0.4, 0.55, "hielo"), (0.0, 0.55, "cobre"), (0.4, 0.55, "violeta"),
                                   (-0.3, 1.05, "amarillo"), (0.35, 1.05, "verde"), (-0.1, 1.55, "azul"))):
        box((0.24, 0.2, 0.24), (x, y + 0.12, 0), c, "metal" if k % 2 else "mate", bevel=0.02)
    cyl(0.08, 0.08, 0.3, (0.4, 1.7, 0), "vidrio", "metal", verts=6)
    m.sphere(0.14, (-0.4, 1.12, 0), "gris", segs=6, rings=3)
    box((0.5, 0.16, 0.04), (0, 1.9, -0.2), "amarillo")
    return m
