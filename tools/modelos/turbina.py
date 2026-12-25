# Turbina de viento: mástil cónico, góndola y rotor de tres palas que gira sobre Z (frente -Z).
import math
import kit


def build():
    m = kit.Model("turbina")
    box, cyl = m.box, m.cyl
    cyl(0.4, 0.4, 0.15, (0, 0.075, 0), "carbon", verts=8)
    cyl(0.3, 0.2, 1.9, (0, 1.1, 0), "blanco", "metal", verts=8, bevel=0.01)
    cyl(0.2, 0.12, 2.0, (0, 3.05, 0), "blanco", "metal", verts=8, bevel=0.01)
    cyl(0.28, 0.28, 0.06, (0, 1.2, 0), "rojo", verts=8)
    # Góndola.
    box((0.4, 0.4, 0.9), (0, 4.1, 0.1), "blanco", "metal", bevel=0.05)
    box((0.3, 0.1, 0.5), (0, 4.35, 0.2), "gris", "metal")
    cyl(0.16, 0.12, 0.2, (0, 4.1, -0.45), "oscuro", verts=8, axis="z")
    box((0.06, 0.06, 0.03), (0.12, 4.2, -0.35), "rojo_luz", "brillo")
    # Cola con veleta.
    box((0.04, 0.5, 0.5), (0, 4.45, 0.7), "rojo", rot=(0, 0, 0))
    # Rotor: buje y tres palas largas con punta roja.
    m.pivot("Aspas", (0, 4.1, -0.6))
    cyl(0.14, 0.2, 0.25, (0, 4.1, -0.6), "acero", "metal", verts=8, axis="z", g="Aspas")
    for k in range(3):
        a = k * 120
        r = math.radians(a)
        cx, cy = -math.sin(r) * 1.0, math.cos(r) * 1.0
        box((0.2, 1.7, 0.05), (cx * 0.99, 4.1 + cy * 0.99, -0.6), "blanco", rot=(0, 0, a), g="Aspas", bevel=0.01)
        box((0.2, 0.3, 0.052), (-math.sin(r) * 1.8, 4.1 + math.cos(r) * 1.8, -0.6), "rojo", rot=(0, 0, a), g="Aspas")
    return m
