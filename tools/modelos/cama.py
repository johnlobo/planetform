# Cama: somier metálico, colchón, almohada, manta y cabecera naranja. La cabecera va detrás (+Z).
import kit


def build():
    m = kit.Model("cama")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Somier: dos largueros, travesaños y patas.
    for x in (-0.46, 0.46):
        box((0.08, 0.14, 2.0), (x, 0.3, 0), "gris", "metal", bevel=0.01)
    for z in (-0.95, 0.95):
        box((0.9, 0.08, 0.08), (0, 0.3, z), "gris", "metal", bevel=0.01)
    for k in range(6):
        box((0.86, 0.03, 0.08), (0, 0.33, -0.8 + k * 0.32), "oscuro")
    for x in (-0.46, 0.46):
        for z in (-0.95, 0.95):
            box((0.07, 0.24, 0.07), (x, 0.12, z), "oscuro", bevel=0.008)
    # Colchón, almohada y manta doblada.
    box((0.94, 0.17, 1.9), (0, 0.46, 0), "colchon", bevel=0.04)
    box((0.6, 0.11, 0.36), (0, 0.58, 0.68), "blanco_calido", bevel=0.035)
    box((0.98, 0.07, 1.2), (0, 0.56, -0.3), "manta", bevel=0.025)
    box((0.99, 0.045, 0.2), (0, 0.6, 0.3), "azul", bevel=0.015)
    for k in range(3):  # rayas de la manta
        box((0.99, 0.075, 0.03), (0, 0.565, -0.7 + k * 0.28), "azul")
    # Cabecera y piecero.
    box((1.02, 0.62, 0.07), (0, 0.5, 0.98), "naranja", bevel=0.02)
    for x in (-0.46, 0.46):
        box((0.06, 0.7, 0.06), (x, 0.55, 0.98), "gris", "metal")
    box((1.02, 0.3, 0.05), (0, 0.4, -0.98), "naranja", bevel=0.015)
    # Luz de lectura en la cabecera.
    box((0.14, 0.04, 0.05), (0.3, 0.76, 0.92), "carbon")
    box((0.1, 0.02, 0.03), (0.3, 0.74, 0.9), "luz_calida", "brillo")
    return m
