# Batería: armario bajo con celdas a la vista arriba y una barra que marca la carga (frente -Z).
import kit


def build():
    m = kit.Model("bateria")
    box, cyl = m.box, m.cyl
    box((1.4, 1.2, 0.8), (0, 0.6, 0), "carbon", "metal", bevel=0.03)
    box((1.46, 0.1, 0.86), (0, 0.08, 0), "naranja", bevel=0.01)
    box((1.46, 0.06, 0.86), (0, 1.2, 0), "oscuro", bevel=0.01)
    # Rendijas laterales y asas.
    for sx in (-1, 1):
        for k in range(5):
            box((0.02, 0.04, 0.4), (sx * 0.71, 0.35 + k * 0.1, 0), "negro")
        box((0.05, 0.08, 0.3), (sx * 0.72, 1.0, 0), "acero", "metal")
    # Celdas encima: tres botes con borne y bandas.
    for i in range(3):
        x = -0.4 + i * 0.4
        cyl(0.17, 0.17, 0.3, (x, 1.38, 0), "blanco", "metal", verts=8)
        cyl(0.18, 0.18, 0.05, (x, 1.3, 0), "verde", verts=8)
        cyl(0.05, 0.05, 0.08, (x, 1.56, 0), "cobre", "metal", verts=6)
    box((1.2, 0.05, 0.05), (0, 1.5, 0.0), "cobre", "metal")
    # Panel frontal: marco de la barra y etiquetas.
    box((1.16, 0.26, 0.04), (0, 0.75, -0.41), "negro", bevel=0.01)
    box((0.3, 0.08, 0.02), (-0.4, 0.45, -0.41), "amarillo")
    box((0.08, 0.08, 0.02), (0.45, 0.45, -0.41), "rojo_luz", "brillo")
    # Barra de carga: ancho 1,0 y centrada; el juego la encoge.
    m.pivot("Barra", (0, 0.75, -0.44))
    box((1.0, 0.12, 0.02), (0, 0.75, -0.44), "verde_luz", "brillo", g="Barra")
    return m
