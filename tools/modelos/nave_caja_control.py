# Armario de control de la sala de máquinas (1,0 x 1,2 x 0,7). Origen en la cubierta, centro de la base.
# La pantalla está en -Z (hacia la sala).
import kit


def build(arg=None):
    m = kit.Model("nave_caja_control")
    box, cyl = m.box, m.cyl
    box((1.0, 1.2, 0.7), (0, 0.6, 0), "carbon", "metal", bevel=0.03)
    box((0.9, 0.05, 0.6), (0, 1.22, 0), "oscuro", bevel=0.01)
    box((0.7, 0.4, 0.05), (0, 0.9, -0.37), "negro", rot=(-15, 0, 0), bevel=0.01)
    box((0.62, 0.32, 0.03), (0, 0.9, -0.4), "cian", "brillo", rot=(-15, 0, 0))
    for k in range(4):
        box((0.1, 0.06, 0.04), (-0.3 + k * 0.2, 0.5, -0.36), "rojo_luz" if k == 1 else "verde_luz", "brillo")
    for k in range(5):
        box((0.7, 0.02, 0.02), (0, 0.15 + k * 0.05, -0.36), "negro")
    box((0.08, 0.08, 0.4), (0.4, 0.3, 0.45), "negro")
    return m
