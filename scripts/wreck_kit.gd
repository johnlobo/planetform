extends RefCounted
## Kit de piezas rotas para los restos de naves de la estela. Cada resto es
## una pieza principal (chatarra y mástil, depósito, contenedores, ala,
## cabina o motor con sección de casco) con chatarra suelta alrededor, un
## surco de arrastre y una mancha de quemado. Las piezas fijas se juntan en
## pocas mallas (MeshMerge); la chatarra son cuerpos aparte que se desmontan.

const LootCrate := preload("res://scripts/loot_crate.gd")
const MeshMerge := preload("res://scripts/mesh_merge.gd")
const Scrap := preload("res://scripts/scrap.gd")
const Recorder := preload("res://scripts/recorder.gd")
const ModelParts := preload("res://scripts/model_parts.gd")

# Radio libre alrededor del centro para la chatarra suelta, según el resto.
const CLEAR := [3.6, 3.8, 5.8, 6.2, 5.2, 7.2]
# Piezas de chatarra desmontable de cada resto.
const SCRAPS := [4, 3, 3, 3, 3, 3]
# Cuánto sube la mancha sobre el suelo, para que no se mezcle con él.
const LIFT := 0.18


class Ctx:
	var world: Node3D
	var pos: Vector3
	var basis: Basis
	var root: StaticBody3D
	var solid: Node3D
	var parts: Array = []
	var models := {} # piezas de models/*.glb, juntas en una malla (ModelParts)
	var crates: Array = [] # posiciones (x, z) de las cajas, para no poner chatarra encima
	var rng: RandomNumberGenerator
	var id := ""
	var k := 1.0 # tamaño del resto (±20 %)
	var tail := 4.0 # hasta dónde llega la pieza por detrás, para el surco
	var hull: StandardMaterial3D
	var burnt: StandardMaterial3D
	var stripe: StandardMaterial3D
	var dark: StandardMaterial3D
	var glass: StandardMaterial3D


## Construye el resto número "rank" (0 el más lejano de la nave, 5 el más
## cercano). "pos" ya apunta con X en la dirección de la estela.
static func build(world: Node3D, rank: int, pos: Vector3, rot: float, center: Vector3, id: String, rng: RandomNumberGenerator) -> Node3D:
	return finish(begin(world, rank, pos, rot, center, id, rng), rank)


## Primera mitad: la pieza principal. Va separada de finish (chatarra, surco y
## fusión de mallas) para repartirlas en dos fotogramas; el orden de lo que se
## saca de "rng" es el mismo que si fuera una sola función.
static func begin(world: Node3D, rank: int, pos: Vector3, rot: float, center: Vector3, id: String, rng: RandomNumberGenerator) -> Ctx:
	var c := Ctx.new()
	c.world = world
	c.pos = pos
	c.basis = Basis(Vector3.UP, rot)
	c.rng = rng
	c.id = id
	c.k = rng.randf_range(1.0, 1.2) if rank == 5 else rng.randf_range(0.8, 1.2)
	c.root = StaticBody3D.new()
	c.root.position = pos - center
	c.root.rotation.y = rot
	c.solid = Node3D.new()
	c.root.add_child(c.solid)
	c.hull = _material(Color(0.72, 0.74, 0.77), 0.4, 0.6)
	c.burnt = _material(Color(0.18, 0.18, 0.2), 0.2, 0.6)
	c.stripe = _material(Color(0.95, 0.55, 0.15), 0.1, 0.6)
	c.dark = _material(Color(0.05, 0.05, 0.06), 0.0, 0.9)
	c.glass = StandardMaterial3D.new()
	c.glass.albedo_color = Color(0.5, 0.75, 1.0, 0.12)
	c.glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.glass.roughness = 0.1
	var tail := 4.0
	match rank:
		0:
			tail = _scrap_pile(c)
		1:
			tail = _tank(c)
		2:
			tail = _containers(c)
		3:
			tail = _wing(c)
		4:
			tail = _cabin(c)
		_:
			tail = _engine_and_hull(c)
	c.tail = tail
	return c


## Segunda mitad: chatarra suelta, surco de arrastre y mallas fusionadas.
static func finish(c: Ctx, rank: int) -> Node3D:
	_scatter(c, rank)
	_recorder(c, rank)
	_furrow(c, c.tail)
	MeshMerge.merge(c.solid, c.parts)
	ModelParts.flush(c.models, c.solid)
	return c.root


# --- Piezas principales ---------------------------------------------------

## Chatarra y mástil de antena caído: el resto del borde del salar.
static func _scrap_pile(c: Ctx) -> float:
	var asm := _on_ground(c, 0.0, 0.0, 0.0, 0.0)
	if not _model(c, "resto_chatarra", asm):
		# Mástil casi tumbado, apoyado en una placa, con su plato y travesaños.
		var mast := asm * _xf(Vector3(0, 1.0, 0), Vector3(0, 0, -78))
		_cyl(c, mast, 0.09, 0.09, 4.2, c.hull, 6)
		_cyl(c, mast * _xf(Vector3(0.0, 1.9, 0.0), Vector3(0, 0, 90)), 0.55, 0.55, 0.06, c.hull, 8)
		_box(c, mast * _xf(Vector3(0, 0.9, 0), Vector3.ZERO), Vector3(0.05, 0.05, 1.2), c.burnt)
		_box(c, mast * _xf(Vector3(0, 0.0, 0), Vector3.ZERO), Vector3(0.05, 0.05, 0.9), c.burnt)
		# Placas y una viga doblada fijas (no se desmontan).
		_box(c, asm * _xf(Vector3(1.0, 0.45, 1.3), Vector3(8, 25, 20)), Vector3(1.4, 0.08, 1.0), c.hull)
		_box(c, asm * _xf(Vector3(-0.7, 0.12, -1.1), Vector3(-6, 70, 4)), Vector3(1.2, 0.08, 0.8), c.burnt)
		_box(c, asm * _xf(Vector3(1.8, 0.2, -0.4), Vector3(0, 40, 14)), Vector3(1.8, 0.12, 0.12), c.hull)
		_box(c, asm * _xf(Vector3(2.3, 0.2, -0.9), Vector3(0, -20, 0)), Vector3(0.9, 0.12, 0.12), c.hull)
	_collide_box(c, asm * _xf(Vector3(1.0, 0.3, 1.3), Vector3(8, 25, 20)), Vector3(1.4, 0.5, 1.0))
	_crate(c, c.id, asm * Vector3(-1.9, 0, 1.6))
	return 5.0


## Depósito de combustible abollado, con una mancha oscura en el suelo.
static func _tank(c: Ctx) -> float:
	var asm := _on_ground(c, 0.0, 0.0, 0.0, 0.5) * _xf(Vector3.ZERO, Vector3(7, 0, 0))
	var body := asm * _xf(Vector3(0, 1.0, 0), Vector3(0, 0, 90))
	if not _model(c, "resto_deposito", asm):
		var tank_mat := _material(Color(0.46, 0.5, 0.42), 0.35, 0.6)
		# Abollado: más aplastado a lo ancho que a lo alto.
		var dented := Transform3D(body.basis * Basis.from_scale(Vector3(0.82, 1.0, 1.0)), body.origin)
		_cyl(c, dented, 1.2, 1.2, 3.4, tank_mat, 9)
		for end in [-1.7, 1.7]:
			var cap := asm * _xf(Vector3(end, 1.0, 0), Vector3.ZERO)
			_mesh(c, cap * Transform3D(Basis.from_scale(Vector3(0.5, 0.82, 1.0)), Vector3.ZERO), _sphere(1.2, 9), tank_mat)
		for x in [-0.8, 0.9]:
			_cyl(c, asm * _xf(Vector3(x, 1.0, 0), Vector3(0, 0, 90)) * Transform3D(Basis.from_scale(Vector3(0.82, 1.0, 1.0)), Vector3.ZERO), 1.25, 1.25, 0.22, c.stripe, 9)
		_box(c, asm * _xf(Vector3(0.1, 2.0, 0.2), Vector3(0, 20, 0)), Vector3(0.5, 0.3, 0.5), c.dark)
	_cyl_collide(c, body, 1.15, 3.4)
	_stain(c, Vector3(0.8, 0, 1.0) * c.k, 3.2 * c.k)
	_crate(c, c.id, asm * Vector3(0.6, 0, 2.7))
	return 4.0


## Dos contenedores enteros (uno caído de lado) y uno reventado con la caja.
static func _containers(c: Ctx) -> float:
	var rust := _material(Color(0.58, 0.3, 0.16), 0.2, 0.7)
	var blue := _material(Color(0.2, 0.36, 0.56), 0.2, 0.7)
	var a := _on_ground(c, -2.8, -2.4, 25.0, 0.1) * _xf(Vector3(0, 1.0, 0), Vector3(0, 0, 5))
	_container(c, a, rust, "resto_contenedor_oxido")
	var b := _on_ground(c, 2.9, -2.9, -40.0, 0.6) * _xf(Vector3(0, 1.0, 0), Vector3(14, 0, 12))
	_container(c, b, blue, "resto_contenedor_azul")
	# El reventado: sin frente ni suelo, con el techo medio caído.
	var burst := _on_ground(c, 0.4, 3.2, 200.0, 0.0)
	if not _model(c, "resto_contenedor_roto", burst):
		_box(c, burst * _xf(Vector3(-1.45, 1.0, 0), Vector3.ZERO), Vector3(0.1, 2.0, 2.0), rust)
		_box(c, burst * _xf(Vector3(0, 1.0, -0.95), Vector3.ZERO), Vector3(3.0, 2.0, 0.1), rust)
		_box(c, burst * _xf(Vector3(0, 1.0, 0.95), Vector3(8, 0, 0)), Vector3(3.0, 2.0, 0.1), rust)
		_box(c, burst * _xf(Vector3(-0.5, 2.05, 0.1), Vector3(5, 0, -16)), Vector3(2.2, 0.1, 2.0), rust)
	_collide_box(c, burst * _xf(Vector3(-1.45, 1.0, 0), Vector3.ZERO), Vector3(0.1, 2.0, 2.0))
	_collide_box(c, burst * _xf(Vector3(0, 1.0, -0.95), Vector3.ZERO), Vector3(3.0, 2.0, 0.1))
	_collide_box(c, burst * _xf(Vector3(0, 1.0, 0.95), Vector3(8, 0, 0)), Vector3(3.0, 2.0, 0.1))
	_collide_box(c, burst * _xf(Vector3(-0.5, 2.05, 0.1), Vector3(5, 0, -16)), Vector3(2.2, 0.1, 2.0))
	# Bultos desperdigados delante de la abertura.
	for n in 5:
		var spot := burst * _xf(Vector3(1.9 + c.rng.randf_range(0.0, 1.6), 0.25, c.rng.randf_range(-1.4, 1.4)), Vector3(c.rng.randf_range(-15, 15), c.rng.randf_range(0, 90), c.rng.randf_range(-15, 15)))
		_box(c, spot, Vector3(c.rng.randf_range(0.4, 0.8), c.rng.randf_range(0.3, 0.6), c.rng.randf_range(0.4, 0.7)), c.hull if n % 2 == 0 else rust)
	_crate(c, c.id + "_b", burst * Vector3(-0.2, 0, 0))
	_crate(c, c.id, _on_ground(c, 0.1, -2.5, 0.0, 0.0) * Vector3.ZERO)
	return 6.0


## Ala arrancada, clavada en diagonal, con la caja debajo del lado alto.
static func _wing(c: Ctx) -> float:
	var asm := _on_ground(c, 0.0, 0.0, 0.0, 0.0) * _xf(Vector3(0, 1.0, 0), Vector3(8, 0, -14))
	var wing_model := _model(c, "resto_ala", asm)
	if not wing_model:
		_box(c, asm * _xf(Vector3(0, 0, -0.4), Vector3.ZERO), Vector3(9.0, 0.18, 2.4), c.hull)
	_collide_box(c, asm, Vector3(9.0, 0.3, 3.2))
	# Borde roto en dientes.
	var x := -4.2
	while x < 4.4:
		var length := c.rng.randf_range(0.25, 0.85)
		_box(c, asm * _xf(Vector3(x, 0, 0.8 + length / 2.0), Vector3.ZERO), Vector3(1.0, 0.18, length), c.hull)
		x += 1.2
	if not wing_model:
		_box(c, asm * _xf(Vector3(-2.0, 0.12, -1.0), Vector3.ZERO), Vector3(3.0, 0.1, 0.35), c.stripe)
		_box(c, asm * _xf(Vector3(1.5, 0.12, -0.2), Vector3.ZERO), Vector3(0.3, 0.1, 0.3), c.burnt)
		# La luz de posición rota, apagada.
		var lamp := _material(Color(0.5, 0.06, 0.06), 0.0, 0.3)
		lamp.emission_enabled = true
		lamp.emission = Color(0.55, 0.04, 0.04)
		lamp.emission_energy_multiplier = 0.5
		_box(c, asm * _xf(Vector3(-4.4, 0.18, -1.4), Vector3.ZERO), Vector3(0.25, 0.2, 0.25), lamp)
	_crate(c, c.id, _on_ground(c, -3.0, 0.4, 0.0, 0.0) * Vector3.ZERO)
	return 6.0


## Cabina con ventanas de cristal y un asiento que se ve dentro; la caja
## está detrás.
static func _cabin(c: Ctx) -> float:
	var asm := _on_ground(c, 0.0, 0.0, 0.0, 0.25) * _xf(Vector3.ZERO, Vector3(8, 0, -6))
	var cabin_model := _model(c, "resto_cabina", asm)
	if not cabin_model:
		_box(c, asm * _xf(Vector3(0, 0.075, 0), Vector3.ZERO), Vector3(3.6, 0.15, 2.5), c.dark)
		for side in [-1.0, 1.0]:
			_box(c, asm * _xf(Vector3(-0.1, 0.35, side * 1.2), Vector3.ZERO), Vector3(3.4, 0.7, 0.1), c.hull)
			_box(c, asm * _xf(Vector3(-0.1, 1.85, side * 1.2), Vector3.ZERO), Vector3(3.4, 0.3, 0.1), c.hull)
			for mx in [-1.7, -0.5, 0.7, 1.5]:
				_box(c, asm * _xf(Vector3(mx, 1.275, side * 1.2), Vector3.ZERO), Vector3(0.1, 1.15, 0.12), c.dark)
	# El cristal solo de un lado: el otro está roto.
	var pane := MeshInstance3D.new()
	var pane_mesh := BoxMesh.new()
	pane_mesh.size = Vector3(3.1, 1.05, 0.03)
	pane.mesh = pane_mesh
	pane.material_override = c.glass
	pane.transform = asm * _xf(Vector3(-0.1, 1.275, -1.2), Vector3.ZERO)
	c.solid.add_child(pane)
	if not cabin_model:
		_box(c, asm * _xf(Vector3(-0.1, 2.05, 0), Vector3(0, 0, 3)), Vector3(3.6, 0.12, 2.6), c.hull)
		_box(c, asm * _xf(Vector3(-1.85, 1.0, 0), Vector3.ZERO), Vector3(0.12, 2.0, 2.5), c.burnt)
		_cyl(c, asm * _xf(Vector3(2.55, 1.05, 0), Vector3(0, 0, -90)), 0.15, 1.25, 1.6, c.burnt, 8)
		# Asientos (uno caído) y la consola con una luz tenue.
		_box(c, asm * _xf(Vector3(-0.2, 0.35, -0.55), Vector3.ZERO), Vector3(0.6, 0.4, 0.6), c.burnt)
		_box(c, asm * _xf(Vector3(-0.55, 0.95, -0.55), Vector3(0, 0, 8)), Vector3(0.12, 0.9, 0.6), c.burnt)
		_box(c, asm * _xf(Vector3(0.1, 0.25, 0.6), Vector3(0, 30, 70)), Vector3(0.6, 0.4, 0.6), c.burnt)
		_box(c, asm * _xf(Vector3(1.1, 0.4, 0), Vector3.ZERO), Vector3(0.5, 0.8, 2.0), c.dark)
		var screen := _material(Color(0.1, 0.4, 0.5), 0.0, 0.3)
		screen.emission_enabled = true
		screen.emission = Color(0.1, 0.6, 0.8)
		screen.emission_energy_multiplier = 0.6
		_box(c, asm * _xf(Vector3(0.84, 0.85, 0), Vector3.ZERO), Vector3(0.06, 0.1, 1.4), screen)
	_collide_box(c, asm * _xf(Vector3(0.7, 1.1, 0), Vector3.ZERO), Vector3(5.2, 2.2, 2.6))
	_crate(c, c.id, asm * Vector3(-3.3, 0, 1.0))
	return 6.0


## Tobera quemada con tubos sueltos y media sección de casco por la que se
## puede pasar. Una caja dentro del casco y otra junto al motor.
static func _engine_and_hull(c: Ctx) -> float:
	var engine := _on_ground(c, 3.7, 0.0, 0.0, 0.0) * _xf(Vector3(0, 0.9, 0), Vector3(0, 0, 8))
	var axis := engine * _xf(Vector3.ZERO, Vector3(0, 0, -90))
	if not _model(c, "resto_motor", engine):
		_cyl(c, axis, 0.9, 1.9, 3.2, c.burnt, 9)
		_cyl(c, axis * _xf(Vector3(0, -1.55, 0), Vector3.ZERO), 1.75, 1.75, 0.12, c.dark, 9)
		_cyl(c, axis * _xf(Vector3(0, 0.2, 0), Vector3.ZERO), 1.35, 1.35, 0.25, c.stripe, 9)
	_cyl_collide(c, axis, 1.6, 3.2)
	for n in 3:
		var pipe := _on_ground(c, 0.7 + c.rng.randf_range(-0.3, 0.3), c.rng.randf_range(-2.4, 2.4), c.rng.randf_range(0, 360), 0.0) * _xf(Vector3(0, 0.15, 0), Vector3(0, 0, 90))
		_cyl(c, pipe, 0.12, 0.12, c.rng.randf_range(1.4, 2.4), c.hull, 6)
	_crate(c, c.id + "_b", _on_ground(c, 3.2, 3.2, 0.0, 0.0) * Vector3.ZERO)
	# Media sección de casco: un arco abierto por los dos lados y con un hueco en un costado.
	var asm := _on_ground(c, -3.0, 0.0, 0.0, 0.1)
	var length := 7.0
	var tilt_deg := rad_to_deg(atan2(0.85, 1.75))
	var hull_model := _model(c, "resto_casco", asm)
	_wall(c, asm, Vector3(0, 1.05, -1.75), Vector3.ZERO, Vector3(length, 2.1, 0.14), not hull_model)
	_wall(c, asm, Vector3(-2.2, 1.05, 1.75), Vector3.ZERO, Vector3(2.6, 2.1, 0.14), not hull_model)
	_wall(c, asm, Vector3(2.2, 1.05, 1.75), Vector3.ZERO, Vector3(2.6, 2.1, 0.14), not hull_model)
	_wall(c, asm, Vector3(0, 2.525, -0.875), Vector3(-tilt_deg, 0, 0), Vector3(length, 0.14, 1.95), not hull_model)
	_wall(c, asm, Vector3(-2.3, 2.525, 0.875), Vector3(tilt_deg, 0, 0), Vector3(2.4, 0.14, 1.95), not hull_model)
	_wall(c, asm, Vector3(2.3, 2.525, 0.875), Vector3(tilt_deg, 0, 0), Vector3(2.4, 0.14, 1.95), not hull_model)
	if not hull_model:
		for x in [-3.4, -1.5, 1.5, 3.4]:
			_box(c, asm * _xf(Vector3(x, 1.05, -1.65), Vector3.ZERO), Vector3(0.14, 2.1, 0.2), c.burnt)
			_box(c, asm * _xf(Vector3(x, 2.5, -0.85), Vector3(-tilt_deg, 0, 0)), Vector3(0.14, 0.2, 2.0), c.burnt)
			if absf(x) > 1.0:
				_box(c, asm * _xf(Vector3(x, 1.05, 1.65), Vector3.ZERO), Vector3(0.14, 2.1, 0.2), c.burnt)
				_box(c, asm * _xf(Vector3(x, 2.5, 0.85), Vector3(tilt_deg, 0, 0)), Vector3(0.14, 0.2, 2.0), c.burnt)
		_box(c, asm * _xf(Vector3(0.5, 1.0, -1.78), Vector3.ZERO), Vector3(0.7, 1.6, 0.16), c.stripe)
	for cable in [Vector3(-3.2, 2.0, -0.4), Vector3(3.2, 2.1, 0.6), Vector3(-3.3, 2.2, 0.9)]:
		_box(c, asm * _xf(cable, Vector3(c.rng.randf_range(-12, 12), 0, c.rng.randf_range(-12, 12))), Vector3(0.05, 1.3, 0.05), c.dark)
	_crate(c, c.id, asm * Vector3(1.8, 0, -1.0))
	return 8.0


# --- Chatarra desmontable, surco y mancha --------------------------------

## Piezas sueltas alrededor del resto, cada una un cuerpo aparte que se puede
## desmontar con la herramienta: hierro, y una "placa de casco" por resto.
static func _scatter(c: Ctx, rank: int) -> void:
	var count: int = SCRAPS[rank]
	var clear := minf(float(CLEAR[rank]) * c.k, 8.2)
	var start := c.rng.randf_range(0.0, TAU)
	var trozo := c.id.trim_prefix("nave_")
	for n in count:
		var angle := start + n * TAU / count
		var spot := Vector2.ZERO
		for attempt in 12:
			spot = Vector2(cos(angle), sin(angle)) * (clear + c.rng.randf_range(0.0, 1.2))
			var free := true
			for crate: Vector2 in c.crates:
				if crate.distance_to(spot) < 2.0:
					free = false
			if free:
				break
			angle += 0.35
		var body := Scrap.new()
		var is_plate := n == count - 1
		body.scrap_id = "chatarra_%s_%d" % [trozo, n]
		body.label = "Placa de casco" if is_plate else "Chatarra"
		body.reward = {"placa": 1} if is_plate else {"hierro": c.rng.randi_range(1, 2)}
		body.set_meta("scrap", body.scrap_id)
		var xf := _on_ground_raw(c, spot.x, spot.y, c.rng.randf_range(0, 360), 0.0)
		body.transform = xf * _xf(Vector3(0, 0.05, 0), Vector3(c.rng.randf_range(-8, 8), 0, c.rng.randf_range(-8, 8)))
		var size := Vector3(1.1, 0.07, 0.8) if is_plate else Vector3(c.rng.randf_range(1.2, 1.9), 0.1, 0.12)
		var mat: StandardMaterial3D = c.hull if (is_plate or n % 2 == 0) else c.burnt
		if is_plate and ModelParts.attach("nave_chatarra_placa", body, Transform3D(Basis.from_scale(Vector3.ONE * c.k * 0.9), Vector3.ZERO)):
			pass
		elif is_plate:
			_scrap_mesh(body, Transform3D.IDENTITY, size * c.k, mat)
			_scrap_mesh(body, _xf(Vector3(0.35, 0.05, 0) * c.k, Vector3.ZERO), Vector3(0.25, 0.01, 0.8) * c.k, c.stripe)
		else:
			_scrap_mesh(body, Transform3D.IDENTITY, size * c.k, mat)
		if not is_plate and n % 3 == 1:
			# Viga doblada: un tramo más corto en ángulo.
			_scrap_mesh(body, _xf(Vector3(size.x * c.k * 0.5, 0.0, 0.35 * c.k), Vector3(0, 55, 0)), Vector3(0.9, 0.1, 0.12) * c.k, mat)
		var shape := BoxShape3D.new()
		shape.size = Vector3(maxf(size.x, 0.6), 0.3, maxf(size.z, 0.6)) * c.k
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position.y = 0.1
		body.add_child(col)
		c.crates.append(spot)
		# Lo ya desmontado no vuelve a salir (se genera igual para no mover el resto).
		if body.scrap_id in Game.salvaged:
			body.free()
			continue
		c.root.add_child(body)


## Grabadora de la tripulación junto al resto. Sin números al azar (no mueve
## nada de lo demás): prueba un anillo de sitios y se queda con el primero libre.
static func _recorder(c: Ctx, rank: int) -> void:
	var recorder := Recorder.new()
	recorder.number = SCRAPS.size() - rank
	var radius := minf(float(CLEAR[rank]) * c.k * 0.75, 6.0)
	var spot := Vector2(radius, 0.0)
	for step in 24:
		var candidate := Vector2.from_angle(step * TAU / 24.0 + 0.9) * radius
		var free := true
		for other: Vector2 in c.crates:
			if other.distance_to(candidate) < 2.2:
				free = false
		if free:
			spot = candidate
			break
	recorder.position = Vector3(spot.x, _ground(c, spot.x, spot.y), spot.y)
	recorder.rotation.y = 0.8
	c.root.add_child(recorder)
	c.crates.append(spot)


static func _scrap_mesh(body: Node3D, xf: Transform3D, size: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.transform = xf
	body.add_child(instance)


## Surco de arrastre detrás de la pieza, siguiendo el terreno (la nave vino
## de -X), con una mancha de quemado alrededor.
static func _furrow(c: Ctx, tail: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := c.rng.randf_range(10.0, 20.0)
	var steps := int(length / 1.2)
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var wob := c.rng.randf_range(0.0, TAU)
	for i in steps + 1:
		var t := float(i) / steps
		var x := -tail * c.k - length * (1.0 - t)
		var half := lerpf(0.5, 1.6, t) * (1.0 + 0.15 * sin(i * 1.3))
		var zc := sin(wob + i * 0.5) * 0.5 * (1.0 - t)
		var left := Vector3(x, _ground(c, x, zc - half) + LIFT, zc - half)
		var right := Vector3(x, _ground(c, x, zc + half) + LIFT, zc + half)
		if i > 0:
			var shade := c.rng.randf_range(0.8, 1.15)
			var color := Color(0.2, 0.14, 0.11) * shade
			color.a = 1.0
			_tri(st, prev_l, prev_r, left, color)
			_tri(st, prev_r, right, left, color)
		prev_l = left
		prev_r = right
	_stain_into(c, st, Vector3(0.0, 0, 0), 3.5 * c.k)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mesh.surface_set_material(0, mat)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.root.add_child(instance)


## Mancha oscura en el suelo, como malla aparte.
static func _stain(c: Ctx, at: Vector3, radius: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stain_into(c, st, at, radius)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mesh.surface_set_material(0, mat)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.root.add_child(instance)


static func _stain_into(c: Ctx, st: SurfaceTool, at: Vector3, radius: float) -> void:
	var segments := 10
	var middle := Vector3(at.x, _ground(c, at.x, at.z) + LIFT, at.z)
	var ring := []
	for n in segments:
		var a := n * TAU / segments
		var r := radius * c.rng.randf_range(0.65, 1.0)
		var x := at.x + cos(a) * r
		var z := at.z + sin(a) * r
		ring.append(Vector3(x, _ground(c, x, z) + LIFT, z))
	for n in segments:
		var shade := c.rng.randf_range(0.8, 1.1)
		_tri(st, middle, ring[n], ring[(n + 1) % segments], Color(0.15 * shade, 0.11 * shade, 0.09 * shade))


## Triángulo mirando hacia arriba, con su color.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, d: Vector3, color: Color) -> void:
	var normal := (d - a).cross(b - a).normalized()
	var pts := [a, b, d]
	if normal.y < 0.0:
		pts = [a, d, b]
		normal = -normal
	for v in pts:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(v)


# --- Ayudas ----------------------------------------------------------------

## Altura del suelo en (x, z) del resto, respecto al origen del resto.
static func _ground(c: Ctx, x: float, z: float) -> float:
	var g := c.pos + c.basis * Vector3(x, 0, z)
	return c.world.surface_height(g.x, g.z) - c.pos.y


## Transformación sobre el suelo en (x, z), girada "yaw" grados y metida
## "sink" metros, con el eje Y siguiendo la pendiente del terreno.
static func _on_ground(c: Ctx, x: float, z: float, yaw: float, sink: float) -> Transform3D:
	var xf := _on_ground_raw(c, x, z, yaw, sink)
	return Transform3D(xf.basis * Basis.from_scale(Vector3.ONE * c.k), xf.origin)


## Igual, pero sin el tamaño del resto.
static func _on_ground_raw(c: Ctx, x: float, z: float, yaw: float, sink: float) -> Transform3D:
	var hl := _ground(c, x - 2.0, z)
	var hr := _ground(c, x + 2.0, z)
	var hb := _ground(c, x, z - 2.0)
	var hf := _ground(c, x, z + 2.0)
	var up := Vector3((hl - hr) / 4.0, 1.0, (hb - hf) / 4.0).normalized()
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var fwd := turn * Vector3.RIGHT
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var basis := Basis(fwd, up, fwd.cross(up))
	return Transform3D(basis, Vector3(x, _ground(c, x, z) - sink, z))


static func _xf(pos: Vector3, degrees: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))), pos)


## Pone un modelo de models/ (con "_b" si le toca la segunda variante, según
## el id del resto: no gasta nada de rng). false si no existe y hay que
## dibujar la forma por código.
static func _model(c: Ctx, model: String, xf: Transform3D) -> bool:
	var variant := "_b" if c.id.hash() % 2 == 1 and ModelParts.has(model + "_b") else ""
	return ModelParts.add(c.models, model + variant, xf)


static func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


static func _mesh(c: Ctx, xf: Transform3D, mesh: Mesh, mat: StandardMaterial3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.transform = xf
	c.solid.add_child(part)
	c.parts.append(part)


static func _box(c: Ctx, xf: Transform3D, size: Vector3, mat: StandardMaterial3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(c, xf, mesh, mat)


static func _cyl(c: Ctx, xf: Transform3D, top: float, bottom: float, height: float, mat: StandardMaterial3D, segments: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	_mesh(c, xf, mesh, mat)


static func _sphere(radius: float, segments: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = 4
	return mesh


static func _collide_box(c: Ctx, xf: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size * xf.basis.get_scale().x
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = xf.orthonormalized()
	c.root.add_child(col)


## Cilindro de colisión tumbado a lo largo del eje X de "xf" (que ya apunta
## con el eje Y a lo largo del cilindro).
static func _cyl_collide(c: Ctx, xf: Transform3D, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius * xf.basis.get_scale().x
	shape.height = height * xf.basis.get_scale().x
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = xf.orthonormalized()
	c.root.add_child(col)


## Panel con malla y colisión.
static func _wall(c: Ctx, asm: Transform3D, pos: Vector3, degrees: Vector3, size: Vector3, visible := true) -> void:
	var xf := asm * _xf(pos, degrees)
	if visible:
		_box(c, xf, size, c.hull)
	_collide_box(c, xf, size)


## Contenedor de carga entero: caja con costillas y colisión.
static func _container(c: Ctx, xf: Transform3D, mat: StandardMaterial3D, model := "") -> void:
	if model == "" or not _model(c, model, xf):
		_box(c, xf, Vector3(3.0, 2.0, 2.0), mat)
		for x in [-1.0, 0.0, 1.0]:
			_box(c, xf * _xf(Vector3(x, 0, 0), Vector3.ZERO), Vector3(0.08, 2.06, 2.06), c.dark)
	_collide_box(c, xf, Vector3(3.0, 2.0, 2.0))


## Caja de suministros apoyada en el suelo, en la posición (x, z) de "at"
## (en el sistema del resto).
static func _crate(c: Ctx, id: String, at: Vector3) -> void:
	var crate := LootCrate.new()
	crate.id = id
	crate.position = Vector3(at.x, _ground(c, at.x, at.z), at.z)
	crate.rotation.y = 0.3
	c.root.add_child(crate)
	c.crates.append(Vector2(crate.position.x, crate.position.z))
