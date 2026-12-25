# Carcasa del cabezal de recoger: cilindro corto hacia -Z, con collarín.
import kit


def build():
    m = kit.Model("mano_taladro")
    m.cyl(0.028, 0.028, 0.04, (0, 0, -0.13), "acero", "metal", verts=8, axis="z", bevel=0.002)
    m.cyl(0.032, 0.032, 0.008, (0, 0, -0.115), "oscuro", verts=8, axis="z")
    return m
