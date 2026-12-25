# Reactor de la sala de máquinas. Origen en el centro del cilindro del código (2,6 de alto, r 1).
# En el juego brilla azul (la luz la pone el código); aquí los tubos de refrigeración brillan poco.
import math
import kit


def build(arg=None):
    m = kit.Model("nave_reactor")
    box, cyl, beam = m.box, m.cyl, m.beam
    # Cuerpo en tres anillos con juntas.
    cyl(1.05, 1.0, 0.9, (0, -0.85, 0), "gris", verts=10, bevel=0.01)
    cyl(1.0, 0.95, 0.9, (0, 0.05, 0), "acero", "metal", verts=10, bevel=0.01)
    cyl(0.95, 0.9, 0.8, (0, 0.9, 0), "gris", verts=10, bevel=0.01)
    for y in (-0.4, 0.5):
        cyl(1.12, 1.12, 0.16, (0, y, 0), "oscuro", "metal", verts=10)
        cyl(1.13, 1.13, 0.05, (0, y, 0), "cian", "brillo", verts=10)
    # Base con collar y pernos.
    cyl(1.25, 1.25, 0.25, (0, -1.3, 0), "negro", "metal", verts=10, bevel=0.02)
    for k in range(10):
        a = math.radians(k * 36)
        cyl(0.05, 0.05, 0.1, (1.12 * math.cos(a), -1.14, 1.12 * math.sin(a)), "acero", "metal", verts=6)
    # Núcleo visible: barras brillantes en una ventana alrededor.
    for k in range(6):
        a = math.radians(k * 60 + 30)
        cyl(0.07, 0.07, 1.4, (1.02 * math.cos(a), 0.05, 1.02 * math.sin(a)), "cian", "brillo", verts=6)
    # Tapa: cúpula y tubo de escape con rejilla.
    cyl(0.9, 0.55, 0.3, (0, 1.4, 0), "oscuro", "metal", verts=10)
    cyl(0.2, 0.2, 1.2, (0, 2.2, 0), "negro", verts=6)
    cyl(0.28, 0.28, 0.12, (0, 2.8, 0), "gris", "metal", verts=6)
    # Tubos de refrigeración por fuera.
    for k in range(4):
        a = math.radians(k * 90 + 45)
        x, z = 1.0 * math.cos(a), 1.0 * math.sin(a)
        beam((x, -0.9, z), (x * 1.18, 1.1, z * 1.18), 0.1, "cobre", "metal")
    # Cuadro de mandos en el costado -Z, apagado y con una luz roja.
    box((0.7, 0.55, 0.14), (0, -0.2, -1.12), "negro", bevel=0.02)
    box((0.5, 0.2, 0.02), (0, -0.1, -1.2), "azul_oscuro")
    box((0.08, 0.08, 0.03), (0.22, -0.3, -1.2), "rojo_luz", "brillo")
    return m
