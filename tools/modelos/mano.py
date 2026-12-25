# Herramienta en primera persona: cuerpo, empuñadura, guante y antebrazo del traje (apunta a -Z).
# Los cabezales, la pantalla y los brillos van aparte (mano_taladro, mano_broca, mano_pinzas) o por código.
import math
import kit
from mathutils import Matrix, Vector


def build():
    m = kit.Model("mano")
    box, cyl = m.box, m.cyl
    box((0.06, 0.07, 0.22), (0, 0, 0), "carbon", bevel=0.006)
    box((0.066, 0.02, 0.15), (0, 0.04, 0.02), "naranja", bevel=0.004)
    box((0.07, 0.05, 0.02), (0, 0, -0.1), "acero", "metal", bevel=0.004)
    for k in range(3):
        box((0.062, 0.006, 0.02), (0, 0.0 + 0.0, 0.04 + k * 0.035), "negro")
    box((0.042, 0.12, 0.05), (0, -0.085, 0.065), "carbon", rot=(18, 0, 0), bevel=0.005)
    # Guante: puño, pulgar y dedos.
    box((0.075, 0.075, 0.07), (0.005, -0.09, 0.07), "negro", bevel=0.008)
    box((0.02, 0.025, 0.06), (-0.034, -0.055, 0.04), "negro", bevel=0.005)
    box((0.08, 0.04, 0.03), (0.005, -0.075, 0.025), "negro", bevel=0.006)
    for k in range(3):
        box((0.002, 0.03, 0.004), (-0.025 + k * 0.025, -0.075, 0.008), "carbon")
    # Antebrazo: se gira -60° en X y 20° en Z alrededor del puño, como en el código.
    base = Vector((0.02, -0.14, 0.11))
    rx, rz = math.radians(-60), math.radians(20)
    rot = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(rx, 3, "X")  # YXZ de Godot con y = 0

    def at(local):
        v = rot @ Vector(local)
        return (base.x + v.x, base.y + v.y, base.z + v.z)

    # En Godot la cilindrada es "top, bottom": radio de arriba 0,045 y de abajo 0,05.
    cyl(0.05, 0.045, 0.04, at((0, 0, 0)), "naranja", verts=8, rot=(-60, 0, 20))
    cyl(0.065, 0.05, 0.35, at((0, -0.19, 0)), "blanco", verts=8, rot=(-60, 0, 20))
    cyl(0.067, 0.067, 0.03, at((0, -0.12, 0)), "gris", verts=8, rot=(-60, 0, 20))
    return m
