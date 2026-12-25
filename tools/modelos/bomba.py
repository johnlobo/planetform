# Bomba de agua: base de hormigón, depósito naranja con ventana de nivel, tubería y cabezal que bombea.
import kit


def build():
    m = kit.Model("bomba")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((1.4, 0.3, 1.4), (0, 0.15, 0), "gris", bevel=0.03)
    for sx in (-0.55, 0.55):
        for sz in (-0.55, 0.55):
            cyl(0.05, 0.05, 0.04, (sx, 0.32, sz), "acero", "metal", verts=6)
    cyl(0.45, 0.45, 1.2, (0, 0.9, 0), "naranja", "metal", verts=10, bevel=0.01)
    for y in (0.45, 1.35):
        cyl(0.48, 0.48, 0.08, (0, y, 0), "oscuro", verts=10)
    cyl(0.4, 0.3, 0.12, (0, 1.56, 0), "gris", "metal", verts=10)
    # Ventana de nivel con agua.
    box((0.3, 0.8, 0.06), (0, 0.9, -0.42), "negro", bevel=0.01)
    box((0.22, 0.7, 0.03), (0, 0.9, -0.45), "azul", "brillo")
    # Tubería de salida lateral.
    beam((0.4, 0.6, 0.0), (0.75, 0.6, 0.0), 0.12, "acero", "metal")
    beam((0.75, 0.6, 0.0), (0.75, 0.25, 0.0), 0.12, "acero", "metal")
    cyl(0.1, 0.1, 0.15, (0.75, 0.2, 0.0), "azul_oscuro", verts=8)
    # Cabezal: varilla y tapa, suben y bajan desde y = 1,5.
    m.pivot("Piston", (0, 1.5, 0))
    cyl(0.08, 0.08, 0.6, (0, 1.8, 0), "acero", "metal", verts=6, g="Piston")
    box((0.6, 0.12, 0.25), (0, 2.12, 0), "naranja", "metal", g="Piston", bevel=0.015)
    box((0.1, 0.1, 0.3), (0.0, 2.2, 0), "negro", g="Piston")
    return m
