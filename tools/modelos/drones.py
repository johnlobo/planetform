# Estación de drones: caseta con dos plataformas de aterrizaje y antena. Las plataformas quedan a y = 1,2.
import kit


def build():
    m = kit.Model("drones")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((1.6, 1.1, 1.2), (0, 0.55, 0), "gris", "metal", bevel=0.04)
    box((1.7, 0.08, 1.3), (0, 1.12, 0), "carbon", bevel=0.015)
    box((1.64, 0.1, 1.24), (0, 0.05, 0), "naranja", bevel=0.01)
    # Puerta con rendijas y panel brillante.
    box((0.7, 0.8, 0.05), (0, 0.5, -0.62), "oscuro", bevel=0.01)
    box((0.6, 0.12, 0.03), (0, 0.8, -0.65), "verde_luz", "brillo")
    for k in range(4):
        box((0.5, 0.025, 0.02), (0, 0.5 - k * 0.07, -0.65), "negro")
    for sx in (-1, 1):
        # Plataformas con cruz naranja y soportes.
        cyl(0.62, 0.62, 0.1, (sx * 0.95, 1.15, 0), "oscuro", verts=10, bevel=0.01)
        cyl(0.64, 0.64, 0.03, (sx * 0.95, 1.11, 0), "amarillo", verts=10)
        box((0.6, 0.02, 0.08), (sx * 0.95, 1.21, 0), "naranja")
        box((0.08, 0.02, 0.6), (sx * 0.95, 1.21, 0), "naranja")
        beam((sx * 0.95, 1.1, 0), (sx * 0.78, 0.6, 0), 0.1, "carbon")
        cyl(0.12, 0.12, 0.1, (sx * 0.95, 0.55, 0), "gris", "metal", verts=6)
    # Antena con baliza.
    cyl(0.04, 0.02, 1.0, (0.0, 1.6, 0.4), "carbon", "metal", verts=4)
    m.sphere(0.07, (0.0, 2.12, 0.4), "rojo_luz", "brillo", segs=6, rings=3)
    beam((0.0, 1.8, 0.4), (0.25, 1.9, 0.4), 0.02, "carbon")
    return m
