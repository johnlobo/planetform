# Kit común para generar los modelos 3D del juego con Blender (bpy).
#
# Uso desde un script de modelo (ver generar.py):
#     m = kit.Model("panel")
#     m.box((2, 0.1, 1.4), (0, 1.3, 0), "azul_panel", "metal", rot=(-25, 0, 0))
#     m.export("models/panel.glb")
#
# - Coordenadas como en Godot: (x, y_arriba, z). El frente es -Z.
# - Cada pieza lleva un color de la paleta (por nombre) y un acabado:
#   "mate", "metal" o "brillo" (emisión). Al exportar, las piezas fijas se
#   juntan en UNA malla con un material por acabado (3 llamadas como máximo).
# - Las piezas que se mueven en el juego van en un grupo con nombre
#   (g="Rotor"/"Brazo"/"Piston"/"Luz"), cuyo punto de giro se declara con
#   m.pivot("Rotor", (x, y, z)). Cada grupo es una malla aparte.
# - El color no va en el material sino en las coordenadas UV: cada cara apunta
#   al centro de su casilla de models/paleta.png. Godot cambia los tres
#   materiales del .glb por los compartidos (machine.gd, _palette_material).
import math
import os
import zlib
import struct

import bpy  # antes que bmesh
import bmesh
from mathutils import Matrix, Vector

FINISHES = ("mate", "metal", "brillo")

# Paleta: (nombre, color sRGB en hexadecimal). 8 columnas x 4 filas = 32 casillas.
PALETTE = [
    ("amarillo", "f2ad1f"), ("naranja", "f28c26"), ("rojo", "e64a33"), ("rojo_oscuro", "9c2f24"),
    ("oscuro", "6b7078"), ("gris", "8c9199"), ("acero", "bcc2c9"), ("blanco", "e3e6e8"),
    ("negro", "2b2c2e"), ("carbon", "46484c"), ("azul", "4d8cf2"), ("azul_panel", "264099"),
    ("azul_oscuro", "1a2a5c"), ("cian", "4de6ff"), ("violeta", "bf99ff"), ("morado", "7a52cc"),
    ("verde_luz", "66ff80"), ("verde", "4a9a52"), ("lava", "ff5a1a"), ("luz_calida", "ffd98c"),
    ("colchon", "e6e6db"), ("manta", "3366b3"), ("cobre", "c97a3d"), ("naranja_gas", "ff9940"),
    ("vidrio", "08101a"), ("pantalla", "4de6ff"), ("marron", "7a5a3c"), ("hielo", "bfe8ff"),
    ("blanco_calido", "f5f0e6"), ("verde_oscuro", "2e5e36"), ("rojo_luz", "ff4d40"), ("verde_azul", "33998c"),
]
COLUMNS, ROWS, CELL = 8, 4, 8  # casillas y píxeles por casilla
INDEX = {name: i for i, (name, _) in enumerate(PALETTE)}


def _hex(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def write_palette(path):
    """Escribe la paleta como PNG (sin dependencias)."""
    width, height = COLUMNS * CELL, ROWS * CELL
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            i = (y // CELL) * COLUMNS + (x // CELL)
            raw += bytes(_hex(PALETTE[i][1]))

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def cell_uv(color):
    i = INDEX[color]
    col, row = i % COLUMNS, i // COLUMNS
    # En glTF la V crece hacia abajo; en Blender hacia arriba: la fila 0 está arriba.
    return ((col + 0.5) / COLUMNS, 1.0 - (row + 0.5) / ROWS)


def P(x, y, z):
    """Punto de Godot a Blender."""
    return Vector((x, -z, y))


# Cambio de base Godot -> Blender, para girar con los ángulos de Godot.
_C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def _rot(rot):
    """Rotación como la de Godot (grados, orden YXZ) expresada en ejes de Blender."""
    rx, ry, rz = (math.radians(a) for a in rot)
    gx = Matrix.Rotation(rx, 3, "X")
    gy = Matrix.Rotation(ry, 3, "Y")
    gz = Matrix.Rotation(rz, 3, "Z")
    return _C @ (gy @ gx @ gz) @ _C.inverted()


class Model:
    def __init__(self, name):
        self.name = name
        self.pivots = {}
        self._geo = {}  # (grupo, acabado) -> bmesh

    def pivot(self, group, pos):
        self.pivots[group] = pos

    # --- Primitivas -------------------------------------------------------
    def _add(self, bm, color, group, finish):
        """Pasa las caras de bm (temporal) a la malla de su grupo y acabado."""
        assert finish in FINISHES, finish
        uv_layer = bm.loops.layers.uv.verify()
        uv = cell_uv(color)
        for f in bm.faces:
            f.smooth = False
            for loop in f.loops:
                loop[uv_layer].uv = uv
        key = (group, finish)
        if key not in self._geo:
            self._geo[key] = bmesh.new()
            self._geo[key].loops.layers.uv.verify()
        mesh = bpy.data.meshes.new("t")
        bm.to_mesh(mesh)
        bm.free()
        self._geo[key].from_mesh(mesh)
        bpy.data.meshes.remove(mesh)

    @staticmethod
    def _bevel(bm, width, only_sharp=0.0):
        if width <= 0:
            return
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and
                 e.link_faces[0].normal.angle(e.link_faces[1].normal) > only_sharp]
        bmesh.ops.bevel(bm, geom=edges, offset=width, segments=1, affect="EDGES")

    def box(self, size, pos, color, finish="mate", rot=(0, 0, 0), bevel=0.0, g=None):
        bm = bmesh.new()
        sx, sy, sz = size
        scale = Matrix.Diagonal((sx, sz, sy, 1.0))  # tamaño en ejes de Blender
        bmesh.ops.create_cube(bm, size=1.0, matrix=scale)
        self._bevel(bm, bevel)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(P(*pos)) @ _rot(rot).to_4x4(), verts=bm.verts)
        self._add(bm, color, g, finish)

    def cyl(self, r1, r2, h, pos, color, finish="mate", verts=8, axis="y", rot=(0, 0, 0),
            bevel=0.0, g=None, caps=True):
        """Cilindro o cono. r1 en el extremo negativo del eje y r2 en el positivo."""
        bm = bmesh.new()
        # create_cone: radius1 abajo (-Z de Blender), radius2 arriba. El eje Y de Godot es Z de Blender.
        bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=verts,
                              radius1=max(r1, 1e-5), radius2=max(r2, 1e-5), depth=h)
        if bevel > 0:
            self._bevel(bm, bevel, math.radians(50))
        base = {"y": (0, 0, 0), "x": (0, 0, -90), "z": (90, 0, 0)}[axis]
        # Del eje Y de Godot al pedido; el extremo r2 queda en +eje.
        pre = _rot(base)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(P(*pos)) @ _rot(rot).to_4x4() @ pre.to_4x4(), verts=bm.verts)
        self._add(bm, color, g, finish)

    def beam(self, a, b, t, color, finish="mate", g=None, t2=None):
        """Viga de sección cuadrada entre dos puntos."""
        a, b = P(*a), P(*b)
        d = b - a
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((t, t2 or t, d.length, 1.0)))
        q = d.to_track_quat("Z", "Y")
        bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4(), verts=bm.verts)
        self._add(bm, color, g, finish)

    def sphere(self, r, pos, color, finish="mate", segs=8, rings=5, scale=(1, 1, 1), g=None):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=r,
                                  matrix=Matrix.Diagonal((scale[0], scale[2], scale[1], 1.0)))
        bmesh.ops.transform(bm, matrix=Matrix.Translation(P(*pos)), verts=bm.verts)
        self._add(bm, color, g, finish)

    def torus(self, r_major, r_minor, pos, color, finish="mate", rot=(0, 0, 0), major=12, minor=4, g=None):
        """Anillo; por defecto tumbado (eje vertical)."""
        bm = bmesh.new()
        n = major * minor
        ring = [Vector((r_major + r_minor * math.cos(2 * math.pi * j / minor), 0,
                        r_minor * math.sin(2 * math.pi * j / minor))) for j in range(minor)]
        verts = []
        for i in range(major):
            rz = Matrix.Rotation(2 * math.pi * i / major, 3, "Z")
            verts.append([bm.verts.new(rz @ p) for p in ring])
        for i in range(major):
            for j in range(minor):
                a, b = verts[i][j], verts[i][(j + 1) % minor]
                c, d = verts[(i + 1) % major][(j + 1) % minor], verts[(i + 1) % major][j]
                bm.faces.new((a, d, c, b))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(P(*pos)) @ _rot(rot).to_4x4(), verts=bm.verts)
        self._add(bm, color, g, finish)

    def prism(self, points, depth, pos, color, finish="mate", rot=(0, 0, 0), g=None):
        """Prisma: polígono en el plano XY de Godot (puntos (x, y)) extruido en Z, centrado."""
        bm = bmesh.new()
        front = [bm.verts.new(P(x, y, -depth / 2)) for x, y in points]
        back = [bm.verts.new(P(x, y, depth / 2)) for x, y in points]
        bm.faces.new(front)
        bm.faces.new(list(reversed(back)))
        n = len(points)
        for i in range(n):
            bm.faces.new((front[i], front[(i + 1) % n], back[(i + 1) % n], back[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(P(*pos)) @ _rot(rot).to_4x4(), verts=bm.verts)
        self._add(bm, color, g, finish)

    # --- Exportar ---------------------------------------------------------
    def stats(self):
        tris, calls = 0, 0
        groups = {}
        for (g, f), bm in self._geo.items():
            tris += sum(len(face.verts) - 2 for face in bm.faces)
            groups.setdefault(g, set()).add(f)
        for g, fs in groups.items():
            calls += len(fs)
        return tris, calls, groups

    def export(self, path):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mats = {}
        for f in FINISHES:
            m = bpy.data.materials.new(f)
            m.use_nodes = True
            mats[f] = m
        objects = {}
        for (g, f), bm in self._geo.items():
            name = g or "Cuerpo"
            if name not in objects:
                mesh = bpy.data.meshes.new(name)
                obj = bpy.data.objects.new(name, mesh)
                bpy.context.scene.collection.objects.link(obj)
                objects[name] = (obj, [], g)
            objects[name][1].append((f, bm))
        for name, (obj, parts, g) in objects.items():
            total = bmesh.new()
            total.loops.layers.uv.verify()
            for slot, finish in enumerate(sorted({f for f, _ in parts}, key=FINISHES.index)):
                obj.data.materials.append(mats[finish])
                for f, bm in parts:
                    if f != finish:
                        continue
                    tmp = bpy.data.meshes.new("t")
                    bm.to_mesh(tmp)
                    first = len(total.faces)
                    total.from_mesh(tmp)
                    bpy.data.meshes.remove(tmp)
                    total.faces.ensure_lookup_table()
                    for face in total.faces[first:]:
                        face.material_index = slot
            if g in self.pivots:
                p = P(*self.pivots[g])
                bmesh.ops.translate(total, vec=-p, verts=total.verts)
                obj.location = p
            total.to_mesh(obj.data)
            total.free()
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=False,
                                  export_yup=True, export_texcoords=True, export_normals=True)
        return self.stats()
