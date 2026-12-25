# Generador de oxígeno: depósito hexagonal con bandas, válvula arriba y ventana de nivel.
import kit


def build():
    m = kit.Model("generador")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((1.3, 0.14, 1.3), (0, 0.07, 0), "oscuro", bevel=0.02)
    for x in (-0.55, 0.55):
        for z in (-0.55, 0.55):
            cyl(0.05, 0.05, 0.03, (x, 0.155, z), "acero", "metal", verts=6)
    # Cuerpo en cuatro tramos: mismo cono que el de antes (r 0.7 -> 0.5).
    cyl(0.68, 0.62, 0.7, (0, 0.5, 0), "blanco_calido", verts=6, bevel=0.01)
    cyl(0.62, 0.55, 0.6, (0, 1.15, 0), "blanco_calido", verts=6, bevel=0.01)
    cyl(0.55, 0.5, 0.35, (0, 1.62, 0), "blanco_calido", verts=6, bevel=0.01)
    for y, r in ((0.84, 0.64), (1.47, 0.53)):
        cyl(r, r, 0.07, (0, y, 0), "verde", verts=6)
    cyl(0.5, 0.35, 0.12, (0, 1.85, 0), "gris", "metal", verts=6)
    # Válvula, tubo de salida y manómetro.
    cyl(0.1, 0.1, 0.18, (0, 1.99, 0), "acero", "metal", verts=8)
    cyl(0.14, 0.14, 0.03, (0, 2.1, 0), "negro", verts=8)
    beam((0.0, 1.95, 0.0), (0.45, 1.95, 0.0), 0.07, "acero", "metal")
    beam((0.45, 1.95, 0.0), (0.45, 0.5, 0.0), 0.07, "acero", "metal")
    cyl(0.09, 0.09, 0.06, (0.0, 0.45, -0.58), "negro", verts=10, axis="z")
    cyl(0.065, 0.065, 0.01, (0.0, 0.45, -0.62), "blanco", verts=10, axis="z")
    # Ventana de nivel y luz de estado en el frente (-Z).
    box((0.26, 0.7, 0.06), (0, 1.1, -0.55), "carbon", bevel=0.01)
    box((0.16, 0.6, 0.03), (0, 1.1, -0.585), "cian", "brillo")
    box((0.06, 0.06, 0.03), (0.32, 1.6, -0.5), "verde_luz", "brillo")
    # Rejillas laterales.
    for sx in (-1, 1):
        for k in range(4):
            box((0.03, 0.05, 0.3), (sx * 0.62, 0.9 + k * 0.1, 0.0), "oscuro")
    return m
