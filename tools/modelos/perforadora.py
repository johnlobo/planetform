# Perforadora: torre amarilla con broca, motor, depósito de gas y chimenea.
import math
import kit


def build():
    m = kit.Model("perforadora")
    box, cyl, beam = m.box, m.cyl, m.beam

    # --- Patín: dos vigas, chapa con borde de aviso y pies atornillados ---
    for x in (-0.62, 0.62):
        box((0.16, 0.14, 1.7), (x, 0.07, 0), "oscuro", bevel=0.02)
    box((1.5, 0.08, 1.5), (0, 0.18, 0), "oscuro", bevel=0.025)
    box((1.36, 0.02, 1.36), (0, 0.23, 0), "negro")
    for i in range(7):
        box((0.03, 0.025, 1.3), (-0.6 + i * 0.2, 0.235, 0), "oscuro")
    for k in range(8):  # franja de aviso en el frente
        box((0.1875, 0.07, 0.04), (-0.656 + k * 0.1875, 0.18, -0.77), "amarillo" if k % 2 == 0 else "negro")
    for x in (-0.7, 0.7):
        for z in (-0.7, 0.7):
            box((0.22, 0.04, 0.22), (x, 0.02, z), "oscuro", bevel=0.01)
            cyl(0.03, 0.03, 0.04, (x, 0.06, z), "acero", "metal", verts=6)

    # --- Torre: cuatro patas en pirámide con cruces en dos tramos ---
    TOP, BASE_Y, TOP_Y = 0.18, 0.24, 2.85

    def leg(sx, sz, y):
        w = 0.6 + (TOP - 0.6) * (y - BASE_Y) / (TOP_Y - BASE_Y)
        return (sx * w, y, sz * w)

    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for sx, sz in corners:
        beam(leg(sx, sz, BASE_Y), leg(sx, sz, TOP_Y + 0.05), 0.09, "amarillo")
        box((0.16, 0.05, 0.16), leg(sx, sz, BASE_Y + 0.025), "acero", "metal")
    levels = [BASE_Y + 0.15, 1.1, 1.9, TOP_Y]
    for i in range(4):
        a, b = corners[i], corners[(i + 1) % 4]
        for y in levels:
            beam(leg(*a, y), leg(*b, y), 0.05, "amarillo")
        for j in range(3):
            y0, y1 = levels[j], levels[j + 1]
            beam(leg(*a, y0), leg(*b, y1), 0.035, "amarillo")
            beam(leg(*b, y0), leg(*a, y1), 0.035, "amarillo")
    # Corona: bloque con polea y luz de aviso.
    box((0.5, 0.14, 0.5), (0, TOP_Y + 0.12, 0), "oscuro", bevel=0.02)
    cyl(0.16, 0.16, 0.06, (0, TOP_Y + 0.32, 0), "acero", "metal", verts=12, axis="z")
    box((0.06, 0.24, 0.12), (0, TOP_Y + 0.25, 0.06), "oscuro")
    cyl(0.05, 0.04, 0.08, (0.2, TOP_Y + 0.23, 0.2), "verde_luz", "brillo", verts=6)
    # Cabeza de giro (mesa) por donde baja la barra.
    box((0.36, 0.1, 0.36), (0, 2.25, 0), "oscuro", bevel=0.02)
    for sx in (-1, 1):
        beam((sx * 0.18, 2.25, 0), (sx * 0.3, 2.25, 0), 0.06, "oscuro")

    # --- Motor a un lado: carcasa, aletas y escape ---
    box((0.5, 0.5, 0.62), (-0.42, 0.5, 0.35), "amarillo", bevel=0.03)
    for k in range(5):
        box((0.02, 0.36, 0.5), (-0.68, 0.5, 0.17 + k * 0.09), "oscuro")
    box((0.3, 0.06, 0.4), (-0.42, 0.78, 0.35), "oscuro", bevel=0.01)
    cyl(0.045, 0.045, 0.6, (-0.55, 1.05, 0.55), "negro", verts=6)
    cyl(0.06, 0.05, 0.06, (-0.55, 1.36, 0.55), "oscuro", verts=6)
    beam((-0.2, 0.55, 0.3), (0, 0.55, 0.1), 0.06, "negro")  # transmisión

    # --- Depósito de gas tumbado, válvula y chimenea con brillo ---
    cyl(0.2, 0.2, 0.7, (0.42, 0.46, 0.3), "acero", "metal", verts=10, axis="z", bevel=0.02)
    for z in (-0.05, 0.65):
        cyl(0.2, 0.12, 0.08, (0.42, 0.46, z), "acero", "metal", verts=10, axis="z")
    for z in (0.08, 0.52):
        box((0.46, 0.04, 0.05), (0.42, 0.46, z), "oscuro")
        box((0.06, 0.24, 0.05), (0.62, 0.33, z), "oscuro")
        box((0.06, 0.24, 0.05), (0.22, 0.33, z), "oscuro")
    beam((0.42, 0.66, 0.3), (0.42, 0.8, 0.3), 0.05, "acero", "metal")
    cyl(0.07, 0.07, 0.04, (0.42, 0.82, 0.3), "negro", verts=8)
    beam((0.1, 0.32, 0.0), (0.3, 0.38, 0.1), 0.05, "acero", "metal")  # tubo al pozo
    cyl(0.12, 0.16, 0.8, (0.6, 0.7, 0.6), "oscuro", verts=8, bevel=0.01)
    cyl(0.14, 0.14, 0.05, (0.6, 0.95, 0.6), "acero", "metal", verts=8)
    cyl(0.1, 0.1, 0.05, (0.6, 1.11, 0.6), "violeta", "brillo", verts=8)
    # Cuadro de mando con luz.
    box((0.3, 0.4, 0.12), (-0.3, 0.46, -0.6), "oscuro", bevel=0.015)
    box((0.22, 0.12, 0.02), (-0.3, 0.55, -0.67), "negro")
    cyl(0.025, 0.025, 0.03, (-0.37, 0.4, -0.67), "verde_luz", "brillo", verts=6, axis="z")
    # Boca del pozo alrededor de la broca.
    cyl(0.2, 0.24, 0.12, (0, 0.3, 0), "oscuro", verts=10, bevel=0.01)

    # --- Rotor (gira en el juego): barra, broca con espiral y cabezal ---
    m.pivot("Rotor", (0, 0.3, 0))
    cyl(0.03, 0.12, 1.2, (0, 0.9, 0), "acero", "metal", verts=6, g="Rotor")  # punta bajo el suelo
    box((0.09, 1.0, 0.09), (0, 1.75, 0), "acero", "metal", g="Rotor")        # barra cuadrada
    box((0.5, 0.06, 0.06), (0, 2.2, 0), "amarillo", "metal", g="Rotor")
    for f in range(2):
        for s in range(14):
            t = s / 13
            ang = f * math.pi + t * math.pi * 3
            r = 0.035 + 0.08 * t
            box((0.05, 0.03, 0.09), (math.cos(ang) * r, 0.4 + t * 0.85, math.sin(ang) * r),
                "acero", "metal", rot=(0, -math.degrees(ang), 18), g="Rotor")
    return m
