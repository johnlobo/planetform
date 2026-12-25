# Antena: mástil con base, parabólica inclinada hacia el cielo, brazo del alimentador y luz roja.
import kit


def build():
    m = kit.Model("antena")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((1.0, 0.2, 1.0), (0, 0.1, 0), "carbon", bevel=0.02)
    for x in (-0.4, 0.4):
        for z in (-0.4, 0.4):
            cyl(0.04, 0.04, 0.03, (x, 0.215, z), "acero", "metal", verts=6)
    # Mástil en dos tramos y arriostrado.
    cyl(0.2, 0.15, 1.3, (0, 0.85, 0), "blanco", "metal", verts=8)
    cyl(0.15, 0.1, 1.3, (0, 2.1, 0), "blanco", "metal", verts=8)
    cyl(0.18, 0.18, 0.06, (0, 1.5, 0), "oscuro", verts=8)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        beam((sx * 0.4, 0.2, sz * 0.4), (0, 1.5, 0), 0.03, "gris", "metal")
    # Caja de equipos con luces.
    box((0.34, 0.4, 0.2), (0.0, 0.6, -0.3), "oscuro", bevel=0.015)
    box((0.06, 0.06, 0.02), (-0.08, 0.68, -0.41), "verde_luz", "brillo")
    box((0.06, 0.06, 0.02), (0.08, 0.68, -0.41), "luz_calida", "brillo")
    # Cabeza orientable y parabólica (abre hacia -Z y arriba).
    cyl(0.12, 0.12, 0.2, (0, 2.8, 0), "oscuro", verts=8)
    cyl(0.05, 0.9, 0.35, (0, 2.95, 0), "blanco", "metal", verts=12, rot=(-50, 0, 0))
    cyl(0.84, 0.84, 0.02, (0, 3.04, -0.07), "gris", verts=12, rot=(-50, 0, 0))
    # Brazo del alimentador: sale del centro del plato hacia su boca.
    beam((0, 2.97, -0.04), (0, 3.6, -0.6), 0.04, "acero", "metal")
    cyl(0.05, 0.09, 0.14, (0, 3.64, -0.64), "negro", verts=6, rot=(-50, 0, 0))
    # Luz de aviso roja en lo alto del mástil.
    cyl(0.06, 0.05, 0.12, (0, 2.78, 0.16), "rojo_luz", "brillo", verts=6)
    return m
