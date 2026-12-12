extends Node
## Precalentado: dibuja una vez, detrás de una pantalla de carga, cada tipo de
## construcción, módulo y luz. Así los shaders se compilan ahora y no con un
## tirón la primera vez que el jugador los ve (en el navegador son segundos).

const Machine := preload("res://scripts/machine.gd")
const Module := preload("res://scripts/module.gd")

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
	holder.queue_free()
	cover.queue_free()
