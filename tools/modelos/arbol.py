# Árbol: pino low poly de tronco con raíces y tres pisos de copa con ramas. El modificado (más grande en el juego)
# lleva la copa azul verdosa y frutos que brillan.
import math
import kit


def build(variant="arbol"):
    mod = variant == "arbol_modificado"
    m = kit.Model(variant)
    box, cyl, beam = m.box, m.cyl, m.beam
    hoja = "verde_azul" if mod else "verde_oscuro"
    hoja2 = "verde_azul" if mod else "verde"
    cyl(0.16, 0.1, 1.5, (0, 0.75, 0), "marron", verts=6, bevel=0.01)
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        beam((math.cos(a) * 0.32, 0.0, math.sin(a) * 0.32), (math.cos(a) * 0.1, 0.35, math.sin(a) * 0.1), 0.09, "marron")
    # Copa en tres pisos; cada uno, un cono grande con faldón en otro tono.
    for k in range(3):
        r = 0.95 - k * 0.22
        y = 1.5 + k * 0.65
        cyl(r, 0.02, 1.4, (0, y, 0), hoja if k % 2 == 0 else hoja2, verts=7)
        cyl(r * 1.04, r * 0.96, 0.08, (0, y - 0.66, 0), "verde_oscuro" if not mod else "azul_oscuro", verts=7)
    cyl(0.04, 0.0, 0.3, (0, 3.45, 0), hoja, verts=4)
    # Ramitas que asoman.
    for k in range(5):
        a = k * 2 * math.pi / 5 + 0.2
        beam((math.cos(a) * 0.1, 1.2, math.sin(a) * 0.1), (math.cos(a) * 0.5, 1.45, math.sin(a) * 0.5), 0.05, "marron")
    if mod:
        for k in range(5):
            a = k * 2 * math.pi / 5
            m.sphere(0.09, (math.cos(a) * 0.55, 1.7 + (k % 2) * 0.6, math.sin(a) * 0.55), "hielo", "brillo", segs=6, rings=3)
    return m
