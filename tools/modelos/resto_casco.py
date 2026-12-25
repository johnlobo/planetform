# Resto 5 (casco): media sección de casco transitable. Mismo sistema que "asm" en el código:
# origen en el suelo; largo 7 en X; paredes con hueco en el costado +Z; techo a dos aguas.
import math
import kit


def build(arg=None):
    b = arg == "b"
    m = kit.Model("resto_casco")
    box, cyl, beam = m.box, m.cyl, m.beam
    skin = "blanco_calido" if not b else "gris"
    tilt = math.degrees(math.atan2(0.85, 1.75))
    # Paredes: la del fondo entera, la delantera con un hueco entre -0,9 y 0,9.
    box((7.0, 2.1, 0.14), (0, 1.05, -1.75), skin, "metal", bevel=0.02)
    box((2.6, 2.1, 0.14), (-2.2, 1.05, 1.75), skin, "metal", bevel=0.02)
    box((2.6, 2.1, 0.14), (2.2, 1.05, 1.75), skin, "metal", bevel=0.02)
    # Techo en dos faldones.
    box((7.0, 0.14, 1.95), (0, 2.525, -0.875), skin, "metal", rot=(-tilt, 0, 0), bevel=0.02)
    box((2.4, 0.14, 1.95), (-2.3, 2.525, 0.875), skin, "metal", rot=(tilt, 0, 0), bevel=0.02)
    box((2.4, 0.14, 1.95), (2.3, 2.525, 0.875), skin, "metal", rot=(tilt, 0, 0), bevel=0.02)
    # Cuadernas interiores y exteriores (chamuscadas).
    for x in (-3.4, -1.5, 1.5, 3.4):
        box((0.14, 2.1, 0.2), (x, 1.05, -1.65), "carbon", "metal", bevel=0.01)
        box((0.14, 0.2, 2.0), (x, 2.5, -0.85), "carbon", "metal", rot=(-tilt, 0, 0), bevel=0.01)
        if abs(x) > 1.0:
            box((0.14, 2.1, 0.2), (x, 1.05, 1.65), "carbon", "metal", bevel=0.01)
            box((0.14, 0.2, 2.0), (x, 2.5, 0.85), "carbon", "metal", rot=(tilt, 0, 0), bevel=0.01)
    # Franja naranja y una ventanilla en la pared de fondo.
    box((0.7, 1.6, 0.16), (0.5, 1.0, -1.78), "naranja")
    box((0.9, 0.55, 0.05), (-2.6, 1.25, -1.84), "vidrio", "metal", bevel=0.02)
    box((1.0, 0.65, 0.04), (-2.6, 1.25, -1.82), "carbon", bevel=0.02)
    # Costuras del casco y remaches.
    for k in range(9):
        x = -3.2 + k * 0.8
        box((0.04, 2.0, 0.03), (x, 1.05, -1.84), "gris", "metal")
    for k in range(10):
        box((0.06, 0.06, 0.04), (-3.2 + k * 0.7, 0.2, -1.84), "oscuro")
    # Suelo de rejilla dentro y una tubería a lo largo del fondo.
    box((6.8, 0.06, 3.3), (0, 0.04, 0), "carbon", "metal")
    for k in range(8):
        box((0.04, 0.02, 3.2), (-3.1 + k * 0.9, 0.08, 0), "negro")
    cyl(0.12, 0.12, 6.8, (0, 1.55, -1.55), "cobre", "metal", verts=6, axis="x")
    for x in (-2.8, 0.0, 2.8):
        box((0.1, 0.22, 0.2), (x, 1.55, -1.62), "carbon")
    # Rotura del borde del hueco: dientes de chapa y cables.
    for z, x in ((1.75, -0.9), (1.75, 0.9)):
        box((0.5, 1.2, 0.05), (x * 0.95, 1.7, z + 0.05), "carbon", "metal", rot=(12, 0, 8 * (-1 if x < 0 else 1)))
    for x in (-0.6, 0.5):
        beam((x, 2.5, 0.6), (x * 1.2, 1.4, 1.1), 0.04, "negro")
    return m
