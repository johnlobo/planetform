# Terminal: consola con pantalla inclinada, teclado y ranura para chips.
import kit


def build():
    m = kit.Model("terminal")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Mueble con zócalo, frente con rejilla y tapa naranja.
    box((1.2, 0.1, 0.7), (0, 0.05, 0), "negro", bevel=0.01)
    box((1.16, 0.85, 0.66), (0, 0.525, 0), "oscuro", bevel=0.02)
    box((1.22, 0.07, 0.72), (0, 0.965, 0), "naranja", bevel=0.015)
    for k in range(5):
        box((0.5, 0.025, 0.02), (-0.28, 0.35 + k * 0.07, -0.335), "negro")
    box((0.3, 0.3, 0.02), (0.38, 0.5, -0.335), "carbon")
    box((0.04, 0.04, 0.02), (0.38, 0.6, -0.345), "verde_luz", "brillo")
    # Teclado sobre la tapa.
    box((0.7, 0.03, 0.22), (-0.2, 1.015, -0.18), "carbon", rot=(-6, 0, 0), bevel=0.008)
    for r in range(3):
        for c in range(8):
            box((0.07, 0.015, 0.05), (-0.46 + c * 0.075, 1.04 + r * 0.004 - 0.0, -0.25 + r * 0.06), "gris", rot=(-6, 0, 0))
    # Ranura de chips con luz.
    box((0.3, 0.04, 0.12), (0.35, 1.01, -0.2), "negro", bevel=0.008)
    box((0.26, 0.02, 0.03), (0.35, 1.035, -0.2), "pantalla", "brillo")
    # Pantalla: marco inclinado 15°, cristal y brazo.
    box((0.14, 0.3, 0.12), (0, 1.15, 0.2), "carbon", bevel=0.01)
    box((1.1, 0.7, 0.08), (0, 1.35, 0.1), "oscuro", rot=(15, 0, 0), bevel=0.02)
    box((0.95, 0.55, 0.02), (0, 1.35, 0.05), "pantalla", "brillo", rot=(15, 0, 0))
    # Líneas de texto sobre el cristal.
    for k in range(4):
        box((0.5 - k * 0.07, 0.025, 0.004), (-0.15 - k * 0.03, 1.52 - k * 0.1, 0.035 - k * 0.0), "azul_oscuro", rot=(15, 0, 0))
    return m
