extends RefCounted
## El refugio de la tripulación de la Alba, en la caverna del tubo de lava que
## elige Terrain._mark_refuge: una escotilla de chapa que cierra la caverna, la
## consola con el último mensaje, cuatro cápsulas de hibernación apagadas y,
## junto a la escotilla, el soporte de la placa con sus nombres.
## Todo va en la capa de luz 2 (como el resto de lo de las galerías) con luces
## propias. Las coordenadas son las de la red: relativas al sitio y sin girar.

const CaveKit := preload("res://scripts/cave_kit.gd")

const LAYER := 2
const DOOR_BACK := 2.5 # la escotilla, antes de la boca de la caverna
const DOOR_SIZE := Vector3(8.0, 7.0, 0.5)
const PODS := 4


# ------------------------------------------------------------ piezas con E

## Escotilla: dos hojas que se apartan al repararla (1 circuito + 1 placa).
class Hatch extends StaticBody3D:
	var leaves: Array[Node3D] = []
	var light: MeshInstance3D
	var _opened := false

	func get_hint() -> String:
		if Game.hatch_open:
			return ""
		return "Escotilla sellada · E para repararla (1 circuito + 1 placa)"

	func use_site() -> void:
		if Game.repair_hatch():
			open(true)

	## Aparta las hojas hacia las paredes (con animación o de golpe).
	func open(animate: bool) -> void:
		if _opened:
			return
		_opened = true
		for child in get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).set_deferred("disabled", true)
		if light != null:
			var lamp_material := light.material_override as StandardMaterial3D
			lamp_material.albedo_color = Color(0.2, 1.0, 0.4)
			lamp_material.emission = Color(0.2, 1.0, 0.4)
		for i in leaves.size():
			var target := Vector3(-4.2 if i == 0 else 4.2, 0, 0)
			if animate:
				create_tween().tween_property(leaves[i], "position", leaves[i].position + target, 1.4).set_trans(Tween.TRANS_SINE)
			else:
				leaves[i].position += target


## Consola con el último mensaje de la capitana.
class Console extends StaticBody3D:
	func get_hint() -> String:
		return "Consola del refugio · E para oír el último mensaje"

	func use_site() -> void:
		Game.read_final_message()


## Soporte de la placa: se coloca al llegar a Habitable.
class Plaque extends StaticBody3D:
	var plate: Node3D

	func get_hint() -> String:
		if Game.plaque_placed:
			return "Placa · Inés Valdés, Tomás Okafor, Lena Varga y Rafael Ibarra"
		if Game.stage >= Game.STAGES.size() - 1:
			return "Soporte vacío · E para dejar la placa con sus nombres"
		return "Soporte vacío: aquí irá una placa con sus nombres"

	func use_site() -> void:
		if not Game.plaque_placed and Game.stage >= Game.STAGES.size() - 1:
			Game.place_plaque()
			if plate != null:
				plate.visible = true


# ------------------------------------------------------------------ montaje

## Pone el refugio en la cueva "site" (con red). "root" es el nodo de la cueva
## y "rot" su giro, como en Sites.net_contents.
static func build(root: Node3D, site: Dictionary) -> void:
	var net: Dictionary = site["net"]
	var cavern := {}
	for pc: Dictionary in net["pieces"]:
		if pc["kind"] == "caverna" and not (pc["hall"] as PackedFloat32Array).is_empty():
			cavern = pc
	if cavern.is_empty():
		return
	var hall: PackedFloat32Array = cavern["hall"]
	var entry: Vector2 = cavern["from"]
	var center := Vector2(hall[0], hall[2])
	var dir := (center - entry).normalized() # hacia dentro de la caverna
	var holder := Node3D.new()
	holder.rotation.y = -float(site["rot"])
	root.add_child(holder)
	var metal := _material(Color(0.55, 0.58, 0.64), 0.4, 0.5)
	var dark := _material(Color(0.1, 0.11, 0.13), 0.3, 0.7)
	var accent := _material(Color(0.95, 0.55, 0.15), 0.1, 0.6)
	_door(holder, net, entry, dir, hall[1], metal, dark, accent)
	_pods(holder, net, center, dir, hall[1], metal, dark)
	_console(holder, net, center, dir, hall[1], metal, dark)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.4)
	light.light_energy = 2.0
	light.omni_range = 18.0
	light.light_cull_mask = LAYER
	light.shadow_enabled = false
	var spot := _floor(net, center, hall[1])
	light.position = Vector3(center.x, spot.y + 4.5, center.y)
	holder.add_child(light)


## Gira un nodo para que su -Z mire a la dirección "dir" (x, z).
static func _face(node: Node3D, dir: Vector2) -> void:
	node.rotation.y = atan2(-dir.x, -dir.y)


static func _floor(net: Dictionary, p: Vector2, y: float) -> Vector3:
	var fy := CaveKit.floor_y(net, p.x, p.y, y + 1.5)
	return Vector3(p.x, y if fy == INF else fy, p.y)


## La escotilla cierra la galería justo antes de la caverna; el soporte de la
## placa está a un lado, un poco más atrás.
static func _door(holder: Node3D, net: Dictionary, entry: Vector2, dir: Vector2, y: float, metal: Material, dark: Material, accent: Material) -> void:
	var at := entry - dir * DOOR_BACK
	var floor_at := _floor(net, at, y)
	var hatch := Hatch.new()
	hatch.position = floor_at
	_face(hatch, dir)
	holder.add_child(hatch)
	# Más ancha y alta que la galería: los bordes quedan metidos en la roca.
	var half := DOOR_SIZE.x / 2.0
	for i in 2:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, DOOR_SIZE.y / 2.0 - 0.5, 0)
		hatch.add_child(leaf)
		hatch.leaves.append(leaf)
		var sign := -1.0 if i == 0 else 1.0
		_box(leaf, Vector3(half, DOOR_SIZE.y, DOOR_SIZE.z), Vector3(sign * half / 2.0, 0, 0), metal)
		# Banda de aviso y remaches de chapa de la nave.
		_box(leaf, Vector3(half, 0.3, DOOR_SIZE.z + 0.04), Vector3(sign * half / 2.0, 1.0, 0), accent)
		_box(leaf, Vector3(half, 0.3, DOOR_SIZE.z + 0.04), Vector3(sign * half / 2.0, -0.6, 0), accent)
		for k in 3:
			_box(leaf, Vector3(0.12, DOOR_SIZE.y, 0.06), Vector3(sign * (0.5 + k * 1.2), 0, DOOR_SIZE.z / 2.0 + 0.03), dark)
	# Panel de control a la derecha de quien llega (+X local con -Z hacia la caverna).
	var panel := Node3D.new()
	panel.position = Vector3(1.0, 1.4, DOOR_SIZE.z / 2.0 + 0.06)
	hatch.leaves[1].add_child(panel)
	_box(panel, Vector3(0.5, 0.7, 0.08), Vector3.ZERO, dark)
	var lamp_material := _glow(Color(1.0, 0.2, 0.1))
	hatch.light = _box(panel, Vector3(0.2, 0.2, 0.05), Vector3(0, 0.1, 0.06), lamp_material)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.35, 0.2)
	lamp.light_energy = 0.8
	lamp.omni_range = 6.0
	lamp.light_cull_mask = LAYER
	lamp.shadow_enabled = false
	lamp.position = Vector3(0, 1.0, 1.0)
	hatch.add_child(lamp)
	var shape := BoxShape3D.new()
	shape.size = DOOR_SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0, DOOR_SIZE.y / 2.0 - 0.5, 0)
	hatch.add_child(collision)
	if Game.hatch_open:
		hatch.open(false)
		lamp.queue_free()
	# Soporte de la placa: un poste con un marco, a un lado del pasillo.
	var side := Vector2(-dir.y, dir.x)
	var stand_at := at - dir * 1.8 + side * 1.9
	var stand_floor := _floor(net, stand_at, y)
	var stand := Plaque.new()
	stand.position = stand_floor
	_face(stand, dir)
	holder.add_child(stand)
	_box(stand, Vector3(0.12, 1.1, 0.12), Vector3(0, 0.55, 0), dark)
	_box(stand, Vector3(0.75, 0.5, 0.06), Vector3(0, 1.2, 0), metal)
	var plate := Node3D.new()
	plate.position = Vector3(0, 1.2, 0.05)
	stand.add_child(plate)
	_box(plate, Vector3(0.65, 0.4, 0.02), Vector3.ZERO, accent)
	var names := Label3D.new()
	names.text = "INÉS VALDÉS · TOMÁS OKAFOR\nLENA VARGA · RAFAEL IBARRA"
	names.font_size = 24
	names.pixel_size = 0.0022
	names.modulate = Color(0.1, 0.06, 0.02)
	names.outline_size = 0
	names.position = Vector3(0, 0, 0.015)
	names.layers = LAYER
	plate.add_child(names)
	stand.plate = plate
	plate.visible = Game.plaque_placed
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 1.5, 0.3)
	var stand_col := CollisionShape3D.new()
	stand_col.shape = box
	stand_col.position = Vector3(0, 0.75, 0)
	stand.add_child(stand_col)


## Cuatro cápsulas de hibernación en arco al fondo de la caverna, con la tapa
## de cristal y las luces apagadas.
static func _pods(holder: Node3D, net: Dictionary, center: Vector2, dir: Vector2, y: float, metal: Material, dark: Material) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 0.95, 0.4)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	var off := _glow(Color(0.5, 0.08, 0.04), 0.5)
	for k in PODS:
		var angle := (k - (PODS - 1) / 2.0) * deg_to_rad(32.0)
		var out := dir.rotated(angle)
		var p := center + out * 7.0
		var spot := _floor(net, p, y)
		var pod := Node3D.new()
		pod.position = spot
		_face(pod, -out) # los pies a la pared: la cabeza mira al centro
		holder.add_child(pod)
		_box(pod, Vector3(1.1, 0.5, 2.3), Vector3(0, 0.25, 0), metal)
		_box(pod, Vector3(1.0, 0.1, 2.2), Vector3(0, 0.55, 0), dark)
		var lid := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.5
		cyl.bottom_radius = 0.5
		cyl.height = 2.1
		cyl.radial_segments = 10
		lid.mesh = cyl
		lid.material_override = glass
		lid.layers = LAYER
		lid.rotation_degrees.x = 90.0
		lid.scale = Vector3(1.0, 1.0, 0.55)
		lid.position = Vector3(0, 0.62, 0)
		pod.add_child(lid)
		_box(pod, Vector3(0.9, 0.04, 0.2), Vector3(0, 0.56, 1.0), off)
		var body := StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.1, 1.0, 2.3)
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = Vector3(0, 0.5, 0)
		body.add_child(col)
		pod.add_child(body)


## La consola, entre la entrada y las cápsulas, mirando a quien entra.
static func _console(holder: Node3D, net: Dictionary, center: Vector2, dir: Vector2, y: float, metal: Material, dark: Material) -> void:
	var spot := _floor(net, center + dir * 1.5, y)
	var console := Console.new()
	console.position = spot
	_face(console, -dir)
	holder.add_child(console)
	_box(console, Vector3(1.4, 0.9, 0.7), Vector3(0, 0.45, 0), metal)
	var top := Node3D.new()
	top.position = Vector3(0, 1.0, -0.1)
	top.rotation_degrees.x = 35.0 # la pantalla mira hacia arriba y hacia quien entra (-Z)
	console.add_child(top)
	_box(top, Vector3(1.3, 0.7, 0.08), Vector3.ZERO, dark)
	_box(top, Vector3(1.1, 0.5, 0.05), Vector3(0, 0, -0.04), _glow(Color(1.0, 0.7, 0.25), 1.2))
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 1.4, 0.8)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0, 0.7, 0)
	console.add_child(col)


static func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


static func _glow(color: Color, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.layers = LAYER
	node.position = pos
	parent.add_child(node)
	return node
