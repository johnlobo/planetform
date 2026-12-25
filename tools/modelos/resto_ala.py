# Resto 3: ala arrancada con su larguero, nervios, alerón, luz de posición y raíz rota.
# Sistema del resto (asm): el ala está en el plano XZ con su centro en el origen; el borde de
# ataque va hacia -Z (la placa llega de z=-1,6 a z=0,8; los dientes rotos los pone el código).
import kit


def build(arg=None):
    b = arg == "b"
    m = kit.Model("resto_ala")
    box, cyl, beam, prism = m.box, m.cyl, m.beam, m.prism
    skin = "blanco_calido" if not b else "gris"
    # Piel superior, más estrecha hacia la punta (-X).
    prism([(-4.5, -1.1), (4.5, -1.6), (4.5, 0.8), (-4.5, 0.8)], 0.18, (0, 0, 0), skin, "metal",
          rot=(90, 0, 0))
    # Quilla inferior y larguero.
    box((9.0, 0.12, 0.3), (0, -0.14, -0.4), "carbon", "metal", bevel=0.02)
    # Nervios por encima: costuras y filas de remaches.
    for k in range(7):
        x = -4.0 + k * 1.3
        box((0.06, 0.03, 2.3), (x, 0.1, -0.4), "gris", "metal")
        for z in (-1.3, -0.3, 0.6):
            box((0.05, 0.04, 0.05), (x + 0.2, 0.11, z), "oscuro")
    # Alerón con bisagras, medio colgando.
    box((2.4, 0.08, 0.5), (-2.2, 0.04, 0.55), skin, "metal", rot=(0, 0, 3), bevel=0.01)
    for x in (-3.1, -1.3):
        box((0.12, 0.1, 0.18), (x, 0.0, 0.3), "oscuro")
    # Franja naranja y mancha quemada.
    box((3.0, 0.12, 0.35), (-2.0, 0.1, -1.0), "naranja")
    box((0.5, 0.11, 0.5), (1.5, 0.1, -0.2), "negro", rot=(0, 20, 0))
    box((1.2, 0.11, 0.8), (3.2, 0.095, -0.6), "carbon", rot=(0, -12, 0))
    # Raíz rota: costillas y cables hacia +X.
    for z in (-1.2, -0.5, 0.2, 0.7):
        beam((4.5, 0.0, z), (4.9 + 0.2 * (z > 0), 0.25 + 0.1 * z, z + 0.15), 0.07, "acero", "metal")
    for z in (-0.9, 0.3):
        beam((4.5, 0.08, z), (5.2, -0.1, z + 0.4), 0.03, "negro")
    # Luz de posición rota (apagada) en la punta, y tubo pitot.
    box((0.25, 0.2, 0.25), (-4.4, 0.18, -1.4), "rojo_oscuro", bevel=0.02)
    cyl(0.03, 0.05, 0.9, (-4.9, 0.0, -0.7), "acero", "metal", verts=6, axis="x")
    if b:
        box((0.9, 0.5, 0.25), (-1.0, -0.3, -0.5), "oscuro", bevel=0.04)  # carenado de tren
    return m
