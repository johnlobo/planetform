# Consola de pared del puente (3,2 x 1,0 x 0,7) con pantalla inclinada. Origen en la cubierta, centro
# de la base; la cara de la pantalla mira a +Z.
import kit


def build(arg=None):
    m = kit.Model("nave_consola_pared")
    box, cyl = m.box, m.cyl
    box((3.2, 1.0, 0.7), (0, 0.5, 0), "carbon", "metal", bevel=0.03)
    box((3.2, 0.1, 0.5), (0, 1.0, 0.12), "oscuro", rot=(40, 0, 0), bevel=0.01)
    box((2.6, 0.04, 0.5), (0, 1.1, 0.2), "cian", "brillo", rot=(40, 0, 0))
    for k in range(6):
        box((0.1, 0.06, 0.06), (-1.2 + k * 0.45, 0.78, 0.36), "verde_luz" if k % 2 == 0 else "naranja", "brillo")
    for k in range(6):
        box((0.4, 0.04, 0.02), (-1.2 + k * 0.45, 0.4, 0.36), "negro")
    return m
