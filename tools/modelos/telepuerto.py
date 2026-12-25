# Telepuerto: plataforma redonda con tres columnas y un anillo de luz.
import math
import kit


def build():
    m = kit.Model("telepuerto")
    box, cyl, beam = m.box, m.cyl, m.beam
    cyl(1.35, 1.25, 0.18, (0, 0.09, 0), "carbon", verts=12, bevel=0.01)
    cyl(1.25, 1.2, 0.12, (0, 0.24, 0), "gris", "metal", verts=12)
    # Marcas de aviso en el borde.
    for k in range(12):
        a = k * math.tau / 12
        box((0.3, 0.02, 0.07), (math.cos(a) * 1.15, 0.305, math.sin(a) * 1.15), "amarillo" if k % 2 == 0 else "negro",
            rot=(0, -math.degrees(a) + 90, 0))
    # Columnas con base, capitel y bandas.
    for k in range(3):
        a = k * math.tau / 3
        x, z = math.cos(a) * 1.1, math.sin(a) * 1.1
        rot = (0, -math.degrees(a), 0)
        box((0.3, 0.2, 0.3), (x, 0.4, z), "oscuro", rot=rot, bevel=0.015)
        box((0.18, 2.1, 0.18), (x, 1.45, z), "gris", "metal", rot=rot, bevel=0.01)
        box((0.26, 0.16, 0.26), (x, 2.55, z), "oscuro", rot=rot, bevel=0.015)
        for y in (0.9, 1.6):
            box((0.22, 0.05, 0.22), (x, y, z), "azul", rot=rot)
        # Brazo que sostiene el anillo.
        beam((x, 2.55, z), (math.cos(a) * 1.0, 2.6, math.sin(a) * 1.0), 0.07, "gris", "metal")
    # Cable a cada columna desde el centro.
    cyl(0.3, 0.3, 0.1, (0, 0.35, 0), "oscuro", verts=10)
    for k in range(3):
        a = k * math.tau / 3
        beam((0, 0.33, 0), (math.cos(a) * 1.05, 0.33, math.sin(a) * 1.05), 0.05, "negro")
    # Disco y anillo luminosos (cambian con la energía).
    m.pivot("Luz", (0, 0.32, 0))
    cyl(0.9, 0.9, 0.04, (0, 0.34, 0), "violeta", "brillo", verts=10, g="Luz")
    m.torus(1.05, 0.1, (0, 2.6, 0), "violeta", "brillo", major=12, minor=4, g="Luz")
    return m
