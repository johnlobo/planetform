# Contenedor reventado: sin frente ni suelo, techo medio caído, por dentro quemado.
# Mismo sistema que la parte "burst" del resto (origen en el suelo, abertura por +X).
import kit


def build(arg=None):
    m = kit.Model("resto_contenedor_roto")
    box, cyl = m.box, m.cyl
    c = "marron"
    # Pared del fondo (-X) y laterales, como las colisiones del juego.
    box((0.1, 2.0, 2.0), (-1.45, 1.0, 0), c, bevel=0.02)
    box((3.0, 2.0, 0.1), (0, 1.0, -0.95), c, bevel=0.02)
    box((3.0, 2.0, 0.1), (0, 1.0, 0.95), c, rot=(8, 0, 0), bevel=0.02)
    box((2.2, 0.1, 2.0), (-0.5, 2.05, 0.1), c, rot=(5, 0, -16), bevel=0.02)
    # Costillas exteriores de los laterales.
    for x in (-1.0, -0.5, 0.0, 0.5, 1.0):
        box((0.07, 1.8, 0.04), (x, 1.0, -1.01), "rojo_oscuro")
        box((0.07, 1.8, 0.04), (x, 1.0, 1.01), "rojo_oscuro", rot=(8, 0, 0))
    # Esquinas y dintel retorcido.
    for sz in (-1, 1):
        box((0.2, 2.0, 0.2), (-1.4, 1.0, sz * 0.95), "carbon", "metal", bevel=0.02)
    box((0.2, 0.2, 2.0), (-1.4, 2.0, 0), "carbon", "metal", bevel=0.02)
    box((0.2, 0.2, 1.1), (1.4, 1.0, -0.9), "carbon", "metal", rot=(0, 0, 10), bevel=0.02)
    # Por dentro: quemado y un lío de cables colgando.
    box((0.04, 1.5, 1.6), (-1.38, 1.0, 0), "negro")
    box((2.4, 0.03, 0.04), (-0.2, 0.9, -0.88), "negro")
    for k, (x, z) in enumerate(((-0.9, 0.4), (-0.3, -0.5), (0.4, 0.2))):
        box((0.04, 0.9, 0.04), (x, 1.5, z), "negro", rot=(10 * (k - 1), 0, 12 * (k - 1)))
    # Puerta arrancada, tirada delante.
    box((0.05, 1.8, 0.9), (1.9, 0.12, -1.2), "oscuro", rot=(80, 20, 0), bevel=0.01)
    cyl(0.03, 0.03, 1.6, (1.93, 0.14, -1.2), "acero", "metal", verts=6, rot=(80, 20, 0))
    return m
