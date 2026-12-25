# Musgo: una mancha baja y sencilla, un montículo grande con dos más pequeños. Cabe en 1,4 x 1,4 m y sube unos 0,25 m.
import kit

MONTICULOS = [(0, 0, 0.62, 0.4, "verde"), (0.4, 0.3, 0.32, 0.4, "verde_oscuro"), (-0.4, -0.3, 0.3, 0.4, "verde_oscuro")]


def build():
    m = kit.Model("musgo")
    for x, z, r, alto, color in MONTICULOS:
        m.sphere(r, (x, 0.0, z), color, segs=7, rings=3, scale=(1.0, alto, 1.0))
    return m
