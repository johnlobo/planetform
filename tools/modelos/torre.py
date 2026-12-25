# Torre atmosférica: columna alta con aletas, bocas de gas violeta y hélice arriba.
import math
import kit


def build():
    m = kit.Model("torre")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Zócalo y columna en tramos.
    cyl(1.0, 0.95, 0.25, (0, 0.125, 0), "carbon", verts=8, bevel=0.015)
    cyl(0.85, 0.7, 1.4, (0, 0.95, 0), "blanco", "metal", verts=8, bevel=0.01)
    cyl(0.7, 0.55, 1.4, (0, 2.35, 0), "blanco", "metal", verts=8, bevel=0.01)
    cyl(0.55, 0.4, 1.4, (0, 3.75, 0), "blanco", "metal", verts=8, bevel=0.01)
    cyl(0.4, 0.35, 0.5, (0, 4.65, 0), "gris", "metal", verts=8)
    for y, r in ((1.68, 0.76), (3.08, 0.61), (4.48, 0.45)):
        cyl(r, r, 0.08, (0, y, 0), "azul", verts=8)
    # Aletas inferiores y bocas de gas.
    m.pivot("Luz", (0, 2.0, 0))
    for k in range(4):
        a = k * math.pi / 2
        box((0.1, 1.6, 0.6), (math.cos(a) * 0.78, 0.9, math.sin(a) * 0.78), "gris", "metal", rot=(0, -math.degrees(a), 0), bevel=0.01)
        box((0.24, 0.24, 0.24), (math.cos(a) * 0.55, 2.0, math.sin(a) * 0.55), "violeta", "brillo", rot=(0, -math.degrees(a), 0), g="Luz")
        # Rejillas en cada cara.
        for j in range(3):
            box((0.03, 0.05, 0.36), (math.cos(a) * 0.84, 1.1 + j * 0.15, math.sin(a) * 0.84), "oscuro",
                rot=(0, -math.degrees(a), 0))
    # Mástil y cojinete de la hélice.
    cyl(0.07, 0.07, 0.5, (0, 5.15, 0), "acero", "metal", verts=6)
    cyl(0.15, 0.15, 0.12, (0, 4.95, 0), "oscuro", verts=8)
    # Hélice: tres palas (gira en el juego).
    m.pivot("Rotor", (0, 5.1, 0))
    cyl(0.1, 0.1, 0.1, (0, 5.1, 0), "violeta", "brillo", verts=6, g="Rotor")
    for k in range(3):
        box((1.6, 0.04, 0.22), (0, 5.1, 0), "violeta", "brillo", rot=(10, k * 60, 0), g="Rotor")
    return m
