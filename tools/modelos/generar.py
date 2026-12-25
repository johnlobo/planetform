# Rehace los .glb de models/ y la paleta con Blender (bpy). Uso, desde la raíz del repo:
#   pip install bpy        (Blender 5.3 sin interfaz, Python 3.13)
#   python3 tools/modelos/generar.py                  # todos
#   python3 tools/modelos/generar.py perforadora,panel  # solo esos
# Los modelos de models/a_mano.txt (uno por línea) se retocaron a mano en
# Blender y no se pisan.
import importlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import kit  # noqa: E402

MODELOS = [
    "perforadora", "panel", "generador", "geotermico", "liberador", "torre", "antena",
    "telepuerto", "terminal", "fabricador", "almacen", "taquilla", "cama", "farola", "pantalla",
    "bateria", "calentador", "calentador_avanzado", "turbina", "generador_avanzado", "compresor", "cargador",
    "bomba", "extractor", "colector", "cultivo", "drones", "insectos",
    "rover", "rover_rueda", "dron", "dron_helice",
    "arbol", "musgo", "mano", "mano_taladro", "mano_broca", "mano_pinzas",
]
# Modelos que comparten script: nombre del .glb -> (módulo, argumento)
EXTRA = {"monitor": ("pantalla", "monitor"), "extractor_titanio": ("extractor", "extractor_titanio"),
         "arbol_modificado": ("arbol", "arbol_modificado")}


def main():
    wanted = [a for a in sys.argv[1:] if not a.startswith("-")]
    names = wanted[0].split(",") if wanted else MODELOS + list(EXTRA)
    a_mano = set()
    path = os.path.join(ROOT, "models", "a_mano.txt")
    if os.path.exists(path):
        a_mano = {line.strip() for line in open(path) if line.strip()}
    kit.write_palette(os.path.join(ROOT, "models", "paleta.png"))
    for name in names:
        if name in a_mano:
            print(f"{name}: a mano, se salta")
            continue
        module, arg = EXTRA.get(name, (name, None))
        mod = importlib.import_module(module)
        m = mod.build(arg) if arg else mod.build()
        tris, calls, groups = m.export(os.path.join(ROOT, "models", f"{name}.glb"))
        print(f"{name}: {tris} triángulos, {calls} llamadas {({k or 'Cuerpo': sorted(v) for k, v in groups.items()})}")


if __name__ == "__main__":
    main()
