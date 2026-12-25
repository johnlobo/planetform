# Ala de la nave principal: 9 x 0,5 x 16 ("a", la larga) o 7 x 0,5 x 8 ("b", la quemada).
# Origen en el centro del ala; la raíz mira a -Z... el código la gira como las cajas de antes.
import kit


def build(arg="a"):
    m = kit.Model("nave_ala")
    box, cyl, beam = m.box, m.cyl, m.beam
    sx, sz = (9.0, 16.0) if arg == "a" else (7.0, 8.0)
    skin = "blanco_calido" if arg == "a" else "carbon"
    box((sx, 0.5, sz), (0, 0, 0), skin, "metal", bevel=0.04)
    # Costuras de los paneles y remaches.
    for k in range(1, int(sz // 2)):
        z = -sz / 2 + k * 2.0
        box((sx - 0.2, 0.03, 0.06), (0, 0.255, z), "gris", "metal")
    for k in range(1, 4):
        x = -sx / 2 + k * sx / 4
        box((0.06, 0.03, sz - 0.2), (x, 0.255, 0), "gris", "metal")
    # Franja naranja de la punta y número.
    box((sx - 0.6, 0.04, 0.9), (0, 0.26, -sz / 2 + 0.9), "naranja")
    box((0.9, 0.04, 1.2), (-sx / 4, 0.26, sz / 4), "negro")
    # Alerones: bisagras hundidas en el borde de salida.
    for k in range(3 if arg == "a" else 2):
        z = -sz / 2 + 2.5 + k * (sz / 3.4)
        box((sx * 0.55, 0.05, 1.2), (sx * 0.2, 0.26, z), "oscuro")
    # Borde inferior, larguero y luz de punta.
    box((sx - 0.4, 0.12, 0.3), (0, -0.3, 0), "carbon", "metal")
    box((0.3, 0.2, 0.3), (0, 0.3, sz / 2 - 0.2), "rojo_oscuro")
    if arg == "b":
        box((2.0, 0.06, 2.4), (1.2, 0.27, -0.8), "negro", rot=(0, 15, 0))  # quemado
    return m
