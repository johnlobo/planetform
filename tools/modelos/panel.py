# Panel solar: placa inclinada 25° sobre un soporte con dos puntales.
import math
import kit


def build():
    m = kit.Model("panel")
    box, cyl, beam = m.box, m.cyl, m.beam
    TILT = -25.0
    c, s = math.cos(math.radians(TILT)), math.sin(math.radians(TILT))
    CY = 1.35

    def tp(x, y, z):  # punto en el plano de la placa -> modelo
        return (x, CY + y * c - z * s, y * s + z * c)

    # Base atornillada, poste y puntales.
    box((1.0, 0.1, 0.7), (0, 0.05, 0), "oscuro", bevel=0.02)
    for x in (-0.4, 0.4):
        for z in (-0.25, 0.25):
            cyl(0.04, 0.04, 0.03, (x, 0.115, z), "acero", "metal", verts=6)
    cyl(0.07, 0.07, 1.25, (0, 0.72, 0), "gris", "metal", verts=8)
    box((0.22, 0.12, 0.22), (0, 0.16, 0), "oscuro", bevel=0.015)
    for sx in (-1, 1):
        beam((sx * 0.3, 0.12, 0.1), (sx * 0.65, 1.15, 0.28), 0.05, "gris", "metal")
    # Eje de giro y soporte de la placa.
    cyl(0.07, 0.07, 1.5, (0, 1.3, 0.0), "acero", "metal", verts=8, axis="x")
    box((0.5, 0.18, 0.2), (0, 1.3, 0.1), "oscuro", rot=(TILT, 0, 0), bevel=0.01)
    # Marco y células: 4 x 3 de cristal azul con juntas.
    box((2.06, 0.06, 1.46), tp(0, -0.03, 0), "acero", "metal", rot=(TILT, 0, 0), bevel=0.012)
    for i in range(4):
        for j in range(3):
            x = -0.75 + i * 0.5
            z = -0.47 + j * 0.47
            box((0.46, 0.03, 0.43), tp(x, 0.015, z), "azul_panel", "metal", rot=(TILT, 0, 0))
            for k in (-0.115, 0.115):  # dos hilos de contacto por célula
                box((0.01, 0.006, 0.4), tp(x + k, 0.032, z), "acero", "metal", rot=(TILT, 0, 0))
    # Caja de conexiones detrás, con luz de estado y cable al poste.
    box((0.32, 0.2, 0.14), tp(0.6, -0.16, 0.5), "carbon", rot=(TILT, 0, 0), bevel=0.01)
    box((0.05, 0.03, 0.02), tp(0.6, -0.16, 0.42), "verde_luz", "brillo", rot=(TILT, 0, 0))
    beam(tp(0.45, -0.18, 0.5), (0.07, 1.1, 0.07), 0.03, "negro")
    return m
