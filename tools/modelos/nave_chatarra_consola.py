# Consola rota (chatarra desmontable). Origen en el suelo, centro de la base; 0,9 x 0,6 x 0,5.
import kit


def build(arg=None):
    m = kit.Model("nave_chatarra_consola")
    box, cyl = m.box, m.cyl
    box((0.9, 0.6, 0.5), (0, 0.3, 0), "carbon", "metal", bevel=0.03)
    box((0.7, 0.04, 0.35), (0.05, 0.62, -0.1), "oscuro", rot=(0, 0, 0))
    box((0.5, 0.03, 0.25), (0.05, 0.64, -0.1), "cian", "brillo")
    box((0.06, 0.3, 0.06), (-0.3, 0.75, 0.15), "negro", rot=(12, 0, 22))
    for k in range(3):
        box((0.08, 0.06, 0.04), (-0.25 + k * 0.2, 0.45, -0.26), "rojo_luz" if k == 0 else "verde_luz", "brillo")
    box((0.5, 0.04, 0.04), (0.25, 0.3, 0.27), "negro", rot=(0, 0, 10))
    return m
