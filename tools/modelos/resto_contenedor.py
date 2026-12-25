# Contenedor de carga entero (3 x 2 x 2), con chapa ondulada, esquinas, puertas y asas.
# Origen en el centro de la caja (como la caja de antes). build(arg): "oxido" o "azul".
import kit


def build(arg="oxido"):
    m = kit.Model("resto_contenedor")
    box, cyl = m.box, m.cyl
    c, edge = ("rojo_oscuro", "carbon") if arg == "oxido" else ("azul_panel", "carbon")
    if arg == "oxido":
        c = "marron"
    box((3.0, 2.0, 2.0), (0, 0, 0), c, bevel=0.03)
    # Costillas de la chapa.
    for x in (-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2):
        for z in (-1, 1):
            box((0.07, 1.8, 0.04), (x, 0, z * 1.01), c if arg != "oxido" else "rojo_oscuro")
    # Marcos y esquinas.
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                box((0.2, 0.2, 0.2), (sx * 1.4, sy * 0.9, sz * 0.9), edge, "metal", bevel=0.02)
    box((3.0, 0.08, 2.06), (0, 0.98, 0), edge)
    box((3.0, 0.08, 2.06), (0, -0.98, 0), edge)
    # Puertas en el extremo +X con barras de cierre y asas.
    box((0.05, 1.8, 1.8), (1.51, 0, 0), "oscuro", bevel=0.01)
    for z in (-0.4, 0.4):
        cyl(0.03, 0.03, 1.7, (1.56, 0, z), "acero", "metal", verts=6)
        box((0.05, 0.14, 0.1), (1.59, 0.2, z), "acero", "metal")
    box((0.04, 1.8, 0.03), (1.54, 0, 0), "negro")
    # Placa con el número.
    box((0.03, 0.3, 0.7), (-1.51, 0.5, 0.0), "blanco_calido")
    box((0.04, 0.12, 0.4), (-1.52, 0.5, 0.0), "negro")
    return m
