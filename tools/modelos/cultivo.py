# Bancal: jardinera de madera con tierra, brotes, postes y una lámpara violeta arriba. Los frutos van por código.
import kit


def build():
    m = kit.Model("cultivo")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((1.8, 0.45, 0.9), (0, 0.225, 0), "marron", bevel=0.03)
    box((1.9, 0.06, 1.0), (0, 0.45, 0), "marron", bevel=0.01)
    box((1.65, 0.05, 0.75), (0, 0.47, 0), "negro")
    # Brotes: conos verdes en dos filas (mismos sitios que los frutos).
    for i in range(6):
        for j in range(2):
            x, z = -0.65 + i * 0.26, -0.18 + j * 0.36
            cyl(0.09, 0.0, 0.3, (x, 0.62, z), "verde", verts=4)
            for a in (0, 90):
                box((0.2, 0.02, 0.06), (x, 0.55, z), "verde_oscuro", rot=(0, a + 20 * i, 15))
    # Postes y lámpara.
    for sx in (-0.85, 0.85):
        box((0.06, 0.9, 0.06), (sx, 0.85, 0), "marron")
        beam((sx, 1.28, 0.0), (sx * 0.9, 1.28, 0.0), 0.05, "carbon")
    box((1.7, 0.08, 0.26), (0, 1.3, 0), "oscuro", bevel=0.01)
    box((1.6, 0.04, 0.2), (0, 1.25, 0), "violeta", "brillo")
    # Tablillas de la jardinera.
    for k in range(3):
        box((1.84, 0.02, 0.02), (0, 0.1 + k * 0.12, -0.46), "marron")
    box((0.2, 0.12, 0.02), (0, 0.22, -0.46), "colchon", )
    return m
