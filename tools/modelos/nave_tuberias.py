# Tuberías de la pared de la sala de máquinas: dos tubos a lo largo (9,6 m en X) con soportes.
# Origen en la cubierta, pegado a la pared (z = 0): el tubo gordo a y 2,5 z 0,0 y el fino a y 1,6 z 0,1.
import kit


def build(arg=None):
    m = kit.Model("nave_tuberias")
    box, cyl = m.box, m.cyl
    cyl(0.16, 0.16, 9.6, (0, 2.5, -0.1), "cobre", "metal", verts=8, axis="x")
    cyl(0.1, 0.1, 9.6, (0, 1.6, 0.0), "oscuro", "metal", verts=6, axis="x")
    for x in (-4.4, -2.2, 0.0, 2.2, 4.4):
        cyl(0.2, 0.2, 0.1, (x, 2.5, -0.1), "acero", "metal", verts=8, axis="x")
        box((0.12, 1.0, 0.1), (x, 2.0, 0.2), "carbon", "metal")
        box((0.12, 0.1, 0.36), (x, 2.5, 0.1), "carbon", "metal")
        box((0.1, 0.1, 0.2), (x, 1.6, 0.1), "carbon", "metal")
    # Válvula con volante y un codo goteando.
    cyl(0.14, 0.14, 0.4, (-1.1, 2.5, -0.1), "rojo_oscuro", "metal", verts=6, axis="y")
    cyl(0.14, 0.14, 0.03, (-1.1, 2.78, -0.1), "rojo", verts=8)
    box((0.03, 0.03, 0.3), (-1.1, 2.8, -0.1), "rojo")
    box((0.3, 0.03, 0.03), (-1.1, 2.8, -0.1), "rojo")
    box((0.12, 0.7, 0.12), (3.2, 2.05, -0.1), "cobre", "metal")
    return m
