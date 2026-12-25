extends Node
## Escena de revisión (scenes/revision.tscn): arranca el juego de verdad, sin
## tocar la partida guardada, con las construcciones y el róver ya colocados en
## dos círculos alrededor de la cápsula (también musgo y árboles), cada uno con
## su nombre encima. La herramienta cambia con 1, 2 y 3. También coloca los seis
## restos de nave (dos filas, variantes "a" y "b") al norte de la cápsula; con N
## vas a la nave principal (a la rampa de popa) y con B vuelves a la cápsula.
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
const WreckKit := preload("res://scripts/wreck_kit.gd")
const WRECK_NAMES := ["chatarra", "deposito", "contenedores", "ala", "cabina", "motor y casco"]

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
	_place_wrecks()
	Game.message.emit("Revisión: sal de la cápsula: máquinas en dos círculos, restos de nave al norte (dos filas, variantes a y b). N te lleva a la nave principal y B te devuelve aquí. No se guarda nada.")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if event.keycode == KEY_N:
		for site: Dictionary in _main.land.sites():
			if site["type"] == "nave" and site["kind"] == "principal":
				# Detrás de la rampa de popa (sistema del sitio: la popa va por +X).
				var at: Vector3 = site["pos"] + Basis(Vector3.UP, float(site["rot"])) * Vector3(28.0, 0.0, 0.0)
				player.teleport_to(Vector3(at.x, _main.surface_height(at.x, at.z) + 1.0, at.z))
				return
	elif event.keycode == KEY_B:
		var home: Vector3 = _main.capsule.global_position
		player.teleport_to(Vector3(home.x, _main.surface_height(home.x, home.z) + 2.0, home.z + 6.0))


## Los seis restos de nave, a 45 m (variante a) y 70 m (variante b) al norte de
## la cápsula. La variante sale del id, así que se busca un id de cada paridad.
func _place_wrecks() -> void:
	var center: Vector3 = _main.capsule.global_position
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for row in 2:
		for rank in 6:
			var id := ""
			var n := 0
			while id == "" or id.hash() % 2 != row:
				id = "nave_revision_%d_%d" % [rank, n]
				n += 1
			var x: float = center.x + (rank - 2.5) * 18.0
			var z: float = center.z - 45.0 - row * 28.0
			var pos := Vector3(x, _main.surface_height(x, z), z)
			var node := WreckKit.build(_main, rank, pos, 0.0, Vector3.ZERO, id, rng)
			_main.add_child(node)
			var label := Label3D.new()
			label.text = "%s (%s)" % [WRECK_NAMES[rank], "b" if row == 1 else "a"]
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.font_size = 48
			label.pixel_size = 0.01
			label.position = Vector3(0, 6.0, 0)
			node.add_child(label)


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
