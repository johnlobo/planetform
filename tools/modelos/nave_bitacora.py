# Consola de la bitácora del puente (1,4 x 1,0 x 0,7): pantalla ámbar inclinada, teclado y asa.
# Origen en la cubierta, centro de la base; la pantalla mira a +Z.
import kit


def build(arg=None):
    m = kit.Model("nave_bitacora")
    box, cyl = m.box, m.cyl
    box((1.4, 1.0, 0.7), (0, 0.5, 0), "carbon", "metal", bevel=0.03)
    box((1.3, 0.08, 0.6), (0, 1.02, 0.0), "oscuro", rot=(40, 0, 0), bevel=0.01)
    box((1.2, 0.04, 0.5), (0, 1.08, -0.1), "naranja_gas", "brillo", rot=(40, 0, 0))
    for k in range(5):
        box((0.9 - 0.1 * k, 0.02, 0.03), (0, 1.1 + 0.01 * k, -0.18 + 0.1 * k), "marron", rot=(40, 0, 0))
    box((0.8, 0.04, 0.3), (0, 0.78, -0.4), "negro", rot=(-10, 0, 0))
    box((0.04, 0.2, 0.04), (-0.55, 0.9, -0.35), "acero", "metal")
    box((0.04, 0.2, 0.04), (0.55, 0.9, -0.35), "acero", "metal")
    for k in range(3):
        box((0.1, 0.06, 0.04), (0.45 - k * 0.2, 0.5, -0.36), "naranja", "brillo")
    return m
