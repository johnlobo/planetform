# Calentador avanzado: horno grande de dos cuerpos con ventana de lava y chimenea doble.
import kit


def build():
    m = kit.Model("calentador_avanzado")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((2.0, 0.25, 2.0), (0, 0.125, 0), "carbon", bevel=0.02)
    box((1.9, 1.5, 1.9), (0, 1.0, 0), "rojo", "metal", bevel=0.04)
    box((1.6, 0.8, 1.6), (0, 2.05, 0), "rojo_oscuro", "metal", bevel=0.04)
    box((2.0, 0.1, 2.0), (0, 1.8, 0), "negro", bevel=0.015)
    # Ventana de fuego al frente y rejillas.
    box((1.2, 0.8, 0.08), (0, 1.0, -0.95), "negro", bevel=0.015)
    box((1.0, 0.6, 0.04), (0, 1.0, -0.99), "lava", "brillo")
    for k in range(4):
        box((1.0, 0.04, 0.05), (0, 0.8 + k * 0.14, -1.0), "carbon")
    for sx in (-1, 1):
        for k in range(6):
            box((0.03, 0.05, 1.0), (sx * 0.96, 0.7 + k * 0.15, 0), "negro")
    # Chimeneas con anillos.
    for sx in (-0.45, 0.45):
        cyl(0.2, 0.16, 0.9, (sx, 2.85, 0.35), "gris", "metal", verts=8)
        cyl(0.24, 0.24, 0.06, (sx, 2.4, 0.35), "carbon", verts=8)
        cyl(0.24, 0.24, 0.06, (sx, 3.32, 0.35), "carbon", verts=8)
    beam((-0.45, 2.7, 0.0), (0.45, 2.7, 0.0), 0.08, "acero", "metal")
    # Luces de estado.
    box((0.1, 0.1, 0.03), (0.75, 1.65, -0.96), "verde_luz", "brillo")
    box((0.1, 0.1, 0.03), (0.55, 1.65, -0.96), "luz_calida", "brillo")
    return m
