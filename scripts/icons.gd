extends Node
## Iconos del menú de fabricar y construir. Cada pieza se dibuja una vez en un
## SubViewport con su propio mundo, luz y cámara, y la imagen se guarda como
## textura. Así no hacen falta archivos de imagen.

signal finished

const Machine := preload("res://scripts/machine.gd")
const Module := preload("res://scripts/module.gd")
const Rover := preload("res://scripts/rover.gd")
const SIZE := 128
## Objetos del inventario que no son recetas y también necesitan icono.
const EXTRA := ["bolsa", "hierro", "silicio", "hielo", "cobre", "agua", "racion", "verdura",
		"titanio", "cuarzo", "iridio", "chip", "sal"]
## Color de los trozos de roca y los cristales.
const ROCKS := {"hierro": Color(0.55, 0.35, 0.25), "cobre": Color(0.3, 0.65, 0.5),
		"titanio": Color(0.78, 0.8, 0.86), "iridio": Color(0.22, 0.18, 0.3)}
const CRYSTALS := {"silicio": Color(0.55, 0.85, 0.95), "cuarzo": Color(0.95, 0.6, 0.9), "sal": Color(0.95, 0.95, 0.9)}
const PACK_COLORS := {"bolsa": Color(0.45, 0.47, 0.5), "mochila": Color(0.8, 0.5, 0.2),
		"mochila_reforzada": Color(0.3, 0.55, 0.75), "mochila_aleacion": Color(0.75, 0.78, 0.86)}

## {pieza: ImageTexture}; vacío hasta que se emite finished.
var textures := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Dibuja todas las piezas a la vez y espera a que la tarjeta gráfica las pinte.
func render(kinds: Array) -> void:
	var viewports := {}
	for kind in kinds:
		viewports[kind] = _scene(kind)
	# Un fotograma para preparar la escena y otro para tenerla ya dibujada.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for kind in viewports:
		var viewport: SubViewport = viewports[kind]
		textures[kind] = ImageTexture.create_from_image(viewport.get_texture().get_image())
		viewport.queue_free()
	finished.emit()


func _scene(kind: String) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	environment.ambient_light_energy = 0.7
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	viewport.add_child(world_env)
	var light := DirectionalLight3D.new()
	# Luz desde el lado de la cámara, que mira desde delante a la derecha.
	light.rotation_degrees = Vector3(-45.0, 150.0, 0.0)
	light.light_energy = 1.1
	viewport.add_child(light)

	var model := _model(kind)
	viewport.add_child(model)
	var box := _bounds(model, Transform3D.IDENTITY)
	var center := box.get_center()
	var radius := box.size.length() / 2.0

	var camera := Camera3D.new()
	camera.fov = 30.0
	viewport.add_child(camera)
	# Vista de tres cuartos desde delante (-Z) y algo de arriba; las puertas y
	# ventanas se miran más de frente para que se vea el hueco.
	var direction := Vector3(0.55, 0.45, -1.0) if Game.RECIPES.get(kind, {}).get("kind", "") == "fitting" else Vector3(0.8, 0.7, -1.0)
	# Los pasillos, más desde arriba para que se vea su forma.
	if kind.begins_with("pasillo"):
		direction = Vector3(0.45, 1.6, -0.8)
	var distance := radius / sin(deg_to_rad(camera.fov / 2.0)) * 1.05
	camera.look_at_from_position(center + direction.normalized() * distance, center)
	return viewport


func _model(kind: String) -> Node3D:
	match String(Game.RECIPES.get(kind, {}).get("kind", "tool")):
		"tool", "consumable":
			return _item(kind)
		"module":
			var module := Module.new()
			module.setup({"kind": kind}, true)
			return module
		"fitting":
			var module := Module.new()
			if kind == "escalera":
				# Solo la escalera.
				module.setup({"ladder": true}, true)
				for child in module.get_children():
					if not child.has_meta("ladder"):
						child.visible = false
				return module
			# Solo la pared delantera de un módulo con la pieza puesta.
			module.setup({"sides": [kind, "pared", "pared", "pared"]}, true)
			for child in module.get_children():
				if not (child.has_meta("side") and int(child.get_meta("side")) == 0):
					child.visible = false
			return module
		"vehicle":
			var rover := Rover.new()
			rover.setup(kind)
			rover.set_physics_process(false)
			rover.collision_layer = 0
			return rover
	var machine := Machine.new()
	machine.setup(kind)
	machine.set_process(false)
	if Game.MACHINES[kind].has("display"):
		# Barras a medias para que se vea que es una pantalla.
		machine.update_screen(0.6)
	# Sin colisión: en este mundo aparte no tiene nada con lo que chocar.
	machine.collision_layer = 0
	return machine


## Herramientas y consumibles: no existen en el mundo, así que su modelo
## solo se usa aquí, hecho con unas pocas piezas de pocos lados.
func _item(kind: String) -> Node3D:
	var root := Node3D.new()
	var metal := _material(Color(0.62, 0.65, 0.7), 0.6)
	var dark := _material(Color(0.22, 0.24, 0.27), 0.3)
	match kind:
		"taladro", "taladro_termico", "taladro_plasma":
			var body := _part(root, _cylinder(0.22, 0.22, 0.9, 6), _material(Color(0.95, 0.55, 0.15), 0.1), Vector3(0, 0.3, 0))
			body.rotation_degrees.z = 90.0
			# La broca lleva el color de su nivel, el mismo que en la mano.
			var bit_color: Color = Game.DRILLS[Game.drill_index(kind)]["color"]
			var bit := _part(root, _cylinder(0.12, 0.0, 0.7, 5), _material(bit_color, 0.6), Vector3(-0.8, 0.3, 0))
			bit.rotation_degrees.z = 90.0
			var grip := _part(root, _box(Vector3(0.22, 0.6, 0.24)), dark, Vector3(0.25, -0.1, 0))
			grip.rotation_degrees.z = -12.0
		"herramienta_construccion", "herramienta_desmontaje":
			# El mismo cuerpo que la herramienta de mano, con el cabezal del modo.
			var casing := _material(Color(0.36, 0.39, 0.44), 0.2)
			_part(root, _box(Vector3(0.8, 0.45, 0.4)), casing, Vector3(0.1, 0.0, 0))
			_part(root, _box(Vector3(0.6, 0.12, 0.42)), _material(Color(0.95, 0.55, 0.15), 0.1), Vector3(0.1, 0.27, 0))
			var grip_part := _part(root, _box(Vector3(0.24, 0.6, 0.3)), casing, Vector3(0.3, -0.45, 0))
			grip_part.rotation_degrees.z = 18.0
			if kind == "herramienta_construccion":
				var glow := _material(Color(0.3, 0.8, 1.0), 0.0)
				glow.emission_enabled = true
				glow.emission = Color(0.2, 0.7, 1.0)
				var ring := TorusMesh.new()
				ring.inner_radius = 0.16
				ring.outer_radius = 0.26
				ring.rings = 8
				ring.ring_segments = 6
				var ring_part := _part(root, ring, glow, Vector3(-0.5, 0, 0))
				ring_part.rotation_degrees.z = 90.0
				var cube := _part(root, _box(Vector3(0.2, 0.2, 0.2)), glow, Vector3(-0.8, 0.05, 0))
				cube.rotation_degrees = Vector3(35.0, 45.0, 0.0)
			else:
				var red := _material(Color(1.0, 0.25, 0.2), 0.0)
				red.emission_enabled = true
				red.emission = Color(0.9, 0.15, 0.1)
				for sz in [-1.0, 1.0]:
					var prong := _part(root, _box(Vector3(0.6, 0.1, 0.1)), metal, Vector3(-0.65, 0.0, sz * 0.16))
					prong.rotation_degrees.y = -sz * 12.0
				_part(root, _box(Vector3(0.14, 0.12, 0.14)), red, Vector3(-0.55, 0.0, 0))
		"jetpack":
			_part(root, _box(Vector3(0.9, 1.0, 0.18)), dark, Vector3(0, 0.1, 0.2))
			var tank := _material(Color(0.85, 0.85, 0.88), 0.4)
			var flame := _material(Color(1.0, 0.6, 0.2), 0.0)
			flame.emission_enabled = true
			flame.emission = Color(1.0, 0.45, 0.1)
			for x in [-0.24, 0.24]:
				_part(root, _cylinder(0.2, 0.2, 1.0, 7), tank, Vector3(x, 0.15, 0))
				_part(root, _cylinder(0.0, 0.2, 0.18, 7), tank, Vector3(x, 0.74, 0))
				_part(root, _cylinder(0.1, 0.16, 0.2, 7), dark, Vector3(x, -0.45, 0))
				_part(root, _cylinder(0.1, 0.0, 0.3, 6), flame, Vector3(x, -0.7, 0))
		"botella":
			var glass := _material(Color(0.45, 0.75, 1.0), 0.2)
			_part(root, _cylinder(0.25, 0.25, 0.8, 7), glass, Vector3.ZERO)
			_part(root, _cylinder(0.12, 0.25, 0.2, 7), glass, Vector3(0, 0.5, 0))
			_part(root, _cylinder(0.13, 0.13, 0.14, 7), dark, Vector3(0, 0.67, 0))
			_part(root, _cylinder(0.26, 0.26, 0.16, 7), _material(Color(1, 1, 1), 0.0), Vector3(0, 0.05, 0))
		"tanque":
			var green := _material(Color(0.35, 0.7, 0.45), 0.4)
			var body := _part(root, _cylinder(0.35, 0.35, 1.1, 8), green, Vector3.ZERO)
			body.rotation_degrees.z = 90.0
			for x in [-0.55, 0.55]:
				var cap := _part(root, _sphere(0.35, 8), green, Vector3(x, 0, 0))
				cap.scale = Vector3(0.45, 1, 1)
			_part(root, _cylinder(0.07, 0.07, 0.3, 6), metal, Vector3(0, 0.45, 0))
			_part(root, _box(Vector3(0.3, 0.06, 0.06)), dark, Vector3(0, 0.6, 0))
		"semillas":
			var sack := _part(root, _sphere(0.5, 7), _material(Color(0.7, 0.55, 0.35), 0.0), Vector3.ZERO)
			sack.scale = Vector3(1, 0.9, 1)
			_part(root, _cylinder(0.14, 0.22, 0.3, 6), _material(Color(0.6, 0.45, 0.28), 0.0), Vector3(0, 0.55, 0))
			var sprout := _material(Color(0.35, 0.8, 0.3), 0.0)
			for i in 3:
				var leaf := _part(root, _sphere(0.1, 5), sprout, Vector3(-0.1 + 0.1 * i, 0.75 + 0.04 * (i % 2), 0))
				leaf.scale = Vector3(0.6, 1.3, 0.6)
		"guiso":
			_part(root, _cylinder(0.6, 0.35, 0.4, 9), _material(Color(0.85, 0.4, 0.25), 0.1), Vector3.ZERO)
			_part(root, _cylinder(0.55, 0.55, 0.06, 9), _material(Color(0.6, 0.38, 0.18), 0.0), Vector3(0, 0.17, 0))
			var veg := _material(Color(0.4, 0.75, 0.3), 0.0)
			var carrot := _material(Color(1.0, 0.6, 0.15), 0.0)
			for i in 4:
				var angle := i * TAU / 4.0 + 0.4
				_part(root, _sphere(0.1, 5), veg if i % 2 == 0 else carrot, Vector3(cos(angle) * 0.28, 0.22, sin(angle) * 0.28))
		"linterna":
			var body := _part(root, _cylinder(0.16, 0.16, 0.8, 8), dark, Vector3.ZERO)
			body.rotation_degrees.z = 90.0
			var head := _part(root, _cylinder(0.32, 0.18, 0.3, 8), metal, Vector3(-0.5, 0, 0))
			head.rotation_degrees.z = 90.0
			var lens := _material(Color(1.0, 0.95, 0.7), 0.0)
			lens.emission_enabled = true
			lens.emission = Color(1.0, 0.9, 0.5)
			var glass := _part(root, _cylinder(0.3, 0.3, 0.04, 8), lens, Vector3(-0.66, 0, 0))
			glass.rotation_degrees.z = 90.0
			_part(root, _box(Vector3(0.18, 0.08, 0.12)), _material(Color(0.95, 0.55, 0.15), 0.1), Vector3(0.1, 0.17, 0))
		"placa":
			var alloy := _material(Color(0.8, 0.82, 0.88), 0.8)
			for i in 3:
				var plate := _part(root, _box(Vector3(1.0, 0.1, 0.7)), alloy, Vector3(0.05 * i, 0.12 * i, -0.04 * i))
				plate.rotation_degrees.y = 8.0 * i
			_part(root, _box(Vector3(0.6, 0.02, 0.1)), _material(Color(0.3, 0.55, 0.95), 0.2), Vector3(0.1, 0.31, -0.08))
		"circuito":
			_part(root, _box(Vector3(1.0, 0.08, 0.8)), _material(Color(0.15, 0.5, 0.3), 0.1), Vector3.ZERO)
			_part(root, _box(Vector3(0.35, 0.1, 0.35)), dark, Vector3(0, 0.08, 0))
			var gold := _material(Color(0.95, 0.75, 0.3), 0.8)
			for i in 4:
				_part(root, _box(Vector3(0.04, 0.02, 0.6)), gold, Vector3(-0.38 + i * 0.25, 0.05, 0))
			var quartz := _material(Color(0.95, 0.6, 0.9), 0.0)
			quartz.emission_enabled = true
			quartz.emission = Color(0.6, 0.2, 0.55)
			_part(root, _box(Vector3(0.12, 0.12, 0.12)), quartz, Vector3(0.3, 0.1, 0.25))
		"bolsa", "mochila", "mochila_reforzada", "mochila_aleacion":
			var cloth := _material(PACK_COLORS[kind], 0.2 if kind == "mochila_aleacion" else 0.0)
			_part(root, _box(Vector3(0.8, 1.0, 0.45)), cloth, Vector3.ZERO)
			var flap := _part(root, _box(Vector3(0.84, 0.34, 0.5)), cloth.duplicate(), Vector3(0, 0.38, 0))
			(flap.material_override as StandardMaterial3D).albedo_color = PACK_COLORS[kind].darkened(0.2)
			_part(root, _box(Vector3(0.5, 0.3, 0.12)), _material(PACK_COLORS[kind].lightened(0.15), 0.0), Vector3(0, -0.25, 0.28))
			_part(root, _box(Vector3(0.12, 0.2, 0.06)), metal, Vector3(0, 0.2, 0.28))
			for x in [-0.25, 0.25]:
				_part(root, _box(Vector3(0.1, 0.9, 0.06)), dark, Vector3(x, 0, -0.25))
			if kind != "bolsa":
				# Una tira de refuerzo por nivel.
				for i in Game.backpack_index(kind):
					_part(root, _box(Vector3(0.86, 0.05, 0.47)), metal, Vector3(0, -0.4 + 0.18 * i, 0))
		"hierro", "cobre", "titanio", "iridio":
			var rock := _material(ROCKS[kind], 0.3)
			if kind == "iridio":
				rock.emission_enabled = true
				rock.emission = Color(0.35, 0.15, 0.6)
			for offset in [Vector3(-0.3, -0.15, 0.1), Vector3(0.3, -0.2, -0.05), Vector3(0.0, 0.15, 0.0)]:
				_part(root, _sphere(0.36 if offset.y > 0.0 else 0.42, 5), rock, offset)
		"silicio", "cuarzo", "sal":
			var crystal := _material(CRYSTALS[kind], 0.1)
			if kind == "cuarzo":
				crystal.emission_enabled = true
				crystal.emission = Color(0.6, 0.2, 0.55)
			for offset in [Vector3(0, 0, 0), Vector3(-0.32, -0.2, 0.1), Vector3(0.3, -0.25, 0.0)]:
				var height := 1.0 if offset.x == 0.0 else 0.6
				_part(root, _cylinder(0.0, 0.2, height, 5), crystal, offset + Vector3(0, height / 2.0 - 0.3, 0))
		"hielo":
			var ice := _material(Color(0.85, 0.95, 1.0), 0.1)
			_part(root, _box(Vector3(1.0, 0.3, 0.8)), ice, Vector3(0, -0.15, 0))
			var top := _part(root, _box(Vector3(0.6, 0.3, 0.5)), ice, Vector3(0.1, 0.12, 0.05))
			top.rotation_degrees.y = 20.0
		"agua":
			var water := _material(Color(0.3, 0.6, 1.0), 0.0)
			_part(root, _sphere(0.4, 8), water, Vector3(0, -0.15, 0))
			_part(root, _cylinder(0.0, 0.3, 0.55, 8), water, Vector3(0, 0.3, 0))
		"racion":
			_part(root, _box(Vector3(0.9, 0.35, 0.6)), _material(Color(0.45, 0.5, 0.3), 0.0), Vector3.ZERO)
			_part(root, _box(Vector3(0.92, 0.37, 0.18)), _material(Color(0.95, 0.6, 0.15), 0.0), Vector3.ZERO)
		"verdura":
			var carrot := _part(root, _cylinder(0.22, 0.0, 0.9, 6), _material(Color(1.0, 0.6, 0.15), 0.0), Vector3(0, -0.1, 0))
			carrot.rotation_degrees.z = 25.0
			var leaf := _material(Color(0.35, 0.8, 0.3), 0.0)
			for angle in [-15.0, 10.0, 35.0]:
				var blade := _part(root, _cylinder(0.0, 0.07, 0.4, 4), leaf, Vector3(0.2 + angle / 150.0, 0.45, 0))
				blade.rotation_degrees.z = angle - 25.0
		"chip":
			_part(root, _box(Vector3(0.8, 0.1, 0.8)), _material(Color(0.12, 0.14, 0.2), 0.3), Vector3.ZERO)
			_part(root, _box(Vector3(0.4, 0.12, 0.4)), dark, Vector3(0, 0.08, 0))
			var pin := _material(Color(0.95, 0.75, 0.3), 0.8)
			for i in 5:
				for x in [-0.45, 0.45]:
					_part(root, _box(Vector3(0.1, 0.06, 0.06)), pin, Vector3(x, 0, -0.32 + 0.16 * i))
		_:
			_part(root, _box(Vector3.ONE * 0.6), metal, Vector3.ZERO)
	return root


func _part(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	parent.add_child(part)
	return part


func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.6
	return material


func _cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _sphere(radius: float, sides: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = maxi(sides / 2, 3)
	return mesh


## Caja que envuelve las mallas visibles, en coordenadas del modelo.
func _bounds(node: Node, xform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	for child in node.get_children():
		if child is Node3D and not child.visible:
			continue
		var child_xform: Transform3D = xform * child.transform if child is Node3D else xform
		var box := AABB()
		var has_box := false
		if child is MeshInstance3D and child.mesh:
			box = child_xform * child.mesh.get_aabb()
			has_box = true
		var inner := _bounds(child, child_xform)
		if inner.size != Vector3.ZERO:
			box = box.merge(inner) if has_box else inner
			has_box = true
		if has_box:
			result = box if first else result.merge(box)
			first = false
	return result
