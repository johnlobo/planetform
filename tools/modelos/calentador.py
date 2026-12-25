# Calentador: caja con rejilla ardiente al frente, chimenea corta y patas.
import kit


def build():
    m = kit.Model("calentador")
    box, cyl = m.box, m.cyl
    for sx in (-0.5, 0.5):
        for sz in (-0.5, 0.5):
            box((0.16, 0.2, 0.16), (sx, 0.1, sz), "carbon", bevel=0.01)
    box((1.2, 1.4, 1.2), (0, 0.9, 0), "naranja", "metal", bevel=0.03)
    box((1.26, 0.1, 1.26), (0, 1.58, 0), "rojo_oscuro", bevel=0.015)
    box((1.26, 0.1, 1.26), (0, 0.25, 0), "rojo_oscuro", bevel=0.015)
    # Boca con rejilla incandescente.
    box((0.8, 0.7, 0.06), (0, 0.9, -0.6), "negro", bevel=0.01)
    for k in range(5):
        box((0.7, 0.05, 0.03), (0, 0.65 + k * 0.13, -0.63), "lava", "brillo")
    # Chimenea con tapa.
    cyl(0.17, 0.15, 0.5, (0.35, 1.9, 0.3), "gris", "metal", verts=8)
    cyl(0.22, 0.22, 0.06, (0.35, 2.17, 0.3), "carbon", verts=8)
    # Asa y tuberías laterales.
    for sx in (-1, 1):
        box((0.06, 0.5, 0.06), (sx * 0.62, 0.9, -0.2), "acero", "metal")
        for k in range(4):
            box((0.03, 0.04, 0.5), (sx * 0.61, 0.55 + k * 0.2, 0.2), "rojo_oscuro")
    return m
