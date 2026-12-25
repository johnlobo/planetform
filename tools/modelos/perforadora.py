# Genera models/perforadora.glb con Blender (bpy). Uso:
#   pip install bpy   (Python 3.13)
#   python3 tools/modelos/perforadora.py -- models/perforadora.glb
# Coordenadas como en Godot: P(x, y_arriba, z) -> Blender (x, -z, y). El frente es -Z.
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix

OUT = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)

def P(x, y, z): return Vector((x, -z, y))

MATS = {}
def mat(name, color, metal=0.0, rough=0.7, emit=None, strength=2.0):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = strength
    MATS[name] = m; return m

def srgb(c): return tuple(pow(v, 2.2) for v in c)
AMARILLO = mat("Amarillo", srgb((0.95, 0.68, 0.12)), 0.2, 0.55)
OSCURO = mat("Oscuro", srgb((0.42, 0.44, 0.48)), 0.35, 0.55)
ACERO = mat("Acero", srgb((0.74, 0.76, 0.79)), 0.5, 0.4)
NEGRO = mat("Negro", srgb((0.17, 0.17, 0.18)), 0.1, 0.8)
GAS = mat("Gas", srgb((0.75, 0.6, 1.0)), 0.0, 0.4, srgb((0.45, 0.3, 0.8)), 1.0)
VERDE = mat("Luz", srgb((0.4, 1.0, 0.5)), 0.0, 0.4, srgb((0.3, 1.0, 0.4)), 1.0)

parts, rotor_parts = [], []

def finish(o, m, bevel, into):
    o.data.materials.append(m)
    if bevel > 0:
        mod = o.modifiers.new("b", "BEVEL"); mod.width = bevel; mod.segments = 1
        mod.limit_method = "ANGLE"
    into.append(o); return o

def box(size, pos, m, rot=(0, 0, 0), bevel=0.0, into=None):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.scale = (size[0], size[2], size[1])
    o.rotation_euler = (math.radians(rot[0]), math.radians(-rot[2]), math.radians(rot[1]))
    o.location = P(*pos)
    return finish(o, m, bevel, parts if into is None else into)

def cyl(r1, r2, h, pos, m, verts=8, axis="y", bevel=0.0, into=None, rotz=0):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=h)
    o = bpy.context.object
    if axis == "x": o.rotation_euler = (0, math.radians(90), 0)
    elif axis == "z": o.rotation_euler = (math.radians(90), 0, 0)
    else: o.rotation_euler = (0, 0, math.radians(rotz))
    o.location = P(*pos)
    return finish(o, m, bevel, parts if into is None else into)

def beam(a, b, t, m, into=None):
    a, b = P(*a), P(*b)
    d = b - a
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.scale = (t, t, d.length)
    o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    o.location = (a + b) / 2
    return finish(o, m, 0, parts if into is None else into)

# --- Patín: dos vigas, chapa con borde de aviso y pies atornillados ---
for x in (-0.62, 0.62):
    box((0.16, 0.14, 1.7), (x, 0.07, 0), OSCURO, bevel=0.02)
box((1.5, 0.08, 1.5), (0, 0.18, 0), OSCURO, bevel=0.025)
box((1.36, 0.02, 1.36), (0, 0.23, 0), NEGRO)  # rejilla del suelo
for i in range(7):
    box((0.03, 0.025, 1.3), (-0.6 + i * 0.2, 0.235, 0), OSCURO)
for k in range(8):  # franja de aviso en el frente
    box((0.1875, 0.07, 0.04), (-0.656 + k * 0.1875, 0.18, -0.77), AMARILLO if k % 2 == 0 else NEGRO)
for x in (-0.7, 0.7):
    for z in (-0.7, 0.7):
        box((0.22, 0.04, 0.22), (x, 0.02, z), OSCURO, bevel=0.01)
        cyl(0.03, 0.03, 0.04, (x, 0.06, z), ACERO, verts=6)

# --- Torre: cuatro patas en pirámide con cruces en dos tramos ---
TOP, BASE_Y, TOP_Y = 0.18, 0.24, 2.85
def leg(sx, sz, y):
    w = 0.6 + (TOP - 0.6) * (y - BASE_Y) / (TOP_Y - BASE_Y)
    return (sx * w, y, sz * w)
corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
for sx, sz in corners:
    beam(leg(sx, sz, BASE_Y), leg(sx, sz, TOP_Y + 0.05), 0.09, AMARILLO)
    box((0.16, 0.05, 0.16), leg(sx, sz, BASE_Y + 0.025), ACERO)
levels = [BASE_Y + 0.15, 1.1, 1.9, TOP_Y]
for i in range(4):
    a, b = corners[i], corners[(i + 1) % 4]
    for y in levels:
        beam(leg(*a, y), leg(*b, y), 0.05, AMARILLO)
    for j in range(3):
        y0, y1 = levels[j], levels[j + 1]
        beam(leg(*a, y0), leg(*b, y1), 0.035, AMARILLO)
        beam(leg(*b, y0), leg(*a, y1), 0.035, AMARILLO)
# Corona: bloque con polea y luz de aviso.
box((0.5, 0.14, 0.5), (0, TOP_Y + 0.12, 0), OSCURO, bevel=0.02)
cyl(0.16, 0.16, 0.06, (0, TOP_Y + 0.32, 0), ACERO, verts=12, axis="z")
box((0.06, 0.24, 0.12), (0, TOP_Y + 0.25, 0.06), OSCURO)
cyl(0.05, 0.04, 0.08, (0.2, TOP_Y + 0.23, 0.2), VERDE, verts=6)
# Cabeza de giro (mesa) por donde baja la barra.
box((0.36, 0.1, 0.36), (0, 2.25, 0), OSCURO, bevel=0.02)
for sx in (-1, 1):
    beam((sx * 0.18, 2.25, 0), (sx * 0.3, 2.25, 0), 0.06, OSCURO)

# --- Motor a un lado: carcasa, aletas y escape ---
box((0.5, 0.5, 0.62), (-0.42, 0.5, 0.35), AMARILLO, bevel=0.03)
for k in range(5):
    box((0.02, 0.36, 0.5), (-0.68, 0.5, 0.17 + k * 0.09), OSCURO)
box((0.3, 0.06, 0.4), (-0.42, 0.78, 0.35), OSCURO, bevel=0.01)
cyl(0.045, 0.045, 0.6, (-0.55, 1.05, 0.55), NEGRO, verts=6)
cyl(0.06, 0.05, 0.06, (-0.55, 1.36, 0.55), OSCURO, verts=6)
beam((-0.2, 0.55, 0.3), (0, 0.55, 0.1), 0.06, NEGRO)  # transmisión

# --- Depósito de gas tumbado, válvula y chimenea con brillo ---
cyl(0.2, 0.2, 0.7, (0.42, 0.46, 0.3), ACERO, verts=10, axis="z", bevel=0.02)
for z in (-0.05, 0.65):
    cyl(0.2, 0.12, 0.08, (0.42, 0.46, z), ACERO, verts=10, axis="z")
for z in (0.08, 0.52):
    box((0.46, 0.04, 0.05), (0.42, 0.46, z), OSCURO)
    box((0.06, 0.24, 0.05), (0.62, 0.33, z), OSCURO)
    box((0.06, 0.24, 0.05), (0.22, 0.33, z), OSCURO)
beam((0.42, 0.66, 0.3), (0.42, 0.8, 0.3), 0.05, ACERO)
cyl(0.07, 0.07, 0.04, (0.42, 0.82, 0.3), NEGRO, verts=8)
beam((0.1, 0.32, 0.0), (0.3, 0.38, 0.1), 0.05, ACERO)  # tubo al pozo
cyl(0.12, 0.16, 0.8, (0.6, 0.7, 0.6), OSCURO, verts=8, bevel=0.01)
cyl(0.14, 0.14, 0.05, (0.6, 0.95, 0.6), ACERO, verts=8)
cyl(0.1, 0.1, 0.05, (0.6, 1.11, 0.6), GAS, verts=8)
# Cuadro de mando con luz.
box((0.3, 0.4, 0.12), (-0.3, 0.46, -0.6), OSCURO, bevel=0.015)
box((0.22, 0.12, 0.02), (-0.3, 0.55, -0.67), NEGRO)
cyl(0.025, 0.025, 0.03, (-0.37, 0.4, -0.67), VERDE, verts=6, axis="z")
beam((-0.3, 0.24, -0.6), (-0.3, 0.26, -0.6), 0.12, OSCURO)
# Boca del pozo alrededor de la broca.
cyl(0.2, 0.24, 0.12, (0, 0.3, 0), OSCURO, verts=10, bevel=0.01)

# --- Rotor (gira en el juego): barra, broca con espiral y cabezal ---
R0 = 0.3  # altura del pivote en Godot
def rp(x, y, z): return (x, y - R0, z)
cyl(0.03, 0.12, 1.2, rp(0, 0.9, 0), ACERO, verts=6, into=rotor_parts)  # punta bajo el suelo
box((0.09, 1.0, 0.09), rp(0, 1.75, 0), ACERO, into=rotor_parts)       # barra cuadrada
box((0.5, 0.06, 0.06), rp(0, 2.2, 0), AMARILLO, into=rotor_parts)
for f in range(2):
    for s in range(14):
        t = s / 13
        ang = f * math.pi + t * math.pi * 3
        y = 0.4 + t * 0.85
        r = 0.035 + 0.08 * t
        box((0.05, 0.03, 0.09), rp(math.cos(ang) * r, y, math.sin(ang) * r), ACERO,
            rot=(0, -math.degrees(ang), 18), into=rotor_parts)

def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object; o.name = name; o.data.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for poly in o.data.polygons: poly.use_smooth = False
    return o

body = join(parts, "Cuerpo")
bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
rot = join(rotor_parts, "Rotor")
bpy.context.scene.cursor.location = P(0, R0, 0)
bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
tris = sum(len(p.vertices) - 2 for o in (body, rot) for p in o.data.polygons)
print("TRIS", tris, "MATS", len(body.data.materials), len(rot.data.materials))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True)
