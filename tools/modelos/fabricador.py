# Fabricador de pared: placa con pantalla, repisa con bandeja luminosa y brazo de impresión.
# La pared está detrás (+Z); el frente es -Z. Colgado a 1,0 m del suelo.
import kit


def build():
    m = kit.Model("fabricador")
    box, cyl, beam = m.box, m.cyl, m.beam
    H = 1.0
    # Placa de pared con marco y tornillos.
    box((1.1, 0.9, 0.06), (0, H + 0.45, 0.2), "carbon", "metal", bevel=0.012)
    box((1.16, 0.05, 0.1), (0, H + 0.92, 0.2), "oscuro", bevel=0.008)
    for sx in (-0.5, 0.5):
        for y in (0.1, 0.8):
            cyl(0.025, 0.025, 0.02, (sx, H + y, 0.16), "acero", "metal", verts=6, axis="z")
    # Rejillas de ventilación a un lado.
    for k in range(5):
        box((0.16, 0.025, 0.012), (0.42, H + 0.6 + k * 0.05, 0.165), "negro")
    # Escuadra al suelo (la pieza de cápsula va atornillada a la pared igualmente).
    box((0.08, H, 0.06), (0, H / 2, 0.2), "gris", "metal")
    box((0.2, 0.04, 0.2), (0, 0.02, 0.15), "oscuro", bevel=0.008)
    # Repisa con borde naranja y escuadras.
    box((1.1, 0.06, 0.45), (0, H + 0.03, 0), "gris", "metal", bevel=0.01)
    box((1.14, 0.03, 0.04), (0, H + 0.06, -0.22), "naranja")
    for sx in (-0.5, 0.5):
        box((0.04, 0.3, 0.04), (sx, H + 0.21, -0.1), "acero", "metal")
        beam((sx, H, 0.15), (sx, H + 0.2, 0.0), 0.04, "gris", "metal")
    # Raíl del brazo y carrete de material.
    box((1.04, 0.05, 0.05), (0, H + 0.38, -0.1), "acero", "metal")
    cyl(0.12, 0.12, 0.06, (-0.38, H + 0.6, 0.1), "naranja", verts=10, axis="z")
    cyl(0.04, 0.04, 0.08, (-0.38, H + 0.6, 0.12), "acero", "metal", verts=6, axis="z")
    beam((-0.38, H + 0.5, 0.08), (-0.1, H + 0.4, -0.1), 0.012, "naranja")
    # Pantalla y bandeja: brillan más cuando se fabrica.
    m.pivot("Luz", (0, H + 0.5, 0))
    box((0.9, 0.3, 0.02), (0, H + 0.68, 0.165), "cian", "brillo", g="Luz")
    box((0.5, 0.02, 0.28), (0, H + 0.07, 0.0), "cian", "brillo", g="Luz")
    # Brazo de impresión (va y viene por el raíl).
    m.pivot("Brazo", (0, H + 0.33, -0.1))
    box((0.14, 0.08, 0.12), (0, H + 0.33, -0.1), "acero", "metal", g="Brazo", bevel=0.008)
    box((0.04, 0.2, 0.04), (0, H + 0.21, -0.1), "naranja", "metal", g="Brazo")
    cyl(0.03, 0.01, 0.05, (0, H + 0.1, -0.1), "negro", "metal", verts=6, g="Brazo")
    return m
