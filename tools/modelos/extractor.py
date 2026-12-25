# Extractor: torre de cuatro patas sobre el depósito con una broca que gira. La de titanio, plateada y azul.
import kit


def build(variant="extractor"):
    titanio = variant == "extractor_titanio"
    body = "acero" if titanio else "gris"
    frame = "azul" if titanio else "naranja"
    m = kit.Model(variant)
    box, cyl, beam = m.box, m.cyl, m.beam
    for sx in (-1, 1):
        for sz in (-1, 1):
            beam((sx * 0.8, 0.1, sz * 0.8), (sx * 0.5, 1.9, sz * 0.5), 0.13, frame)
            box((0.34, 0.08, 0.34), (sx * 0.8, 0.04, sz * 0.8), "carbon", bevel=0.01)
    # Travesaños y cabina del motor.
    for z in (-0.65, 0.65):
        box((1.4, 0.08, 0.08), (0, 1.3, z), "oscuro")
    box((1.2, 0.6, 1.2), (0, 2.1, 0), body, "metal", bevel=0.04)
    box((1.3, 0.08, 1.3), (0, 1.78, 0), "oscuro", bevel=0.01)
    box((0.5, 0.4, 0.5), (0.7, 2.55, 0.0), "carbon", bevel=0.03)
    cyl(0.1, 0.1, 0.5, (-0.4, 2.65, 0.3), "acero", "metal", verts=6)
    box((0.3, 0.02, 0.2), (0, 2.42, -0.2), "acero" if not titanio else "azul_oscuro", "metal")
    # Panel con la luz de estado.
    box((0.4, 0.14, 0.06), (0, 2.1, -0.62), "negro", bevel=0.01)
    m.pivot("Luz", (0, 2.1, -0.66))
    box((0.3, 0.08, 0.03), (0, 2.1, -0.66), "verde_luz", "brillo", g="Luz")
    # Broca.
    m.pivot("Rotor", (0, 1.7, 0))
    cyl(0.03, 0.14, 1.0, (0, 1.2, 0), "acero", "metal", verts=5, g="Rotor")
    for k in range(3):
        cyl(0.16 - k * 0.035, 0.16 - k * 0.035, 0.05, (0, 1.4 - k * 0.3, 0), "oscuro", verts=5, g="Rotor")
    return m
