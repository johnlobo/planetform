# Liberador de gas: tres tanques naranja sobre un patín y una chimenea que lo suelta.
import kit


def build():
    m = kit.Model("liberador")
    box, cyl, beam, sphere = m.box, m.cyl, m.beam, m.sphere
    # Patín con borde de aviso.
    box((2.4, 0.3, 1.6), (0, 0.15, 0), "carbon", bevel=0.02)
    box((2.44, 0.1, 1.64), (0, 0.35, 0), "oscuro", bevel=0.015)
    for k in range(10):
        box((0.24, 0.04, 0.05), (-1.08 + k * 0.24, 0.41, -0.77), "amarillo" if k % 2 == 0 else "negro")
    # Tanques verticales: cuerpo, tapas redondeadas, bandas y soportes.
    for sx in (-0.7, 0.0, 0.7):
        cyl(0.32, 0.32, 1.4, (sx, 1.1, -0.3), "naranja_gas", "metal", verts=10)
        sphere(0.32, (sx, 1.8, -0.3), "naranja_gas", "metal", segs=10, rings=4)
        sphere(0.32, (sx, 0.4, -0.3), "naranja_gas", "metal", segs=10, rings=4)
        for y in (0.7, 1.5):
            cyl(0.34, 0.34, 0.07, (sx, y, -0.3), "oscuro", verts=10)
        cyl(0.07, 0.07, 0.2, (sx, 2.1, -0.3), "acero", "metal", verts=6)
        cyl(0.12, 0.12, 0.03, (sx, 2.22, -0.3), "negro", verts=8)
    # Colector de tubos entre los tanques y la chimenea.
    beam((-0.7, 2.0, -0.1), (0.6, 2.0, 0.3), 0.08, "acero", "metal")
    beam((0.0, 2.0, -0.1), (0.0, 2.0, 0.1), 0.06, "acero", "metal")
    for sx in (-0.7, 0.0, 0.7):
        beam((sx, 0.7, 0.05), (0.6, 0.55, 0.45), 0.05, "acero", "metal")
    # Chimenea: base ancha, tramo alto y boca con brillo.
    cyl(0.45, 0.35, 0.4, (0.6, 0.6, 0.45), "gris", "metal", verts=6)
    cyl(0.35, 0.25, 3.0, (0.6, 2.3, 0.45), "gris", "metal", verts=6)
    for y in (1.2, 2.2, 3.1):
        cyl(0.3, 0.3, 0.06, (0.6, y, 0.45), "acero", "metal", verts=6)
    cyl(0.3, 0.3, 0.1, (0.6, 3.55, 0.45), "carbon", verts=6)
    # Escalerilla de la chimenea.
    for k in range(8):
        box((0.22, 0.03, 0.03), (0.6, 0.8 + k * 0.3, 0.12), "oscuro")
    for sx in (-0.1, 0.1):
        box((0.03, 2.5, 0.03), (0.6 + sx, 2.0, 0.12), "oscuro")
    # Cuadro con luces en el frente.
    box((0.5, 0.3, 0.1), (-0.9, 0.58, -0.7), "negro", bevel=0.01)
    box((0.08, 0.08, 0.02), (-1.05, 0.58, -0.76), "verde_luz", "brillo")
    box((0.08, 0.08, 0.02), (-0.9, 0.58, -0.76), "luz_calida", "brillo")
    # Luz de la boca: cambia con la energía.
    m.pivot("Luz", (0.6, 3.5, 0.45))
    box((0.4, 0.1, 0.4), (0.6, 3.5, 0.45), "lava", "brillo", g="Luz")
    return m
