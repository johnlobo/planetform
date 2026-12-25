# Resto 4: cabina con marcos de ventana (el cristal lo pone el código), asientos y consola.
# Sistema del resto (asm): origen en el suelo; la cabina va por X (morro hacia +X rotos), 3,6 x 2,5.
import kit


def build(arg=None):
    b = arg == "b"
    m = kit.Model("resto_cabina")
    box, cyl, beam, prism = m.box, m.cyl, m.beam, m.prism
    hull = "blanco_calido" if not b else "gris"
    # Suelo.
    box((3.6, 0.15, 2.5), (0, 0.075, 0), "carbon", "metal", bevel=0.02)
    # Paredes laterales: zócalo, dintel y montantes (ventana entre medias).
    for s in (-1, 1):
        box((3.4, 0.7, 0.1), (-0.1, 0.35, s * 1.2), hull, "metal", bevel=0.02)
        box((3.4, 0.3, 0.1), (-0.1, 1.85, s * 1.2), hull, "metal", bevel=0.02)
        for mx in (-1.7, -0.5, 0.7, 1.5):
            box((0.1, 1.15, 0.12), (mx, 1.275, s * 1.2), "carbon", "metal", bevel=0.01)
        # Franja y remaches del zócalo.
        box((3.0, 0.1, 0.02), (-0.1, 0.5, s * 1.26), "naranja")
        for k in range(8):
            box((0.05, 0.05, 0.03), (-1.5 + k * 0.4, 0.2, s * 1.26), "oscuro")
    # Techo, pared trasera y morro roto.
    box((3.6, 0.12, 2.6), (-0.1, 2.05, 0), hull, "metal", rot=(0, 0, 3), bevel=0.02)
    box((0.1, 0.08, 2.4), (-0.1, 2.14, 0), "gris", "metal", rot=(0, 0, 3))
    box((0.12, 2.0, 2.5), (-1.85, 1.0, 0), "carbon", "metal", bevel=0.02)
    box((0.14, 0.4, 0.8), (-1.95, 1.4, 0), "oscuro", bevel=0.02)  # escotilla trasera
    # Tobera de proa, en cono (r 0,15 en el techo, 1,25 al morro).
    cyl(1.25, 0.15, 1.6, (2.55, 1.05, 0), "carbon", "metal", verts=8, axis="x", bevel=0.01)
    beam((1.8, 0.2, 1.1), (2.5, 0.0, 1.7), 0.05, "negro")
    # Asientos con arneses (uno caído).
    def seat(x, z, roll=0, yaw=0):
        box((0.6, 0.4, 0.6), (x, 0.35, z), "negro", rot=(0, yaw, roll), bevel=0.04)
        box((0.12, 0.9, 0.55), (x - 0.35, 0.95, z), "carbon", rot=(0, yaw, roll + 8), bevel=0.03)
        box((0.15, 0.2, 0.3), (x - 0.4, 1.5, z), "negro", rot=(0, yaw, roll + 8), bevel=0.03)
        box((0.5, 0.04, 0.05), (x, 0.57, z - 0.2), "rojo_oscuro")
    seat(-0.2, -0.55)
    box((0.6, 0.4, 0.6), (0.1, 0.25, 0.6), "negro", rot=(0, 30, 70), bevel=0.04)  # caído
    box((0.12, 0.9, 0.55), (0.45, 0.35, 0.8), "carbon", rot=(0, 30, 80), bevel=0.03)
    # Consola con pantallas apagadas y una luz tenue.
    box((0.5, 0.8, 2.0), (1.1, 0.4, 0), "oscuro", bevel=0.03)
    box((0.35, 0.05, 1.9), (1.0, 0.82, 0), "carbon", rot=(0, 0, -14))
    m.box((0.06, 0.1, 1.4), (0.84, 0.85, 0), "cian", "brillo")
    for z in (-0.6, 0.0, 0.6):
        box((0.04, 0.3, 0.45), (0.84, 0.62, z), "azul_oscuro", rot=(0, 0, 0))
    for k in range(6):
        box((0.06, 0.04, 0.06), (0.83, 0.72, -0.75 + k * 0.3), "rojo_luz" if k % 3 == 0 else "verde_luz", "brillo")
    # Palanca de mando.
    cyl(0.03, 0.03, 0.4, (0.95, 0.95, -0.2), "acero", "metal", verts=6, rot=(0, 0, 20))
    # Cables colgando del techo.
    for z in (-0.8, 0.3):
        beam((-0.6, 2.0, z), (-0.5, 1.2, z + 0.1), 0.04, "negro")
    if b:
        box((0.9, 0.04, 0.6), (-1.0, 1.0, -0.9), "amarillo", rot=(0, 0, 0))  # manta de emergencia
    return m
