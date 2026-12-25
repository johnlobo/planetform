# Pinzas del cabezal de desmontar: dos garras que se cierran hacia -Z.
import kit


def build():
    m = kit.Model("mano_pinzas")
    for sx in (-1, 1):
        m.box((0.012, 0.016, 0.08), (sx * 0.022, 0, -0.14), "acero", "metal", rot=(0, sx * 12, 0), bevel=0.002)
        m.box((0.014, 0.008, 0.02), (sx * 0.014, 0, -0.178), "rojo", rot=(0, sx * 12, 0))
    m.box((0.05, 0.02, 0.012), (0, 0, -0.1), "oscuro")
    return m
