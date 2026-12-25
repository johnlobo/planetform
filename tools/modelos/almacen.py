# Almacén de pared: armarito con cuatro cajones. Colgado a 0,95 m; la pared está detrás (+Z).
import kit


def build():
    m = kit.Model("almacen")
    box, cyl, beam = m.box, m.cyl, m.beam
    H = 0.95
    box((1.1, 0.8, 0.3), (0, H + 0.4, 0), "gris", "metal", bevel=0.015)
    box((1.14, 0.05, 0.34), (0, H + 0.82, 0), "naranja", bevel=0.01)
    box((1.14, 0.04, 0.34), (0, H - 0.0, 0), "oscuro", bevel=0.008)
    # Cuatro cajones con tirador y etiqueta.
    for col in (-1.0, 1.0):
        for row in range(2):
            y = H + 0.2 + row * 0.4
            box((0.48, 0.34, 0.04), (col * 0.26, y, -0.15), "oscuro", bevel=0.01)
            box((0.2, 0.035, 0.05), (col * 0.26, y + 0.1, -0.18), "naranja")
            box((0.14, 0.06, 0.01), (col * 0.26, y - 0.06, -0.175), "blanco_calido")
            box((0.4, 0.26, 0.01), (col * 0.26, y, -0.175), "carbon")
    # Escuadras a la pared y cerradura con luz.
    for sx in (-0.45, 0.45):
        box((0.06, 0.1, 0.12), (sx, H + 0.1, 0.2), "oscuro")
        box((0.06, 0.1, 0.12), (sx, H + 0.7, 0.2), "oscuro")
    box((0.05, 0.05, 0.02), (0, H + 0.4, -0.16), "verde_luz", "brillo")
    return m
