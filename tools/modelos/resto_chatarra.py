# Resto 0: mástil de antena caído con su plato, placas, vigas dobladas y una botella de gas.
# Sistema del resto (asm): origen en el suelo, la estela va por +X. Frente de piezas libre.
# build(arg): "b" cambia la segunda variante (panel solar roto en vez de plato, otros colores).
import math
import kit


def build(arg=None):
    b = arg == "b"
    m = kit.Model("resto_chatarra")
    box, cyl, beam, sph = m.box, m.cyl, m.beam, m.sphere
    hull = "blanco_calido" if not b else "gris"
    # Mástil casi tumbado (78 grados), con travesaños y un par de arriostres.
    c = (0, 1.0, 0)
    d = (math.sin(math.radians(78)), math.cos(math.radians(78)), 0)
    a = (c[0] - d[0] * 2.1, c[1] - d[1] * 2.1, 0)
    e = (c[0] + d[0] * 2.1, c[1] + d[1] * 2.1, 0)
    beam(a, e, 0.14, "acero", "metal")
    for k in range(6):
        t = -1.7 + k * 0.7
        p = (c[0] + d[0] * t, c[1] + d[1] * t, 0)
        box((0.06, 0.06, 0.7 if k % 2 == 0 else 0.5), p, "oscuro", rot=(0, 0, -12 + 6 * k))
        beam((p[0], p[1], -0.3), (p[0] + d[0] * 0.5, p[1] + d[1] * 0.5, 0.0), 0.03, "oscuro")
    # Cabeza del mástil: plato (a) o panel solar roto (b).
    tip = (e[0] - d[0] * 0.15, e[1] - d[1] * 0.15, 0)
    if not b:
        cyl(0.04, 0.62, 0.3, (tip[0], tip[1] + 0.25, 0), "blanco", "metal", verts=10, rot=(0, 0, -25))
        beam((tip[0], tip[1] + 0.35, 0), (tip[0] + 0.3, tip[1] + 0.8, 0), 0.04, "acero", "metal")
        cyl(0.05, 0.05, 0.1, (tip[0] + 0.33, tip[1] + 0.85, 0), "rojo", verts=6)
    else:
        box((1.3, 0.05, 0.9), (tip[0], tip[1] + 0.2, 0), "azul_panel", "metal", rot=(0, 0, -20), bevel=0.01)
        box((0.5, 0.05, 0.9), (tip[0] + 0.95, tip[1] - 0.15, 0.2), "azul_panel", "metal", rot=(0, 30, -50), bevel=0.01)
        for k in range(4):
            box((0.03, 0.06, 0.92), (tip[0] - 0.5 + k * 0.33, tip[1] + 0.22 + k * 0.12, 0), "acero", "metal", rot=(0, 0, -20))
    # Placa grande inclinada (apoyo del mástil), con remaches y pliegue.
    box((1.4, 0.08, 1.0), (1.0, 0.45, 1.3), hull, "metal", rot=(8, 25, 20), bevel=0.02)
    box((1.42, 0.03, 0.1), (1.0, 0.5, 1.3), "naranja", rot=(8, 25, 20))
    for k in range(5):
        box((0.04, 0.03, 0.04), (0.6 + k * 0.2, 0.55 + k * 0.07, 1.0 + k * 0.1), "oscuro", rot=(8, 25, 20))
    # Placa quemada en el suelo.
    box((1.2, 0.08, 0.8), (-0.7, 0.12, -1.1), "carbon", "metal", rot=(-6, 70, 4), bevel=0.02)
    box((0.5, 0.09, 0.4), (-0.5, 0.15, -1.0), "negro", rot=(-6, 70, 4))
    # Vigas doblada y suelta (en I).
    for (pos, rot, ln) in (((1.8, 0.2, -0.4), (0, 40, 14), 1.8), ((2.3, 0.2, -0.9), (0, -20, 0), 0.9)):
        box((ln, 0.04, 0.16), (pos[0], pos[1] + 0.07, pos[2]), hull, "metal", rot=rot)
        box((ln, 0.04, 0.16), (pos[0], pos[1] - 0.07, pos[2]), hull, "metal", rot=rot)
        box((ln, 0.14, 0.03), pos, hull, "metal", rot=rot)
    # Botella de gas tumbada y un tubo de cables.
    cyl(0.28, 0.28, 1.1, (-1.3, 0.3, -0.2), "naranja_gas", "metal", verts=8, rot=(0, 20, 90))
    sph(0.28, (-0.82, 0.3, -0.3), "naranja_gas", "metal", segs=8, rings=3, scale=(1, 0.7, 1))
    cyl(0.1, 0.1, 0.08, (-1.85, 0.3, -0.0), "acero", "metal", verts=6, rot=(0, 20, 90))
    m.torus(0.22, 0.03, (0.4, 0.06, -0.3), "negro", major=10, minor=3)
    m.torus(0.17, 0.03, (0.45, 0.1, -0.3), "rojo_oscuro", major=10, minor=3)
    return m
