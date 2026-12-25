# Dron recolector: cuerpo central con cámara y luz, cuatro brazos y garras. Las hélices van aparte (dron_helice).
# Sus cuatro motores están en (±0,4, 0,08, ±0,4).
import kit


def build():
    m = kit.Model("dron")
    box, cyl, beam = m.box, m.cyl, m.beam
    box((0.5, 0.18, 0.5), (0, 0, 0), "blanco", "metal", bevel=0.04)
    box((0.3, 0.1, 0.3), (0, 0.13, 0), "gris", "metal", bevel=0.02)
    cyl(0.08, 0.08, 0.06, (0, -0.12, -0.15), "negro", verts=8)
    m.sphere(0.07, (0, -0.1, -0.26), "vidrio", "metal", segs=8, rings=4)
    box((0.2, 0.05, 0.2), (0, -0.12, 0.1), "verde_luz", "brillo")
    box((0.06, 0.04, 0.04), (0, 0.05, -0.26), "rojo_luz", "brillo")
    for sx in (-1, 1):
        for sz in (-1, 1):
            beam((sx * 0.18, 0.0, sz * 0.18), (sx * 0.4, 0.04, sz * 0.4), 0.06, "carbon", "metal")
            cyl(0.07, 0.07, 0.08, (sx * 0.4, 0.04, sz * 0.4), "oscuro", "metal", verts=8)
            beam((sx * 0.4, -0.05, sz * 0.4), (sx * 0.4, -0.22, sz * 0.4), 0.03, "acero", "metal")
    return m
