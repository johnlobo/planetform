# Pata del tren de aterrizaje: tubo de 1 m de largo hacia abajo (origen arriba, y de 0 a -1);
# el juego la estira hasta el suelo.
import kit


def build(arg=None):
    m = kit.Model("nave_tren_pata")
    box, cyl, beam = m.box, m.cyl, m.beam
    cyl(0.22, 0.22, 1.0, (0, -0.5, 0), "carbon", "metal", verts=8)
    cyl(0.14, 0.14, 1.0, (0, -0.5, 0), "acero", "metal", verts=6)
    box((0.7, 0.3, 0.7), (0, -0.05, 0), "oscuro", "metal", bevel=0.03)
    return m
