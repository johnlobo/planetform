# Hélice del dron (gira sobre Y): buje y dos palas.
import kit


def build():
    m = kit.Model("dron_helice")
    m.cyl(0.04, 0.04, 0.05, (0, 0, 0), "acero", "metal", verts=6)
    m.box((0.5, 0.015, 0.07), (0, 0.01, 0), "negro", "metal", rot=(0, 0, 0), bevel=0.003)
    m.box((0.07, 0.015, 0.5), (0, 0.0, 0), "carbon", "metal", bevel=0.003)
    return m
