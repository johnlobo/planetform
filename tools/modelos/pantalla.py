# Pantalla grande y monitor: marco con borde, cristal oscuro, carcasa trasera, poste y peana.
# El código del juego pone encima los textos y las barras (z entre -0,075 y -0,078).
import kit

# nombre -> (ancho, alto, altura del centro)
TAMANOS = {"pantalla": (1.8, 1.2, 1.7), "monitor": (1.0, 0.75, 1.45)}


def build(tipo="pantalla"):
    w, h, c = TAMANOS[tipo]
    m = kit.Model(tipo)
    box, cyl, beam = m.box, m.cyl, m.beam
    # Marco: cuatro tiras (el hueco es del tamaño del cristal), frente en z = -0,06.
    b = 0.05
    box((w + 2 * b, b, 0.12), (0, c + h / 2 + b / 2, 0), "carbon", bevel=0.01)
    box((w + 2 * b, b, 0.12), (0, c - h / 2 - b / 2, 0), "carbon", bevel=0.01)
    for sx in (-1, 1):
        box((b, h, 0.12), (sx * (w / 2 + b / 2), c, 0), "carbon", bevel=0.01)
    # Cristal oscuro, ligeramente hundido; luz tenue de pantalla encendida.
    box((w, h, 0.01), (0, c, -0.061), "vidrio", "brillo")
    box((w, h, 0.05), (0, c, -0.02), "negro")
    # Carcasa trasera con rejillas y luz de encendido en el borde inferior.
    box((w * 0.8, h * 0.8, 0.12), (0, c, 0.12), "oscuro", bevel=0.015)
    for k in range(4):
        box((w * 0.4, 0.02, 0.01), (0, c + 0.1 - k * 0.06, 0.185), "negro")
    box((0.04, 0.02, 0.01), (w / 2 - 0.12, c - h / 2 - b / 2, -0.062), "verde_luz", "brillo")
    # Poste, rótula y peana.
    ph = c - h / 2 - b
    box((0.12, ph, 0.12), (0, ph / 2, 0.02), "gris", "metal", bevel=0.01)
    box((0.2, 0.1, 0.16), (0, ph + 0.02, 0.03), "oscuro", bevel=0.01)
    box((0.6, 0.06, 0.4), (0, 0.03, 0), "oscuro", bevel=0.015)
    for sx in (-0.24, 0.24):
        cyl(0.025, 0.025, 0.02, (sx, 0.07, 0), "acero", "metal", verts=6)
    return m
