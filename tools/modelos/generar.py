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
    # Naves: restos (variante _b con otros colores y detalles) y piezas de la nave principal.
    "resto_contenedor_roto", "nave_reactor", "nave_tuberias", "nave_deposito", "nave_caja_control",
    "nave_vitrina", "nave_panel_mandos", "nave_asiento", "nave_consola_pared", "nave_bitacora",
    "nave_estanteria", "nave_chatarra_consola", "nave_chatarra_placa",
    "nave_motor", "nave_antena_techo", "nave_tren_pata", "nave_tren_pie",
]
# Modelos que comparten script: nombre del .glb -> (módulo, argumento)
EXTRA = {"monitor": ("pantalla", "monitor"), "extractor_titanio": ("extractor", "extractor_titanio"),
         "arbol_modificado": ("arbol", "arbol_modificado"),
         "resto_contenedor_oxido": ("resto_contenedor", "oxido"), "resto_contenedor_azul": ("resto_contenedor", "azul")}
EXTRA["nave_ala_a"] = ("nave_ala", "a")
EXTRA["nave_ala_b"] = ("nave_ala", "b")
EXTRA["nave_mesa_a"] = ("nave_mesa", "a")
EXTRA["nave_mesa_b"] = ("nave_mesa", "b")
for _clase in ("lava", "hielo", "falda"):
    for _tipo in ("formacion", "cristal", "roca"):
        for _v in ("a", "b"):
            EXTRA["cueva_%s_%s_%s" % (_clase, _tipo, _v)] = ("cueva", "%s_%s_%s" % (_clase, _tipo, _v))
for _resto in ("chatarra", "deposito", "ala", "cabina", "motor", "casco"):
    EXTRA["resto_" + _resto] = ("resto_" + _resto, "a")
    EXTRA["resto_%s_b" % _resto] = ("resto_" + _resto, "b")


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
