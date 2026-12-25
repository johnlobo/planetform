# Compresor: dos tanques tumbados sobre un patín y un ventilador grande arriba (gira).
import kit


def build():
    m = kit.Model("compresor")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((2.2, 0.4, 1.8), (0, 0.2, 0), "oscuro", bevel=0.03)
    for k in range(7):
        box((0.12, 0.04, 0.05), (-0.9 + k * 0.3, 0.42, -0.85), "amarillo" if k % 2 == 0 else "negro")
    # Tanques tumbados (eje X) con tapas y bandas.
    for sz in (-0.45, 0.45):
        cyl(0.38, 0.38, 1.7, (0, 0.8, sz), "violeta", "metal", verts=10, axis="x")
        for sx in (-1, 1):
            m.sphere(0.38, (sx * 0.85, 0.8, sz), "violeta", "metal", segs=10, rings=4)
        for x in (-0.55, 0.0, 0.55):
            cyl(0.4, 0.4, 0.07, (x, 0.8, sz), "morado", verts=10, axis="x")
        for sx in (-0.5, 0.5):
            box((0.1, 0.4, 0.5), (sx, 0.4, sz), "carbon")
    # Carcasa del ventilador con rejilla y cuatro soportes.
    cyl(0.7, 0.7, 0.5, (0, 1.6, 0), "gris", "metal", verts=8, bevel=0.015, caps=False)
    cyl(0.72, 0.72, 0.06, (0, 1.88, 0), "carbon", verts=8)
    for sx in (-0.4, 0.4):
        for sz in (-0.4, 0.4):
            beam((sx, 1.3, sz * 0.6), (sx * 0.9, 1.4, sz), 0.07, "acero", "metal")
    box((1.3, 0.04, 0.04), (0, 1.98, 0), "carbon")
    box((0.04, 0.04, 1.3), (0, 1.98, 0), "carbon")
    # Ventilador.
    m.pivot("Rotor", (0, 1.8, 0))
    cyl(0.1, 0.1, 0.12, (0, 1.8, 0), "acero", "metal", verts=6, g="Rotor")
    for k in range(3):
        box((1.1, 0.04, 0.24), (0, 1.8, 0), "blanco", "metal", rot=(12, k * 60, 0), g="Rotor")
    # Salida de gas con luz.
    box((0.5, 0.12, 0.04), (0, 0.25, -0.91), "violeta", "brillo")
    m.pivot("Luz", (0.9, 1.0, -0.95))
    box((0.1, 0.1, 0.04), (0.9, 1.0, -0.98), "verde_luz", "brillo", g="Luz")
    return m
