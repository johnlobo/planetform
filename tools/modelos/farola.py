# Farola: poste, brazo con lámpara que se enciende de noche y placa solar pequeña. Lámpara hacia -Z.
import kit


def build():
    m = kit.Model("farola")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Base, poste cónico con anillos y caja de baterías.
    cyl(0.2, 0.17, 0.1, (0, 0.05, 0), "carbon", verts=8, bevel=0.01)
    cyl(0.1, 0.05, 3.0, (0, 1.5, 0), "gris", "metal", verts=8)
    for y in (0.4, 1.4, 2.4):
        cyl(0.085, 0.085, 0.05, (0, y, 0), "oscuro", verts=8)
    box((0.2, 0.3, 0.12), (0, 0.5, 0.1), "oscuro", bevel=0.01)
    box((0.04, 0.04, 0.02), (0, 0.55, 0.0), "verde_luz", "brillo")
    # Brazo hacia el frente, cabeza de la lámpara y pantalla.
    box((0.1, 0.1, 0.1), (0, 3.0, 0), "oscuro", bevel=0.01)
    beam((0, 3.0, 0), (0, 3.0, -0.4), 0.06, "gris", "metal")
    box((0.44, 0.06, 0.34), (0, 3.0, -0.6), "oscuro", bevel=0.012)
    beam((0, 2.95, -0.1), (0, 2.98, -0.45), 0.04, "gris", "metal")
    # Cristal de la lámpara: la luz del juego cambia su brillo.
    m.pivot("Luz", (0, 2.92, -0.6))
    box((0.4, 0.1, 0.3), (0, 2.92, -0.6), "luz_calida", "brillo", g="Luz")
    # Placa solar inclinada con soporte.
    box((0.5, 0.04, 0.4), (0, 3.27, 0.05), "azul_panel", "metal", rot=(-20, 0, 0), bevel=0.006)
    for k in (-1, 0, 1):
        box((0.005, 0.045, 0.4), (k * 0.16, 3.275, 0.05), "acero", "metal", rot=(-20, 0, 0))
    beam((0, 3.05, 0.0), (0, 3.22, 0.05), 0.05, "gris", "metal")
    return m
