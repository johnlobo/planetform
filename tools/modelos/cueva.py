# Decoración de las cuevas (fase 4): por cada clase (lava, hielo, falda) una formación
# (estalagmita; las estalactitas son la misma vuelta del revés), un racimo de cristales y
# una roca para la entrada, cada uno en dos variantes (a/b). Argumento: "<clase>_<tipo>_<v>".
#
# Medidas, para que el código de sites.gd las escale como las piezas de antes:
# - formación: centrada en el origen, alto 1 (de -0,5 a 0,5) y radio de la base 0,5.
# - cristal: la base en y=0, alto hasta ~1,3 y radio ~0,45.
# - roca: como la roca grande del terreno: radio 1 y de y=-0,3 a 1,3.
import math
import kit

CLASES = {
    # tonos de roca (de más a menos oscuro), brillo, color de los cristales, roca de la entrada
    "lava": {"rocas": ("negro", "carbon", "oscuro"), "brillo": "lava", "cristal": "naranja_gas", "roca": ("negro", "carbon")},
    "hielo": {"rocas": ("hielo", "blanco", "azul"), "brillo": "cian", "cristal": "cian", "roca": ("gris", "hielo")},
    "falda": {"rocas": ("rojo_oscuro", "marron", "naranja"), "brillo": "violeta", "cristal": "violeta", "roca": ("rojo_oscuro", "marron")},
}


def build(arg):
    clase, tipo, v = arg.split("_")
    m = kit.Model("cueva_" + arg)
    fn = {"formacion": formacion, "cristal": cristal, "roca": roca}[tipo]
    fn(m, CLASES[clase], clase, v == "b")
    return m


def formacion(m, c, clase, b):
    a, b2, c3 = c["rocas"]
    cyl = m.cyl
    if clase == "lava":
        # Columnas de basalto hexagonales de distinta altura; la variante "a" lleva una grieta de lava en la base.
        cyl(0.32, 0.2, 1.0, (0, 0, 0), a, verts=6, bevel=0.01)
        cyl(0.22, 0.17, 0.62 if not b else 0.8, (0.33, -0.19 if not b else -0.1, 0.12), b2, verts=6, bevel=0.01)
        cyl(0.18, 0.14, 0.42 if not b else 0.3, (-0.3, -0.29 if not b else -0.35, -0.14), c3, verts=6, bevel=0.01)
        if not b:
            cyl(0.4, 0.4, 0.05, (0, -0.47, 0), c["brillo"], "brillo", verts=8)
        else:
            m.box((0.5, 0.06, 0.12), (0.1, 0.5, 0.0), a, rot=(0, 25, 12))
    elif clase == "hielo":
        # Carámbano: cono fino con un segundo escalón y puntas pequeñas alrededor.
        cyl(0.4, 0.04, 1.0, (0, 0, 0), a if not b else b2, verts=5)
        cyl(0.22, 0.02, 0.55, (0.3, -0.22, 0.1), b2 if not b else c3, verts=5, rot=(0, 0, -8))
        cyl(0.18, 0.02, 0.42, (-0.27, -0.28, -0.1), c3 if not b else a, verts=5, rot=(6, 0, 10))
        cyl(0.46, 0.4, 0.1, (0, -0.45, 0), "gris", verts=7)
        if b:
            m.sphere(0.12, (0, 0.2, 0), "blanco", segs=6, rings=4)
    else:
        # Capas de sedimento apiladas, cada una más estrecha y de otro tono.
        radios = (0.5, 0.4, 0.3, 0.2, 0.1)
        tonos = (a, b2, a, c3, b2)
        y = -0.5
        for i, r in enumerate(radios):
            h = 0.2
            torcido = (0, 0, 4 if b and i % 2 else 0)
            cyl(r, max(r - 0.05, 0.03), h, ((0.04 * i) if b else 0.0, y + h / 2, 0), tonos[i], verts=7, rot=torcido)
            y += h
        if not b:
            m.sphere(0.16, (0.38, -0.4, 0.2), a, segs=5, rings=3, scale=(1, 0.7, 1))


def cristal(m, c, clase, b):
    col = c["cristal"]
    # Cristales de prisma con punta, inclinados hacia fuera. Solo "brillo": una llamada de dibujo.
    if not b:
        spec = [(0.15, 1.0, 0, 0, 0), (0.11, 0.8, 0.2, 0.1, 20), (0.1, 0.65, -0.18, 0.12, -22),
                (0.09, 0.55, 0.05, -0.22, 16)]
    else:
        spec = [(0.13, 0.9, 0.0, 0.0, 6), (0.13, 0.7, 0.24, -0.1, 28), (0.1, 0.6, -0.22, -0.05, -30),
                (0.1, 0.5, -0.05, 0.25, -14), (0.08, 0.4, 0.15, 0.2, 35)]
    for i, (r, h, x, z, tilt) in enumerate(spec):
        ang = math.degrees(math.atan2(x, z)) if (x or z) else 0.0
        # Inclinación hacia fuera del racimo (en el plano que mira al exterior).
        rx = tilt * math.cos(math.radians(ang))
        rz = -tilt * math.sin(math.radians(ang))
        body = h * 0.62
        m.cyl(r, r, body, (x, body / 2 + 0.03, z), col, "brillo", verts=6, rot=(rx, 0, rz))
        tip = h - body
        # La punta sigue el eje inclinado del cuerpo.
        ty = body + tip / 2 + 0.03
        s, cz = math.sin(math.radians(tilt)), math.cos(math.radians(tilt))
        dx = (s * math.sin(math.radians(ang))) * ty
        dz = (s * math.cos(math.radians(ang))) * ty
        m.cyl(r, 0.01, tip, (x + dx, ty * cz, z + dz), col, "brillo", verts=6, rot=(rx, 0, rz))


def roca(m, c, clase, b):
    a, b2 = c["roca"]
    # Roca angulosa: esfera de pocas caras achatada y una más pequeña pegada.
    m.sphere(1.0, (0, 0.45, 0), a, segs=7, rings=4, scale=(1.0, 0.8, 0.9 if not b else 1.1))
    m.sphere(0.55, (0.8 if not b else -0.75, 0.15, 0.3), b2, segs=6, rings=3, scale=(1.0, 0.8, 1.0))
    m.box((0.7, 0.3, 0.6), (-0.2, 1.05, 0.0), b2, rot=(0, 20, 10 if not b else -10), bevel=0.04)
    if clase == "hielo":
        m.sphere(0.6, (0, 0.85, 0), "blanco", segs=6, rings=3, scale=(1.0, 0.35, 1.0))
    elif clase == "falda":
        m.cyl(0.9, 0.85, 0.12, (0, 0.65, 0), "naranja", verts=7)
