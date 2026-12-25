extends Node
## Escena de revisión (scenes/revision.tscn): arranca el juego de verdad, sin
## tocar la partida guardada, con las construcciones y el róver ya colocados en
## dos círculos alrededor de la cápsula (también musgo y árboles), cada uno con
## su nombre encima. La herramienta cambia con 1, 2 y 3.
##
##   godot --path . res://scenes/revision.tscn

## Nombres de lo que se coloca, por anillo (de dentro afuera).
const RINGS := [
	["panel", "generador", "geotermico", "liberador", "torre", "antena", "telepuerto", "terminal",
			"taquilla", "cama", "farola", "pantalla", "monitor_oxigeno", "monitor_calor"],
	["bateria", "calentador", "calentador_avanzado", "turbina", "generador_avanzado", "compresor",
			"cargador", "bomba", "extractor", "extractor_titanio", "colector", "cultivo", "drones",
			"insectos", "perforadora", "rover", "musgo", "arbol", "arbol_modificado"],
]
const RADII: Array[float] = [16.0, 26.0]

var _main: Node3D


func _ready() -> void:
	Game.no_save = true
	Game.skip_title = true
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	# main.gd baja skip_title cuando termina la carga y la precarga de shaders.
	while Game.skip_title:
		await get_tree().process_frame
	_place_all()
	Game.message.emit("Revisión: sal de la cápsula y verás las máquinas en dos círculos; el róver está en el de fuera. No se guarda nada.")


func _place_all() -> void:
	var center: Vector3 = _main.capsule.global_position
	for ring in RINGS.size():
		var kinds: Array = RINGS[ring]
		for i in kinds.size():
			var angle := TAU * (float(i) + 0.5 * ring) / kinds.size()
			var radius: float = RADII[ring]
			var x: float = center.x + sin(angle) * radius
			var z: float = center.z - cos(angle) * radius
			var pos := Vector3(x, _main.surface_height(x, z), z)
			# El frente de cada pieza (-Z) mira al centro.
			var rot := atan2(sin(angle), -cos(angle)) + PI
			var kind: String = kinds[i]
			var node: Node3D
			if kind == "rover":
				var data := {"kind": kind, "x": pos.x, "y": pos.y + 0.3, "z": pos.z, "rot": rot, "battery": 100.0}
				Game.vehicles.append(data)
				node = _main.spawn_vehicle(data)
				node.drop()
			else:
				node = _main.spawn_machine(Game.register_machine(kind, pos, rot))
			var label := Label3D.new()
			label.text = kind
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.font_size = 48
			label.pixel_size = 0.01
			label.position = Vector3(0, 4.5, 0)
			node.add_child(label)
