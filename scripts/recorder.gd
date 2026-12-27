extends StaticBody3D
## Grabadora de la tripulación, junto a cada resto de la estela: con E o clic
## abre un panel con su mensaje (el HUD lo pinta). Parpadea hasta que se oye.

## Número de la grabadora (1 la más cercana a la nave, 6 la del salar).
var number := 1
var _light: MeshInstance3D
var _material: StandardMaterial3D


func _ready() -> void:
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color(0.25, 0.28, 0.32)
	shell.metallic = 0.4
	shell.roughness = 0.6
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color(0.95, 0.55, 0.15)
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.4, 1.0, 0.5)
	_material.emission_enabled = true
	_material.emission = Color(0.2, 1.0, 0.4)
	# Una caja baja con una banda naranja, una antena corta y la luz.
	_box(Vector3(0.5, 0.28, 0.34), Vector3(0, 0.14, 0), shell)
	_box(Vector3(0.52, 0.05, 0.36), Vector3(0, 0.08, 0), accent)
	var mast := CylinderMesh.new()
	mast.top_radius = 0.012
	mast.bottom_radius = 0.012
	mast.height = 0.5
	var mast_node := MeshInstance3D.new()
	mast_node.mesh = mast
	mast_node.material_override = shell
	mast_node.position = Vector3(0.18, 0.53, -0.08)
	add_child(mast_node)
	_light = _box(Vector3(0.1, 0.04, 0.1), Vector3(-0.12, 0.3, 0.05), _material)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 0.4, 0.44)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.2
	add_child(col)


func _process(_delta: float) -> void:
	# Verde intermitente mientras no se haya oído; fija y tenue después.
	if number in Game.logs_heard:
		_material.emission_energy_multiplier = 0.4
	else:
		_material.emission_energy_multiplier = 0.2 + 1.8 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))


func get_hint() -> String:
	var heard := " · oída" if number in Game.logs_heard else ""
	return "Grabadora de la tripulación %d%s · E o clic para escuchar" % [number, heard]


func read_log() -> void:
	Game.recording_requested.emit(number)


func _box(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	add_child(part)
	return part
