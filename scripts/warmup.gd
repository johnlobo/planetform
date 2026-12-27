extends Node
## Precalentado: dibuja una vez, detrás de una pantalla de carga, cada tipo de
## construcción, módulo y luz. Así los shaders se compilan ahora y no con un
## tirón la primera vez que el jugador los ve (en el navegador son segundos).

const CaveKit := preload("res://scripts/cave_kit.gd")
const Machine := preload("res://scripts/machine.gd")
const Module := preload("res://scripts/module.gd")
const Sites := preload("res://scripts/sites.gd")
const WreckKit := preload("res://scripts/wreck_kit.gd")
const ShipKit := preload("res://scripts/ship_kit.gd")

const FRAMES := 3
const COLUMNS := 8
const SPACING := 3.0
const DISTANCE := 16.0
const ROW_GAP := 5.0


## Prepara todo, espera unos fotogramas y lo borra. "world" es el Main.
static func run(world: Node3D) -> void:
	var player = world.player
	if player == null or player.camera == null:
		return
	var tree := world.get_tree()
	var cover := CanvasLayer.new()
	cover.layer = 20
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.02, 0.05)
	cover.add_child(shade)
	var label := Label.new()
	label.text = "Preparando el planeta…"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	cover.add_child(label)
	world.add_child(cover)
	await tree.process_frame

	var holder := Node3D.new()
	world.add_child(holder)
	var items: Array[Node3D] = []
	for kind in Game.MACHINES:
		var machine := Machine.new()
		machine.setup(String(kind))
		items.append(machine)
	for kind in ["modulo", "pasillo", "pasillo_l", "pasillo_t"]:
		var module := Module.new()
		module.setup({"kind": kind, "sides": ["puerta", "ventana", "pared", "puerta"], "ladder": kind == "modulo"})
		items.append(module)
	var camera: Camera3D = player.camera
	var origin := camera.global_transform
	for n in items.size():
		var item := items[n]
		holder.add_child(item)
		var local := Vector3((n % COLUMNS - (COLUMNS - 1) / 2.0) * SPACING, -2.0, -DISTANCE - (n / COLUMNS) * ROW_GAP)
		item.global_position = origin * local
		item.set_process(false)
	# Una cueva de cada clase, los restos de nave y un cráter, hechos con los
	# mismos generadores del juego: sus materiales (roca a dos caras, grietas
	# que brillan, cristales, luz de cueva) son lo que más tarda en compilarse.
	await _add_sites(world, holder, origin)
	# El material del suelo (con sus siete texturas): un trozo pequeño delante de la
	# cámara, para que su shader se compile aquí aunque el terreno aún no se vea.
	var quad := PlaneMesh.new()
	quad.size = Vector2(4.0, 4.0)
	var patch := MeshInstance3D.new()
	patch.mesh = quad
	patch.material_override = world.land.material
	holder.add_child(patch)
	patch.global_position = origin * Vector3(0, -1.0, -DISTANCE)
	# Las luces: una de punto, como las de techo y farolas, y la linterna.
	var omni := OmniLight3D.new()
	omni.omni_range = 40.0
	omni.light_energy = 0.1
	holder.add_child(omni)
	omni.global_position = origin * Vector3(0, 2.0, -DISTANCE)
	var spot := SpotLight3D.new()
	spot.light_energy = 0.1
	spot.spot_range = 40.0
	holder.add_child(spot)
	spot.global_position = origin * Vector3(0, 2.0, -DISTANCE)
	# Lo que está oculto hasta cierta etapa: nubes, agua, lluvia, estrellas.
	var hidden: Array[Node3D] = []
	for node in [world.clouds, world.water, world.rain_drops, world.stars]:
		if node != null and not node.visible:
			node.visible = true
			hidden.append(node)
	var flashlight: Node3D = player.get("_flashlight")
	var flashlight_was := false
	if flashlight != null:
		flashlight_was = flashlight.visible
		flashlight.visible = true
	for i in FRAMES:
		await tree.process_frame
	for node in hidden:
		node.visible = false
	if flashlight != null:
		flashlight.visible = flashlight_was
	# Los materiales del precalentado se guardan: si nadie los usa, StandardMaterial3D
	# libera su shader y habría que compilarlo otra vez cuando se vuelva a crear
	# una cueva o una nave al acercarse.
	var kept: Array = world.get_meta("warm_materials", [])
	_keep_materials(holder, kept)
	world.set_meta("warm_materials", kept)
	holder.queue_free()
	cover.queue_free()


## Añade a "kept" los materiales de las mallas de "node" y sus hijos.
static func _keep_materials(node: Node, kept: Array) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		for material in [instance.material_override, instance.material_overlay]:
			if material != null and not kept.has(material):
				kept.append(material)
		if instance.mesh != null:
			for i in instance.mesh.get_surface_count():
				var surface := instance.mesh.surface_get_material(i)
				if surface != null and not kept.has(surface):
					kept.append(surface)
	elif node is MultiMeshInstance3D:
		var multi := (node as MultiMeshInstance3D).multimesh
		if multi != null and multi.mesh != null:
			for i in multi.mesh.get_surface_count():
				var surface := multi.mesh.surface_get_material(i)
				if surface != null and not kept.has(surface):
					kept.append(surface)
	for child in node.get_children():
		_keep_materials(child, kept)


## Cuevas, restos, nave principal y cráter delante de la cámara. Lo que se saca de deco_rng
## (que usan los depósitos) se restaura al final para que los depósitos y
## posiciones del mapa no cambien.
static func _add_sites(world: Node3D, holder: Node3D, origin: Transform3D) -> void:
	var tree := world.get_tree()
	var deco_state: int = world.deco_rng.state
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var boulder: Mesh = world.land._boulder_mesh
	# Las cuevas, más lejos (son grandes); luego restos y cráter más cerca.
	var kinds := ["lava", "hielo", "falda"]
	for n in kinds.size():
		var at := origin * Vector3((n - 1) * 36.0, 0.0, -75.0)
		var site := {"pos": Vector3(at.x, world.surface_height(at.x, at.z), at.z), "rot": 0.0, "kind": kinds[n],
			"r": 11.0, "h": 6.0, "elong": 1.3}
		# Con su red de galerías, para que también se precalienten sus materiales y luces.
		var height := func(x: float, z: float) -> float: return world.surface_height(x, z)
		var net := CaveKit.generate(site, n, 1, height, [])
		if not net.is_empty():
			site["net"] = net
		holder.add_child(Sites.cave(world, site, Vector3.ZERO, "warmup_cave", boulder, rng))
		await tree.process_frame
		if not net.is_empty():
			var state := CaveKit.begin(net, Sites.palette(kinds[n]), 1)
			while not CaveKit.step(state, 6000):
				await tree.process_frame
			holder.add_child(CaveKit.finish(state, site["pos"]))
			await tree.process_frame
	for rank in 6:
		var at := origin * Vector3((rank % 3 - 1) * 18.0, 0.0, -38.0 - (rank / 3) * 22.0)
		var pos := Vector3(at.x, world.surface_height(at.x, at.z), at.z)
		holder.add_child(WreckKit.build(world, rank, pos, 0.0, Vector3.ZERO, "warmup_wreck", rng))
		await tree.process_frame
	# La nave principal entera (casco, salas, luces y cristales), más lejos.
	var ship_at := origin * Vector3(0.0, 0.0, -34.0)
	var ship_pos := Vector3(ship_at.x, world.surface_height(ship_at.x, ship_at.z), ship_at.z)
	holder.add_child(ShipKit.build(world, ship_pos, 0.0, Vector3.ZERO, "nave_warmup", rng))
	await tree.process_frame
	var crater_at := origin * Vector3(0.0, 0.0, -30.0)
	var crater_pos := Vector3(crater_at.x, world.surface_height(crater_at.x, crater_at.z), crater_at.z)
	holder.add_child(Sites.crater(world, crater_pos, 0.0, Vector3.ZERO, boulder, rng))
	world.deco_rng.state = deco_state
