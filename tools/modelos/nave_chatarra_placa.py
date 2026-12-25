# Placa de casco suelta (chatarra desmontable): 1,3 x 0,08 x 0,9 con franja naranja y remaches.
import kit


def build(arg=None):
    m = kit.Model("nave_chatarra_placa")
    box = m.box
    box((1.3, 0.08, 0.9), (0, 0.04, 0), "blanco_calido", "metal", bevel=0.015)
    box((0.28, 0.09, 0.9), (0.35, 0.05, 0), "naranja")
    for sx in (-0.55, 0.0):
        for sz in (-0.35, 0.35):
            box((0.05, 0.03, 0.05), (sx, 0.09, sz), "oscuro")
    box((0.5, 0.09, 0.3), (-0.4, 0.04, 0.2), "carbon", rot=(0, 20, 0))
    return m
