extends SceneTree
## Visor de modelos: coloca cada máquina con su modelo (abajo) junto a la forma
## por código (arriba), con luz de día como en el juego, y guarda una hoja de
## capturas con las llamadas de dibujo y los triángulos de cada una.
##
##   godot --path . -s tools/visor.gd -- perforadora,panel,monitor_oxigeno
##
## Variables de entorno: OUT = carpeta de salida (por defecto capturas/modelos) y
## NAME = nombre de la hoja (por defecto la lista de máquinas). Con --headless no
## dibuja: usa xvfb-run (en la nube) o una ventana normal.

const CELL := Vector2i(480, 300)
const ICON := 128
const LABEL_WIDTH := 400
const VIEWS := {
	"frente": Vector3(0.0, 0.3, -1.0),
	"lado": Vector3(1.0, 0.3, -0.25),
	"cerca": Vector3(-0.6, 0.55, -0.8),
}

var _viewport: SubViewport
var _camera: Camera3D
var _stage: Node3D
# Se cargan al empezar: los autoloads (Game, Sfx) aún no existen al compilar este script.
var Machine
var Icons
var Game


func _initialize() -> void:
	var kinds := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		kinds.append_array(arg.split(","))
	if kinds.is_empty():
		push_error("Uso: godot -s tools/visor.gd -- panel,generador")
		quit(1)
		return
	_run(kinds)


func _run(kinds: PackedStringArray) -> void:
	Machine = load("res://scripts/machine.gd")
	Icons = load("res://scripts/icons.gd")
	Game = root.get_node("Game")
	Game.skip_title = true
	root.get_node("Sfx").set_process(false)  # sound.gd espera la escena principal
	_build_world()
	await process_frame
	var rows := []
	for kind in kinds:
		var row := await _shoot(kind)
		rows.append(row)
	var out := OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "capturas/modelos"
	var sheet_name := OS.get_environment("NAME") if OS.get_environment("NAME") != "" else "_".join(kinds)
	DirAccess.make_dir_recursive_absolute(out)
	var sheet := await _sheet(rows)
	sheet.save_png("%s/%s.png" % [out, sheet_name])
	print("Hoja: %s/%s.png" % [out, sheet_name])
	quit()


func _build_world() -> void:
	_viewport = SubViewport.new()
	_viewport.size = CELL
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.45, 0.6, 0.85)
	sky_material.sky_horizon_color = Color(0.75, 0.82, 0.9)
	sky_material.ground_horizon_color = Color(0.75, 0.82, 0.9)
	sky_material.ground_bottom_color = Color(0.45, 0.4, 0.38)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.7, 0.78, 0.9)
	environment.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	_viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 160.0, 0.0)  # alumbra el lado -Z
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	_viewport.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.62, 0.45, 0.35)
	ground.material_override = ground_material
	_viewport.add_child(ground)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_viewport.add_child(_camera)


## Cuenta llamadas de dibujo (una por superficie visible) y triángulos.
func _count(machine: Node3D) -> Vector2i:
	var calls := 0
	var triangles := 0
	for node in machine.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null or not mesh_instance.visible:
			continue
		calls += mesh_instance.mesh.get_surface_count()
		triangles += mesh_instance.mesh.get_faces().size() / 3
	return Vector2i(calls, triangles)


func _make(kind: String, with_model: bool) -> Node3D:
	Machine.use_models = with_model
	if kind == "rover":
		# El róver no es una Machine: tiene su propio script.
		var rover = load("res://scripts/rover.gd").new()
		rover.setup(kind)
		rover.set_physics_process(false)
		rover.collision_layer = 0
		return rover
	var machine = Machine.new()
	machine.setup(kind)
	machine.set_process(false)
	machine.collision_layer = 0
	if Game.MACHINES[kind].has("display"):
		machine.update_screen(0.6)
	return machine


func _frame(machine: Node3D, direction: Vector3, zoom: float) -> void:
	var size: Vector3 = machine.footprint
	var center := Vector3(0, size.y / 2.0, 0)
	var radius := maxf(maxf(size.x, size.z) * 0.75, size.y * 0.55) * zoom
	var distance := radius / tan(deg_to_rad(_camera.fov / 2.0)) * 1.4
	_camera.global_position = center + direction.normalized() * distance
	_camera.look_at(center, Vector3.UP)


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return _viewport.get_texture().get_image()


func _shoot(kind: String) -> Dictionary:
	var row := {"kind": kind, "shots": {}, "stats": {}}
	for with_model in [false, true]:
		var machine = _make(kind, with_model)
		_stage.add_child(machine)
		row["stats"][with_model] = _count(machine)
		for view in VIEWS:
			_frame(machine, VIEWS[view], 0.85 if view == "cerca" else 1.0)
			row["shots"][[with_model, view]] = await _grab()
		if with_model:
			# Silueta de colocación (verde) de frente.
			var ghost_material := StandardMaterial3D.new()
			ghost_material.albedo_color = Color(0.2, 1.0, 0.35, 0.45)
			ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			machine.make_ghost(ghost_material)
			_frame(machine, VIEWS["cerca"], 1.2)
			row["ghost"] = await _grab()
		_stage.remove_child(machine)
		machine.free()
	for with_model in [false, true]:
		Machine.use_models = with_model
		var icons = Icons.new()
		root.add_child(icons)
		icons.render([kind])
		await icons.finished
		row["icon_%s" % with_model] = icons.textures[kind].get_image()
		icons.queue_free()
	Machine.use_models = true
	return row


func _sheet(rows: Array) -> Image:
	var width := LABEL_WIDTH + CELL.x * 3 + CELL.y
	var height := CELL.y * 2 * rows.size()
	var layer := SubViewport.new()
	layer.size = Vector2i(width, height)
	layer.transparent_bg = false
	layer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(layer)
	var back := ColorRect.new()
	back.color = Color(0.12, 0.13, 0.15)
	back.size = Vector2(width, height)
	layer.add_child(back)
	for r in rows.size():
		var row: Dictionary = rows[r]
		var top := r * CELL.y * 2
		var before: Vector2i = row["stats"][false]
		var after: Vector2i = row["stats"][true]
		_text(layer, "%s\nantes: %d llamadas, %d triángulos\nahora: %d llamadas, %d triángulos" % [
				row["kind"], before.x, before.y, after.x, after.y], Vector2(10, top + 10), 18)
		_text(layer, "código", Vector2(10, top + 140), 16)
		_text(layer, "modelo", Vector2(10, top + CELL.y + 140), 16)
		for v in VIEWS.size():
			var view: String = VIEWS.keys()[v]
			for m in 2:
				_picture(layer, row["shots"][[m == 1, view]], Vector2(LABEL_WIDTH + v * CELL.x, top + m * CELL.y), Vector2(CELL))
		var x := LABEL_WIDTH + CELL.x * 3
		_picture(layer, row["icon_false"], Vector2(x + 10, top + 20), Vector2(ICON, ICON))
		_picture(layer, row["icon_true"], Vector2(x + 10, top + CELL.y + 20), Vector2(ICON, ICON))
		_picture(layer, row["ghost"], Vector2(x, top + CELL.y + 150), Vector2(CELL.y - 20, (CELL.y - 20) * CELL.y / CELL.x))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return layer.get_texture().get_image()


func _picture(parent: Node, image: Image, pos: Vector2, size: Vector2) -> void:
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(image)
	rect.position = pos
	rect.size = size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(rect)


func _text(parent: Node, text: String, pos: Vector2, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
