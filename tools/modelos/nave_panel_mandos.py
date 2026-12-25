# Panel de mandos del puente: consola de 1,0 de fondo por 9,8 de ancho (en Z), con tres pantallas
# grandes, teclados, palancas y luces. Origen en la cubierta, en el centro de la base de la consola.
# Frente de la consola: hacia +X (hacia dentro del puente); el parabrisas queda a -X.
import kit


def build(arg=None):
    m = kit.Model("nave_panel_mandos")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Mueble principal: cuerpo, zócalo y tapa inclinada.
    box((1.0, 1.0, 9.8), (0, 0.5, 0), "carbon", "metal", bevel=0.03)
    box((1.04, 0.12, 9.9), (0, 0.06, 0), "negro")
    box((0.7, 0.06, 9.8), (0.1, 1.04, 0), "oscuro", rot=(0, 0, 14), bevel=0.01)
    # Tres pantallas grandes inclinadas, con marco.
    for z in (-3.0, 0.0, 3.0):
        box((0.1, 0.8, 2.4), (0.05, 1.45, z), "negro", rot=(0, 0, 25), bevel=0.02)
        box((0.04, 0.68, 2.2), (0.0, 1.46, z), "cian", "brillo", rot=(0, 0, 25))
        for k in range(4):
            box((0.05, 0.08, 1.2 - 0.25 * k), (-0.03, 1.38 + 0.12 * k, z - 0.2 + 0.1 * k), "azul_oscuro", rot=(0, 0, 25))
    # Teclados y botones entre las pantallas.
    for z in (-4.4, -1.5, 1.5, 4.4):
        box((0.3, 0.04, 1.0), (0.3, 1.11, z), "carbon", rot=(0, 0, 14))
        for k in range(5):
            box((0.05, 0.05, 0.1), (0.32, 1.14 + 0.01, z - 0.4 + k * 0.2), ["rojo_luz", "verde_luz", "naranja", "cian", "amarillo"][k], "brillo", rot=(0, 0, 14))
    # Palancas de gases junto al centro.
    for z in (-0.5, 0.5):
        box((0.12, 0.04, 0.2), (0.25, 1.15, z + 1.2), "negro")
        beam((0.25, 1.15, z + 1.2), (0.12, 1.5, z + 1.2), 0.05, "acero", "metal")
        m.sphere(0.06, (0.12, 1.52, z + 1.2), "rojo", segs=6, rings=3)
    # Frente: rejillas y tiras de luz tenue.
    for k in range(8):
        box((0.02, 0.5, 0.6), (0.51, 0.45, -4.4 + k * 1.2), "negro")
    box((0.02, 0.05, 9.4), (0.52, 0.8, 0), "naranja_gas", "brillo")
    return m
