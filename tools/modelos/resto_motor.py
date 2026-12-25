# Resto 5 (motor): tobera quemada con anillo de inyectores. Sistema del motor del código:
# origen en el centro del cuerpo, eje a lo largo de X (la parte ancha hacia -X, 3,2 de largo).
import math
import kit


def build(arg=None):
    b = arg == "b"
    m = kit.Model("resto_motor")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Campana: ancha a -X (r 1,9) y estrecha a +X (r 0,9).
    cyl(1.9, 0.9, 3.2, (0, 0, 0), "carbon", "metal", verts=10, axis="x", bevel=0.01)
    # Interior quemado (anillo oscuro en la boca) y garganta.
    cyl(1.7, 1.7, 0.1, (-1.62, 0, 0), "negro", verts=10, axis="x")
    cyl(0.5, 0.5, 0.15, (1.6, 0, 0), "negro", verts=8, axis="x")
    # Tapa-placa trasera del código (r 1,75, 0,12 de grosor) y anillo naranja.
    cyl(1.75, 1.75, 0.12, (-1.55, 0, 0), "oscuro", verts=10, axis="x")
    cyl(1.35, 1.35, 0.25, (0.2, 0, 0), "naranja" if not b else "amarillo", verts=10, axis="x")
    # Nervios longitudinales de la campana y bridas.
    for k in range(10):
        a = math.radians(k * 36)
        y, z = math.cos(a), math.sin(a)
        beam((-1.5, 1.75 * y, 1.75 * z), (1.3, 0.95 * y, 0.95 * z), 0.09, "acero", "metal")
    for x, r in ((-0.7, 1.58), (0.8, 1.15)):
        cyl(r, r, 0.14, (x, 0, 0), "gris", "metal", verts=10, axis="x")
    # Inyectores en la parte ancha: seis bocas.
    for k in range(6):
        a = math.radians(k * 60 + 15)
        cyl(0.2, 0.28, 0.35, (-1.7, 1.0 * math.cos(a), 1.0 * math.sin(a)), "oscuro", "metal", verts=6, axis="x")
    # Un trozo arrancado: placa abierta y tuberías de combustible colgando.
    box((0.04, 1.0, 0.9), (0.3, 0.9, 1.45), "negro", rot=(40, 0, 0))
    for z in (-0.5, 0.3):
        beam((-1.3, -1.7, z), (-0.2, -2.2, z + 0.3), 0.06, "cobre", "metal")
    beam((-1.3, -1.7, -0.5), (-1.9, -2.1, -0.9), 0.05, "negro")
    return m
