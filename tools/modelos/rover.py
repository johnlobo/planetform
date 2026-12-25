# Róver: chasis bajo con morro, cabina abierta con asiento, maletero naranja detrás y antena. Sin ruedas (van aparte).
# Frente -Z. Las ruedas del juego cuelgan en x = ±1,0, z = ±1,05, y = 0,55.
import kit


def build():
    m = kit.Model("rover")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Chasis y faldones naranjas; pasos de rueda.
    box((1.8, 0.35, 3.0), (0, 0.75, 0), "blanco_calido", "metal", bevel=0.05)
    box((1.9, 0.1, 3.1), (0, 0.58, 0), "naranja", bevel=0.02)
    box((1.9, 0.04, 0.3), (0, 0.95, -1.4), "carbon")
    for sx in (-1, 1):
        for z in (-1.05, 1.05):
            box((0.1, 0.5, 0.95), (sx * 0.93, 0.78, z), "carbon", bevel=0.02)
    # Morro inclinado con faros y parabrisas.
    box((1.6, 0.35, 0.8), (0, 1.1, -1.0), "blanco_calido", "metal", bevel=0.05)
    box((1.4, 0.06, 0.5), (0, 1.3, -1.05), "oscuro", rot=(-12, 0, 0))
    box((1.4, 0.45, 0.05), (0, 1.5, -0.6), "vidrio", "metal", rot=(-20, 0, 0))
    for sx in (-1, 1):
        beam((sx * 0.7, 1.25, -0.6), (sx * 0.7, 1.7, -0.5), 0.05, "acero", "metal")
        box((0.3, 0.14, 0.05), (sx * 0.55, 0.98, -1.42), "luz_calida", "brillo")
        box((0.12, 0.1, 0.05), (sx * 0.8, 0.8, -1.5), "rojo_luz", "brillo")
    # Asiento con respaldo y reposacabezas; mandos.
    box((0.7, 0.15, 0.6), (0, 1.0, 0.3), "negro", bevel=0.03)
    box((0.7, 0.6, 0.12), (0, 1.3, 0.6), "negro", bevel=0.03)
    box((0.35, 0.18, 0.1), (0, 1.7, 0.62), "carbon", bevel=0.02)
    box((0.6, 0.12, 0.3), (0, 1.05, -0.25), "oscuro", rot=(-15, 0, 0), bevel=0.02)
    box((0.04, 0.22, 0.04), (0, 1.15, -0.2), "acero", "metal")
    # Maletero con tapa y asas.
    box((1.5, 0.5, 0.8), (0, 1.2, 1.1), "naranja", "metal", bevel=0.04)
    box((1.54, 0.05, 0.84), (0, 1.47, 1.1), "carbon", bevel=0.01)
    for sx in (-1, 1):
        box((0.04, 0.1, 0.3), (sx * 0.77, 1.2, 1.1), "acero", "metal")
    for k in range(3):
        box((1.0, 0.03, 0.02), (0, 1.1 + k * 0.1, 1.51), "carbon")
    # Antena con baliza y panel solar pequeño.
    cyl(0.03, 0.015, 1.2, (0.65, 2.0, 1.35), "carbon", "metal", verts=4)
    m.sphere(0.06, (0.65, 2.62, 1.35), "rojo_luz", "brillo", segs=6, rings=3)
    box((0.5, 0.03, 0.4), (-0.4, 1.52, 1.1), "azul_panel", "metal", rot=(-8, 0, 0))
    return m
