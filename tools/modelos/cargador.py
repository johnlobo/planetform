# Punto de recarga: losa para aparcar, poste con enchufe, luz de estado y cable enrollado (frente -Z).
import kit


def build():
    m = kit.Model("cargador")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((1.0, 0.12, 1.0), (0, 0.06, 0), "oscuro", bevel=0.02)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((0.08, 0.02, 0.08), (sx * 0.4, 0.13, sz * 0.4), "amarillo")
    cyl(0.22, 0.22, 1.6, (0, 0.92, 0), "blanco", "metal", verts=8, bevel=0.01)
    cyl(0.25, 0.25, 0.09, (0, 1.45, 0), "naranja", verts=8)
    box((0.5, 0.25, 0.3), (0, 1.75, 0), "blanco", "metal", bevel=0.04)
    # Enchufe y toma.
    box((0.22, 0.26, 0.1), (0, 1.05, -0.2), "negro", bevel=0.015)
    cyl(0.04, 0.04, 0.05, (-0.05, 1.05, -0.27), "acero", "metal", verts=6, axis="z")
    cyl(0.04, 0.04, 0.05, (0.05, 1.05, -0.27), "acero", "metal", verts=6, axis="z")
    # Luz de estado.
    m.pivot("Luz", (0, 1.3, -0.22))
    box((0.26, 0.08, 0.05), (0, 1.3, -0.22), "verde_luz", "brillo", g="Luz")
    # Cable enrollado en un lado y rayo arriba.
    m.torus(0.14, 0.04, (0.26, 0.8, 0), "negro", rot=(0, 0, 90), major=10, minor=4)
    beam((0.26, 0.95, 0.0), (0.0, 1.1, -0.2), 0.03, "negro")
    box((0.1, 0.2, 0.04), (0, 1.76, -0.17), "amarillo", rot=(0, 0, 20))
    return m
