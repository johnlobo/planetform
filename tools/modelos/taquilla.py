# Taquilla: armario alto de dos puertas con rendijas, tiradores y franja naranja. Frente en -Z.
import kit


def build():
    m = kit.Model("taquilla")
    box, cyl, beam = m.box, m.cyl, m.beam
    F = -0.3
    box((0.82, 0.1, 0.62), (0, 0.05, 0), "naranja", bevel=0.01)  # zócalo
    box((0.8, 1.72, 0.6), (0, 0.96, 0), "gris", "metal", bevel=0.015)
    box((0.84, 0.06, 0.64), (0, 1.9, 0), "oscuro", bevel=0.012)  # tapa
    # Dos puertas con rebaje, ranura, tirador y rendijas.
    for sx in (-1, 1):
        box((0.38, 1.66, 0.025), (sx * 0.195, 0.96, F - 0.005), "oscuro", bevel=0.01)
        box((0.03, 0.24, 0.04), (sx * 0.06, 1.0, F - 0.03), "naranja")
        for k in range(4):
            box((0.24, 0.025, 0.02), (sx * 0.2, 1.7 - k * 0.07, F - 0.02), "negro")
        box((0.12, 0.07, 0.01), (sx * 0.2, 1.25, F - 0.02), "blanco_calido")  # etiqueta
        for y in (0.3, 1.5):
            box((0.03, 0.08, 0.03), (sx * 0.39, y, F - 0.005), "acero", "metal")  # bisagra
    box((0.02, 1.7, 0.02), (0, 0.96, F - 0.02), "negro")  # ranura entre puertas
    box((0.04, 0.04, 0.02), (0.0, 1.55, F - 0.03), "verde_luz", "brillo")
    # Pies.
    for x in (-0.34, 0.34):
        box((0.08, 0.03, 0.08), (x, 0.015, 0.2), "negro")
    return m
