# Góndola de motor de la nave principal (4,8 de largo, r 0,9): toma de aire en -X, tobera quemada en +X,
# pilón de unión debajo. Origen en el centro del eje; apoya por el pilón en y = -1,0.
import math
import kit


def build(arg=None):
    m = kit.Model("nave_motor")
    box, cyl, beam = m.box, m.cyl, m.beam
    cyl(0.9, 0.9, 3.4, (0, 0, 0), "blanco_calido", "metal", verts=10, axis="x", bevel=0.01)
    cyl(0.75, 0.95, 0.5, (-2.2, 0, 0), "gris", "metal", verts=10, axis="x")  # toma de aire
    cyl(0.6, 0.6, 0.2, (-2.45, 0, 0), "negro", verts=10, axis="x")
    for k in range(5):
        a = math.radians(k * 72)
        beam((-2.45, 0.5 * math.cos(a), 0.5 * math.sin(a)), (-2.45, 0.0, 0.0), 0.05, "acero", "metal")
    # Tobera: campana quemada con anillo naranja.
    cyl(0.95, 1.15, 0.9, (2.15, 0, 0), "carbon", "metal", verts=10, axis="x")
    cyl(0.8, 0.8, 0.12, (2.6, 0, 0), "negro", verts=10, axis="x")
    cyl(0.93, 0.93, 0.2, (1.6, 0, 0), "naranja", verts=10, axis="x")
    for x in (-1.0, 0.4):
        cyl(0.93, 0.93, 0.08, (x, 0, 0), "oscuro", verts=10, axis="x")
    # Costuras, remaches y parche chamuscado.
    box((2.2, 0.04, 0.5), (0.2, 0.9, 0.0), "gris", "metal")
    box((1.2, 0.04, 0.6), (-0.4, 0.9, 0.0), "carbon", rot=(0, 10, 0))
    # Pilón y soporte.
    box((1.6, 0.9, 0.18), (0.0, -0.85, 0), "carbon", "metal", bevel=0.02)
    box((2.4, 0.1, 0.8), (0.0, -1.3, 0), "oscuro", "metal", bevel=0.02)
    # Luz de posición, apagada.
    box((0.14, 0.14, 0.14), (-2.1, 0.9, 0.3), "rojo_oscuro")
    return m
