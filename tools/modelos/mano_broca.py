# Broca del cabezal de recoger: cono con estrías; el origen es su eje de giro y la punta apunta a -Z.
import kit


def build():
    m = kit.Model("mano_broca")
    m.cyl(0.0, 0.022, 0.08, (0, 0, -0.04), "blanco", verts=5, axis="z")
    for k in range(3):
        m.box((0.004, 0.03, 0.05), (0, 0, -0.03), "blanco", rot=(0, 0, k * 60))
    return m
