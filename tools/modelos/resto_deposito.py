# Resto 1: depósito de combustible abollado, tumbado sobre su cuna, con bandas, escotilla y grietas.
# Sistema del resto (asm): origen en el suelo; el eje del depósito va por X y su centro a 1,0 m.
import math
import kit


def build(arg=None):
    b = arg == "b"
    m = kit.Model("resto_deposito")
    box, cyl, beam, sph, prism = m.box, m.cyl, m.beam, m.sphere, m.prism
    body = "verde_oscuro" if not b else "gris"
    band = "naranja" if not b else "amarillo"
    # Cuerpo: elipse aplastada (0,82 de alto por 1,2 de ancho), eje a lo largo de X.
    pts = [(math.cos(2 * math.pi * k / 12) * 0.98, math.sin(2 * math.pi * k / 12) * 1.2) for k in range(12)]
    prism(pts, 3.4, (0, 1.0, 0), body, "metal", rot=(0, 90, 0))
    # Casquetes.
    for sx in (-1, 1):
        sph(1.2, (sx * 1.7, 1.0, 0), body, "metal", segs=10, rings=4, scale=(0.5, 0.82, 1.0))
        cyl(0.22, 0.22, 0.14, (sx * 2.28, 1.0, 0), "acero", "metal", verts=8, axis="x")
    # Bandas de refuerzo con tornillos.
    for x in (-0.8, 0.9):
        prism([(math.cos(2 * math.pi * k / 12) * 1.03, math.sin(2 * math.pi * k / 12) * 1.25) for k in range(12)],
              0.22, (x, 1.0, 0), band, rot=(0, 90, 0))
        for k in range(5):
            a = math.radians(20 + 35 * k)
            box((0.07, 0.07, 0.07), (x, 1.0 + 1.0 * math.sin(a), 1.26 * math.cos(a)), "oscuro", rot=(0, 0, 0))
    # Escotilla y válvulas arriba.
    box((0.5, 0.3, 0.5), (0.1, 2.0, 0.2), "negro", rot=(0, 20, 0), bevel=0.03)
    cyl(0.2, 0.2, 0.08, (0.1, 2.18, 0.2), "acero", "metal", verts=8, rot=(0, 20, 0))
    cyl(0.05, 0.05, 0.4, (-0.6, 2.1, -0.3), "rojo", verts=6)
    cyl(0.12, 0.12, 0.05, (-0.6, 2.32, -0.3), "rojo", verts=8)
    beam((-0.6, 2.0, -0.3), (-1.4, 1.9, 0.5), 0.06, "cobre", "metal")
    # Cuna: dos caballetes.
    for x in (-1.1, 1.1):
        box((0.18, 0.5, 1.9), (x, 0.25, 0), "carbon", "metal", bevel=0.02)
        box((0.22, 0.12, 2.2), (x, 0.05, 0), "oscuro")
    # Abolladuras: placas hundidas, y una raja con el interior quemado.
    box((1.0, 0.04, 0.8), (0.3, 1.82, -0.5), "carbon", rot=(-20, 10, 0))
    box((0.9, 0.05, 0.05), (-0.4, 1.6, 0.8), "negro", rot=(0, 0, 25))
    box((0.7, 0.5, 0.06), (-0.4, 1.0, 1.2), "negro", rot=(0, 0, 0))
    box((0.5, 0.3, 0.04), (-0.4, 1.0, 1.24), "rojo_oscuro")
    # Etiqueta de peligro.
    box((0.5, 0.35, 0.02), (0.1, 1.2, -1.19), "amarillo", rot=(0, 0, 0))
    box((0.3, 0.05, 0.025), (0.1, 1.25, -1.2), "negro")
    box((0.3, 0.05, 0.025), (0.1, 1.15, -1.2), "negro")
    return m
