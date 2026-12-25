# Rueda del róver (eje X): neumático con tacos, llanta naranja y tuercas. Radio 0,45.
import math
import kit


def build():
    m = kit.Model("rover_rueda")
    cyl = m.cyl
    cyl(0.45, 0.45, 0.35, (0, 0, 0), "negro", verts=10, axis="x", bevel=0.02)
    for k in range(10):
        a = k * 2 * math.pi / 10
        m.box((0.37, 0.1, 0.1), (0, math.cos(a) * 0.45, math.sin(a) * 0.45), "carbon", rot=(math.degrees(a), 0, 0))
    cyl(0.28, 0.28, 0.37, (0, 0, 0), "oscuro", verts=10, axis="x")
    cyl(0.2, 0.2, 0.39, (0, 0, 0), "naranja", "metal", verts=6, axis="x")
    for k in range(5):
        a = k * 2 * math.pi / 5
        m.cyl(0.025, 0.025, 0.42, (0, math.cos(a) * 0.12, math.sin(a) * 0.12), "acero", "metal", verts=4, axis="x")
    return m
