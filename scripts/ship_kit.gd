extends RefCounted
## Nave principal visitable: casco de paneles (cada lado del tubo es un panel
## con su colisión, así se pueden quitar los de la brecha) y un kit de salas
## de popa a proa: rampa caída, bodega sin techo bajo la brecha, mamparo con
## la puerta atascada, pasillo con la sala de máquinas y el laboratorio, y el
## puente con parabrisas y la bitácora.
##
## Todo se dibuja en el sistema de la nave ("cuerpo"): X a lo largo del tubo
## (la popa en +X, el morro en -X), Y perpendicular a él y Z a un lado. El
## cuerpo está inclinado TILT grados con el morro arriba; "frame" lo pasa al
## sistema del sitio. Cada sala es una malla fusionada (MeshMerge) y las luces
## y mallas de dentro van en la capa INTERIOR para no iluminar el terreno.

const LootCrate := preload("res://scripts/loot_crate.gd")
const MeshMerge := preload("res://scripts/mesh_merge.gd")
const Scrap := preload("res://scripts/scrap.gd")
const ShipLog := preload("res://scripts/ship_log.gd")
const ShipLight := preload("res://scripts/ship_light.gd")
const ModelParts := preload("res://scripts/model_parts.gd")

const R := 5.8 # radio del tubo (decágono)
const T := 0.25 # grosor de los paneles
const TILT := 4.5 # grados, morro arriba
const DECK := -3.409 # cubierta: es donde están los vértices a -36 grados
const GROUND := -4.916 # el suelo excavado, 0,6 m por encima del fondo (en el cuerpo)
const Y0 := 4.9312 # altura del eje sobre el suelo del centro (GROUND / cos TILT)
const TAN_TILT := 0.078702
# Dónde acaba cada cosa en X.
const STERN := 16.0
const NOSE_START := -16.0
const NOSE_FRONT := -18.5
const NOSE_R := 4.6
const CONSOLE_X := -17.2 # el panel de mandos, lo último que se pisa
const BREACH_X0 := 8.0
const BREACH_X1 := 12.0
const RAMP_END := 20.1
const DOOR_B := 5.0 # mamparo con la puerta atascada
const DOOR_A := -5.0 # mamparo abierto del puente
const CEILING := DECK + 3.0
# Huella que allana el terreno (X local del sitio) y media anchura.
const FOOT_X0 := -26.0
const FOOT_X1 := 24.0
const FOOT_HALF := 6.5
# Capa visual de los interiores (la 2) y alcance con el que se dibujan.
const INTERIOR_LAYER := 3 # capas 1 y 2: el terreno solo está en la 1
const LIGHT_MASK := 2
const INTERIOR_RANGE := 60.0


class Ctx:
	var world: Node3D
	var pos: Vector3
	var root: StaticBody3D
	var frame: Transform3D
	var rng: RandomNumberGenerator
	var id := ""
	var trozo := ""
	var rooms := {} # nombre -> {"node": Node3D, "parts": Array, "models": Dictionary}
	var models := {} # piezas de models/*.glb de la sala actual (ModelParts)
	var room: Node3D
	var parts: Array
	var hull: StandardMaterial3D
	var hull2: StandardMaterial3D # a dos caras, para las tapas
	var inner: StandardMaterial3D
	var floor_mat: StandardMaterial3D
	var burnt: StandardMaterial3D
	var stripe: StandardMaterial3D
	var dark: StandardMaterial3D
	var sand: StandardMaterial3D
	var seat: StandardMaterial3D
	var screen: StandardMaterial3D
	var reactor: StandardMaterial3D
	var lamp: StandardMaterial3D
	var glass: StandardMaterial3D
	var beam: StandardMaterial3D


## Pata y pie del tren de aterrizaje bajo "top" (sistema del casco): la pata se
## estira hasta el suelo del terreno (que aquí ya está excavado y con su
## berma). No pone nada si el suelo queda demasiado cerca o demasiado lejos.
static func _landing_gear(c: Ctx, top: Vector3) -> void:
	var root_top := c.frame * top
	var spot := c.pos + Basis(Vector3.UP, c.root.rotation.y) * root_top
	var ground: float = c.world.surface_height(spot.x, spot.z) - c.pos.y
	var length: float = root_top.y - ground
	if length < 0.5 or length > 8.0:
		return
	_model_root(c, "nave_tren_pata", Transform3D(Basis.from_scale(Vector3(1.0, length, 1.0)), root_top))
	_model_root(c, "nave_tren_pie", Transform3D(Basis.IDENTITY, Vector3(root_top.x, ground, root_top.z)))


## Cabe en un fotograma cada parte: begin (casco), middle (rampa, bodega y
## pasillo) y finish (máquinas, laboratorio y puente). El orden de lo que se
## saca de "rng" es el mismo que si fuera una sola función.
static func build(world: Node3D, pos: Vector3, rot: float, center: Vector3, id: String, rng: RandomNumberGenerator) -> Node3D:
	var c := begin(world, pos, rot, center, id, rng)
	middle(c)
	return finish(c)


## Altura del suelo excavado bajo la nave (respecto a la del centro del sitio)
## en la X local "lx".
static func ground_rel(lx: float) -> float:
	return (Y0 + GROUND / cos(deg_to_rad(TILT))) - lx * TAN_TILT


## true si "local" (en el sistema del sitio) está dentro del casco.
static func inside(local: Vector3) -> bool:
	var body := Basis(Vector3.BACK, deg_to_rad(TILT)) * (local - Vector3(0.0, Y0, 0.0))
	return body.x > NOSE_FRONT and body.x < STERN + 0.3 and absf(body.z) < 5.6 and body.y > -5.6 and body.y < 5.0


# --- Primera parte: el casco ---------------------------------------------

static func begin(world: Node3D, pos: Vector3, rot: float, center: Vector3, id: String, rng: RandomNumberGenerator) -> Ctx:
	var c := Ctx.new()
	c.world = world
	c.pos = pos
	c.rng = rng
	c.id = id
	c.trozo = id.trim_prefix("nave_")
	c.root = StaticBody3D.new()
	c.root.position = pos - center
	c.root.rotation.y = rot
	c.frame = Transform3D(Basis(Vector3.BACK, deg_to_rad(-TILT)), Vector3(0.0, Y0, 0.0))
	_materials(c)
	_use(c, "casco")
	# Cuatro tramos de 8 m con diez paneles; en la brecha falta el de arriba.
	for x0 in [-16.0, -8.0, 0.0, 8.0]:
		for k in 10:
			var start: float = x0
			if k == 2 and x0 == BREACH_X0:
				start = BREACH_X1
			var mat := c.burnt if (x0 == 8.0 and k in [3, 4]) or (x0 == -16.0 and k in [5, 6, 7]) else c.hull
			_hull_panel(c, k, start, x0 + 8.0, mat)
	# Morro: un tronco de cono hueco con el parabrisas delante y una antena.
	var nose := CylinderMesh.new()
	nose.top_radius = NOSE_R
	nose.bottom_radius = R
	nose.height = NOSE_START - NOSE_FRONT
	nose.radial_segments = 10
	nose.rings = 1
	nose.cap_top = false
	nose.cap_bottom = false
	var nose_xf := _xf(Vector3((NOSE_START + NOSE_FRONT) / 2.0, 0, 0), Vector3(0, 0, 90))
	_mesh(c, nose_xf, nose, c.hull)
	_collide_mesh(c, nose_xf, nose)
	var deca := _decagon(NOSE_R)
	var sill := DECK + 1.1
	var lower: PackedVector2Array = Geometry2D.intersect_polygons(deca, PackedVector2Array([Vector2(-9, -9), Vector2(9, -9), Vector2(9, sill), Vector2(-9, sill)]))[0]
	_prism(c, lower, NOSE_FRONT - 0.2, NOSE_FRONT, c.burnt)
	var upper: PackedVector2Array = Geometry2D.intersect_polygons(deca, PackedVector2Array([Vector2(-9, sill), Vector2(9, sill), Vector2(9, 9), Vector2(-9, 9)]))[0]
	_flat(c, upper, NOSE_FRONT - 0.1, c.glass)
	_cyl(c, _xf(Vector3(-21.3, 4.55, 0), Vector3(0, 0, 90)), 0.04, 0.14, 5.8, c.dark, 6)
	# Tapa de popa con el hueco de la rampa (4 m de ancho, 3,5 de alto) y,
	# debajo de la cubierta, el resto de la tapa.
	_prism(c, _notched(2.0, DECK + 3.5), STERN - 0.35, STERN, c.hull2)
	var under := PackedVector2Array([_ring(6, R), _ring(7, R), _ring(8, R), _ring(9, R)])
	_prism(c, under, STERN - 0.35, STERN, c.hull2)
	# Tres franjas naranjas (aros vacíos), las alas y la aleta.
	for x in [-7.5, 0.5, 13.0]:
		_cyl(c, _xf(Vector3(x, 0, 0), Vector3(0, 0, 90)), 6.05, 6.05, 1.4, c.stripe, 10, false)
	var wing_a := _xf(Vector3(6.0, -2.0, 10.0), Vector3(0, 14, -10))
	if not _model(c, "nave_ala_a", wing_a):
		_box(c, wing_a, Vector3(9.0, 0.5, 16.0), c.hull)
	_collide_box(c, wing_a, Vector3(9.0, 0.5, 16.0))
	var wing_b := _xf(Vector3(7.0, -2.0, -9.0), Vector3(0, -20, 12))
	if not _model(c, "nave_ala_b", wing_b):
		_box(c, wing_b, Vector3(7.0, 0.5, 8.0), c.burnt)
	_collide_box(c, wing_b, Vector3(7.0, 0.5, 8.0))
	# Motores sobre las alas, trenes de aterrizaje debajo y la antena del techo.
	_model(c, "nave_motor", wing_a * _xf(Vector3(0.5, 1.55, 4.5), Vector3.ZERO))
	_model(c, "nave_motor", wing_b * _xf(Vector3(0.3, 1.55, -1.5), Vector3(0, 8, 0)))
	_landing_gear(c, wing_a * Vector3(0.0, -0.25, 5.0))
	_landing_gear(c, wing_b * Vector3(0.0, -0.25, -2.0))
	_model(c, "nave_antena_techo", _xf(Vector3(-10.0, 5.62, 0.0), Vector3.ZERO))
	_box(c, _xf(Vector3(15.5, 7.0, 0), Vector3(0, 0, 18)), Vector3(6.0, 7.0, 0.5), c.burnt)
	# Dientes de chapa doblados hacia dentro en el borde de la brecha.
	for z in [-1.2, 0.0, 1.2]:
		_box(c, _xf(Vector3(BREACH_X0 + 0.4, 5.3, z), Vector3(0, 0, -32)), Vector3(0.9, 0.07, 0.55), c.burnt)
		_box(c, _xf(Vector3(BREACH_X1 - 0.4, 5.3, z), Vector3(0, 0, 32)), Vector3(0.9, 0.07, 0.55), c.burnt)
	_merge(c, "casco", false)
	return c


# --- Segunda parte: rampa, bodega y pasillo -------------------------------

static func middle(c: Ctx) -> void:
	_ramp(c)
	_cargo_hold(c)
	_corridor(c)


## Compuerta caída desde la cubierta hasta el suelo, con arena que ha entrado.
static func _ramp(c: Ctx) -> void:
	_use(c, "rampa")
	var run := RAMP_END - STERN
	var rise := DECK - GROUND
	var angle := rad_to_deg(atan2(rise, run))
	var length := Vector2(run, rise).length()
	var mid := Vector3((STERN + RAMP_END) / 2.0, (DECK + GROUND) / 2.0, 0.0)
	# La cara de arriba pasa por los dos extremos: se baja medio grosor.
	var up := Vector3(sin(deg_to_rad(angle)), cos(deg_to_rad(angle)), 0.0)
	var xf := _xf(mid - up * 0.1, Vector3(0, 0, -angle))
	_box(c, xf, Vector3(length, 0.2, 4.0), c.floor_mat)
	_collide_box(c, xf, Vector3(length, 0.3, 4.0))
	# Barandas bajas de chapa doblada a los lados.
	for z in [-2.05, 2.05]:
		_box(c, _xf(mid + Vector3(0, 0.3, z), Vector3(0, 0, -angle)), Vector3(length, 0.5, 0.1), c.burnt)
	for spot in [Vector3(17.2, DECK + 0.05, 0.9), Vector3(18.6, DECK - 0.55, -0.7), Vector3(19.8, GROUND + 0.1, 0.4)]:
		_mesh(c, Transform3D(Basis.from_scale(Vector3(0.9, 0.12, 1.1)), spot), _sphere(1.0, 6), c.sand)
	_merge(c, "rampa", false)


static func _cargo_hold(c: Ctx) -> void:
	_use(c, "bodega")
	_floor(c, DOOR_B, STERN, 9.3)
	_bulkhead(c, DOOR_B, 0.5, DECK + 2.5)
	# La hoja de la puerta, atascada a medio abrir.
	var leaf := _xf(Vector3(DOOR_B + 0.1, DECK + 1.3, 1.25), Vector3(0, 6, 3))
	_box(c, leaf, Vector3(0.14, 2.6, 1.5), c.hull)
	_collide_box(c, leaf, Vector3(0.14, 2.6, 1.5))
	# Contenedores volcados, estanterías caídas y una duna de arena.
	_container(c, _xf(Vector3(12.8, DECK + 1.0, -3.2), Vector3(0, 20, 0)))
	_container(c, _xf(Vector3(13.4, DECK + 1.0, 3.0), Vector3(0, -12, 0)))
	_container(c, _xf(Vector3(7.6, DECK + 1.0, -3.3), Vector3(0, 8, 90)))
	for shelf in [[Vector3(6.4, DECK + 0.35, 3.4), Vector3(0, 12, 24)], [Vector3(8.8, DECK + 0.2, 3.8), Vector3(0, -30, 8)]]:
		var xf := _xf(shelf[0], shelf[1])
		if not _model(c, "nave_estanteria", xf):
			_box(c, xf, Vector3(2.6, 0.08, 0.7), c.burnt)
			_box(c, xf * _xf(Vector3(-1.2, 0.5, 0), Vector3.ZERO), Vector3(0.08, 1.0, 0.7), c.burnt)
			_box(c, xf * _xf(Vector3(1.2, 0.5, 0), Vector3.ZERO), Vector3(0.08, 1.0, 0.7), c.burnt)
		_collide_box(c, xf, Vector3(2.6, 0.5, 0.7))
	_mesh(c, Transform3D(Basis.from_scale(Vector3(3.2, 0.5, 3.0)), Vector3(15.2, DECK, -0.3)), _sphere(1.0, 8), c.sand)
	# Luz de emergencia roja (y su lámpara) y el haz de sol de la brecha.
	_box(c, _xf(Vector3(13.0, DECK + 3.4, 5.0), Vector3.ZERO), Vector3(0.4, 0.2, 0.3), c.lamp)
	_light(c, "omni", Vector3(13.0, DECK + 3.0, 4.2), Color(1.0, 0.22, 0.15), 1.6, 11.0)
	var spot := _light(c, "spot", Vector3(10.0, 5.2, 0.0), Color(1.0, 0.86, 0.6), 6.0, 13.0) as SpotLight3D
	spot.transform = c.frame * _xf(Vector3(10.0, 5.2, 0.0), Vector3(-90, 0, 0))
	spot.spot_angle = 22.0
	var column := CylinderMesh.new()
	column.top_radius = 1.7
	column.bottom_radius = 1.3
	column.height = 5.2 - DECK
	column.radial_segments = 8
	column.cap_top = false
	column.cap_bottom = false
	var column_part := MeshInstance3D.new()
	column_part.mesh = column
	column_part.material_override = c.beam
	column_part.transform = c.frame * _xf(Vector3(10.0, (5.2 + DECK) / 2.0, 0.0), Vector3.ZERO)
	column_part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.room.add_child(column_part)
	_crate(c, 0, 15.0, -3.8)
	_crate(c, 1, 10.0, 1.7)
	_scrap(c, 0, Vector2(6.6, 2.3), true)
	_merge(c, "bodega")


## Pasillo con paredes de chapa, una puerta abierta a cada sala lateral y el
## techo a 3 m. El mamparo del puente tiene la puerta abierta del todo.
static func _corridor(c: Ctx) -> void:
	_use(c, "pasillo")
	_floor(c, DOOR_A, DOOR_B, 9.3)
	_box(c, _xf(Vector3(0.0, CEILING + 0.1, 0.0), Vector3.ZERO), Vector3(10.0, 0.2, 11.4), c.inner)
	_bulkhead(c, DOOR_A, 1.1, DECK + 2.4)
	for z in [-1.1, 1.1]:
		for range_x in [[-5.0, -0.9], [0.9, 5.0]]:
			var x0: float = range_x[0]
			var x1: float = range_x[1]
			_wall(c, Vector3((x0 + x1) / 2.0, (DECK + CEILING) / 2.0, z), Vector3.ZERO, Vector3(x1 - x0, CEILING - DECK, 0.12), c.inner)
		# Paneles abiertos con los cables fuera.
		_box(c, _xf(Vector3(-3.0, DECK + 1.3, z * 0.94), Vector3(0, 0, 0)), Vector3(0.9, 1.2, 0.08), c.dark)
		_box(c, _xf(Vector3(3.4, DECK + 1.1, z * 0.94), Vector3(0, 0, 0)), Vector3(0.7, 0.9, 0.08), c.dark)
	for n in 6:
		var x := -4.0 + n * 1.6 + c.rng.randf_range(-0.3, 0.3)
		var z := c.rng.randf_range(-0.7, 0.7)
		_box(c, _xf(Vector3(x, CEILING - 0.65, z), Vector3(c.rng.randf_range(-10, 10), 0, c.rng.randf_range(-10, 10))), Vector3(0.05, 1.3, 0.05), c.dark)
	_light(c, "flicker", Vector3(0.0, CEILING - 0.3, 0.0), Color(0.95, 0.97, 1.0), 1.5, 9.0)
	_merge(c, "pasillo")


# --- Tercera parte: máquinas, laboratorio y puente ------------------------

static func finish(c: Ctx) -> Node3D:
	_engine_room(c)
	_laboratory(c)
	_bridge(c)
	return c.root


static func _engine_room(c: Ctx) -> void:
	_use(c, "maquinas")
	var z := 3.0
	var base := DECK + 1.3
	if not _model(c, "nave_reactor", _xf(Vector3(-1.2, base, z), Vector3.ZERO)):
		_cyl(c, _xf(Vector3(-1.2, base, z), Vector3.ZERO), 0.95, 1.05, 2.6, c.reactor, 10)
		_cyl(c, _xf(Vector3(-1.2, base, z), Vector3.ZERO), 1.12, 1.12, 0.25, c.dark, 10)
		_cyl(c, _xf(Vector3(-1.2, base + 1.7, z), Vector3.ZERO), 0.2, 0.2, 1.2, c.dark, 6)
	_collide_cyl(c, _xf(Vector3(-1.2, base, z), Vector3.ZERO), 1.1, 2.6)
	# Tuberías a lo largo de la pared, un depósito y cajas de control.
	if not _model(c, "nave_tuberias", _xf(Vector3(0.0, DECK, 4.45), Vector3.ZERO)):
		_cyl(c, _xf(Vector3(0.0, DECK + 2.5, 4.35), Vector3(0, 0, 90)), 0.16, 0.16, 9.6, c.burnt, 6)
		_cyl(c, _xf(Vector3(0.0, DECK + 1.6, 4.45), Vector3(0, 0, 90)), 0.1, 0.1, 9.6, c.dark, 6)
	if not _model(c, "nave_deposito", _xf(Vector3(1.9, DECK + 0.8, 2.0), Vector3.ZERO)):
		_cyl(c, _xf(Vector3(1.9, DECK + 0.8, 2.0), Vector3.ZERO), 0.65, 0.65, 1.6, c.hull, 8)
	_collide_cyl(c, _xf(Vector3(1.9, DECK + 0.8, 2.0), Vector3.ZERO), 0.65, 1.6)
	for x in [-4.2, 4.2]:
		var cabinet := _model(c, "nave_caja_control", _xf(Vector3(x, DECK, 4.3), Vector3.ZERO))
		_wall(c, Vector3(x, DECK + 0.6, 4.3), Vector3.ZERO, Vector3(1.0, 1.2, 0.7), c.dark, not cabinet)
		if not cabinet:
			_box(c, _xf(Vector3(x, DECK + 0.9, 3.93), Vector3(-15, 0, 0)), Vector3(0.7, 0.4, 0.05), c.screen)
	_light(c, "reactor", Vector3(-1.2, DECK + 2.3, 3.0), Color(0.3, 0.55, 1.0), 1.3, 8.0)
	_crate(c, 2, 3.5, 3.6)
	_merge(c, "maquinas")


static func _laboratory(c: Ctx) -> void:
	_use(c, "laboratorio")
	for x in [-3.2, 1.8]:
		var top := _xf(Vector3(x, DECK + 0.9, -2.0), Vector3.ZERO)
		var table := _model(c, "nave_mesa_a" if x < 0.0 else "nave_mesa_b", _xf(Vector3(x, DECK, -2.0), Vector3.ZERO))
		if not table:
			_box(c, top, Vector3(2.2, 0.1, 0.9), c.inner)
			for leg in [Vector3(-1.0, 0, -0.35), Vector3(1.0, 0, -0.35), Vector3(-1.0, 0, 0.35), Vector3(1.0, 0, 0.35)]:
				_box(c, _xf(Vector3(x, DECK + 0.45, -2.0) + leg, Vector3.ZERO), Vector3(0.08, 0.9, 0.08), c.dark)
			# Instrumentos sobre las mesas.
			if x < 0.0:
				_box(c, _xf(Vector3(-3.6, DECK + 1.15, -2.0), Vector3(0, 20, 0)), Vector3(0.5, 0.4, 0.4), c.dark)
			else:
				_box(c, _xf(Vector3(2.3, DECK + 1.2, -2.1), Vector3(0, -15, 0)), Vector3(0.4, 0.5, 0.3), c.screen)
		_collide_box(c, top * _xf(Vector3(0, -0.45, 0), Vector3.ZERO), Vector3(2.2, 0.95, 0.9))
	# Vitrina con los cristales rotos y tubos con plantas secas.
	var cabinet := _model(c, "nave_vitrina", _xf(Vector3(3.9, DECK, -4.3), Vector3(0, 180, 0)))
	_wall(c, Vector3(3.9, DECK + 1.0, -4.3), Vector3.ZERO, Vector3(1.4, 2.0, 0.5), c.dark, not cabinet)
	_transparent_box(c, _xf(Vector3(3.9, DECK + 1.1, -3.98), Vector3(8, 0, 6)), Vector3(1.2, 1.6, 0.04))
	_transparent_box(c, _xf(Vector3(3.2, DECK + 0.25, -3.5), Vector3(0, 30, 70)), Vector3(0.5, 0.3, 0.04))
	var plant := StandardMaterial3D.new()
	plant.albedo_color = Color(0.33, 0.26, 0.1)
	plant.roughness = 1.0
	for n in 3:
		var at := Vector3(-4.3, DECK + 0.85, -2.9 - n * 0.55)
		var tube := CylinderMesh.new()
		tube.top_radius = 0.24
		tube.bottom_radius = 0.24
		tube.height = 1.6
		tube.radial_segments = 8
		var part := MeshInstance3D.new()
		part.mesh = tube
		part.material_override = c.glass
		part.transform = c.frame * _xf(at, Vector3.ZERO)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.room.add_child(part)
		_box(c, _xf(at + Vector3(0, -0.2, 0), Vector3(0, 0, 8 * (n - 1))), Vector3(0.06, 1.0, 0.06), plant)
		_collide_cyl(c, _xf(at, Vector3.ZERO), 0.25, 1.6)
	_light(c, "omni", Vector3(0.0, CEILING - 0.3, -3.0), Color(0.75, 0.85, 1.0), 1.0, 7.0)
	_crate(c, 3, -0.5, -4.0)
	_merge(c, "laboratorio")


static func _bridge(c: Ctx) -> void:
	_use(c, "puente")
	_floor(c, CONSOLE_X, DOOR_A, 9.3)
	# Panel de mandos delante, con pantallas inclinadas que brillan poco.
	var panel := _model(c, "nave_panel_mandos", _xf(Vector3(CONSOLE_X + 0.5, DECK, 0.0), Vector3.ZERO))
	_wall(c, Vector3(CONSOLE_X + 0.5, DECK + 0.55, 0.0), Vector3.ZERO, Vector3(1.0, 1.1, 9.8), c.dark, not panel)
	if not panel:
		for z in [-3.0, 0.0, 3.0]:
			_box(c, _xf(Vector3(CONSOLE_X + 0.55, DECK + 1.3, z), Vector3(0, 0, 25)), Vector3(0.08, 0.7, 2.2), c.screen)
	# Tres asientos mirando al parabrisas.
	for z in [-2.6, 0.0, 2.6]:
		var seat := _xf(Vector3(-13.6, DECK + 0.4, z), Vector3(0, c.rng.randf_range(-8, 8), 0))
		if not _model(c, "nave_asiento", seat):
			_box(c, seat, Vector3(0.8, 0.5, 0.8), c.seat)
			_box(c, seat * _xf(Vector3(0.4, 0.55, 0), Vector3(0, 0, 8)), Vector3(0.12, 1.0, 0.8), c.seat)
		_collide_box(c, seat * _xf(Vector3(0.1, 0.4, 0), Vector3.ZERO), Vector3(1.0, 1.4, 0.8))
	# Consolas de pared y la bitácora, que se lee con E.
	var wall_console := _model(c, "nave_consola_pared", _xf(Vector3(-9.5, DECK, -4.3), Vector3.ZERO))
	_wall(c, Vector3(-9.5, DECK + 0.5, -4.3), Vector3.ZERO, Vector3(3.2, 1.0, 0.7), c.dark, not wall_console)
	if not wall_console:
		_box(c, _xf(Vector3(-9.5, DECK + 1.1, -4.1), Vector3(-40, 0, 0)), Vector3(2.6, 0.04, 0.5), c.screen)
	_log_console(c, Vector3(-13.2, DECK, 4.1))
	_crate(c, 4, -6.9, 3.9)
	_crate(c, 5, -15.3, -3.9)
	_scrap(c, 1, Vector2(-8.8, 3.7), false)
	_scrap(c, 2, Vector2(-11.7, -3.6), false)
	_light(c, "omni", Vector3(-12.5, CEILING + 0.6, 0.0), Color(0.45, 0.65, 1.0), 1.3, 11.0)
	_merge(c, "puente")


## La consola de la bitácora: un cuerpo aparte con su colisión, que se usa con E.
static func _log_console(c: Ctx, at: Vector3) -> void:
	var body := ShipLog.new()
	body.transform = c.frame * Transform3D(Basis(Vector3.UP, 0.0), at)
	var parts_by_code := []
	if not ModelParts.attach("nave_bitacora", body, Transform3D.IDENTITY, INTERIOR_LAYER, INTERIOR_RANGE):
		var base := BoxMesh.new()
		base.size = Vector3(1.4, 1.0, 0.7)
		var base_part := MeshInstance3D.new()
		base_part.mesh = base
		base_part.material_override = c.dark
		base_part.position = Vector3(0, 0.5, 0)
		body.add_child(base_part)
		var amber := StandardMaterial3D.new()
		amber.albedo_color = Color(0.4, 0.25, 0.05)
		amber.emission_enabled = true
		amber.emission = Color(1.0, 0.65, 0.15)
		amber.emission_energy_multiplier = 0.9
		var screen := BoxMesh.new()
		screen.size = Vector3(1.2, 0.04, 0.5)
		var screen_part := MeshInstance3D.new()
		screen_part.mesh = screen
		screen_part.material_override = amber
		screen_part.position = Vector3(0, 1.08, -0.1)
		screen_part.rotation_degrees.x = 40.0
		body.add_child(screen_part)
		parts_by_code = [base_part, screen_part]
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 1.1, 0.7)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0, 0.55, 0)
	body.add_child(col)
	for part: MeshInstance3D in parts_by_code:
		part.layers = INTERIOR_LAYER
		part.visibility_range_end = INTERIOR_RANGE
	c.root.add_child(body)


# --- Luces, cajas y chatarra ---------------------------------------------

## Luz sin sombras que solo ilumina la capa de dentro (no el terreno).
static func _light(c: Ctx, kind: String, at: Vector3, color: Color, energy: float, range_m: float) -> Light3D:
	var light: Light3D
	if kind == "spot":
		var spot := SpotLight3D.new()
		spot.spot_range = range_m
		light = spot
	else:
		var omni: OmniLight3D = OmniLight3D.new() if kind == "omni" else ShipLight.new()
		omni.omni_range = range_m
		if kind != "omni":
			omni.set("mode", kind)
		light = omni
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = false
	light.light_cull_mask = LIGHT_MASK
	light.transform = c.frame * _xf(at, Vector3.ZERO)
	c.root.add_child(light)
	return light


## Caja de suministros apoyada en la cubierta (x, z del cuerpo).
static func _crate(c: Ctx, n: int, x: float, z: float) -> void:
	var crate := LootCrate.new()
	crate.id = "%s_%d" % [c.id, n]
	crate.transform = c.frame * Transform3D(Basis(Vector3.UP, 0.4 + n), Vector3(x, DECK, z))
	c.root.add_child(crate)
	# Las cajas se construyen al entrar en el árbol: la capa se pone después.
	crate.ready.connect(func() -> void: _layer_all(crate), CONNECT_ONE_SHOT)


static func _layer_all(node: Node) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).layers = INTERIOR_LAYER
		(child as MeshInstance3D).visibility_range_end = INTERIOR_RANGE


## Pieza de chatarra desmontable: la placa de casco (hierro y placa) o una
## consola rota (1 hierro). Una vez desmontada no vuelve a salir.
static func _scrap(c: Ctx, n: int, at: Vector2, plate: bool) -> void:
	var body := Scrap.new()
	body.scrap_id = "chatarra_%s_%d" % [c.trozo, n]
	body.label = "Placa de casco" if plate else "Consola rota"
	body.reward = {"placa": 1} if plate else {"hierro": 1}
	body.set_meta("scrap", body.scrap_id)
	if body.scrap_id in Game.salvaged:
		body.free()
		return
	body.transform = c.frame * Transform3D(Basis.from_euler(Vector3(0.05, c.rng.randf_range(0.0, TAU), 0.04)), Vector3(at.x, DECK + 0.05, at.y))
	var dark := c.dark
	if not ModelParts.attach("nave_chatarra_placa" if plate else "nave_chatarra_consola", body, Transform3D.IDENTITY, INTERIOR_LAYER, INTERIOR_RANGE):
		var parts := []
		if plate:
			parts = [[Vector3(0, 0.04, 0), Vector3(1.3, 0.08, 0.9), c.hull], [Vector3(0.35, 0.09, 0), Vector3(0.28, 0.02, 0.9), c.stripe]]
		else:
			parts = [[Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.5), dark], [Vector3(0.05, 0.62, -0.1), Vector3(0.7, 0.04, 0.35), c.screen]]
		for entry in parts:
			var mesh := BoxMesh.new()
			mesh.size = entry[1]
			var part := MeshInstance3D.new()
			part.mesh = mesh
			part.material_override = entry[2]
			part.position = entry[0]
			part.layers = INTERIOR_LAYER
			part.visibility_range_end = INTERIOR_RANGE
			body.add_child(part)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 0.6, 0.8) if not plate else Vector3(1.3, 0.3, 0.9)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.15
	body.add_child(col)
	c.root.add_child(body)


# --- Piezas ----------------------------------------------------------------

static func _materials(c: Ctx) -> void:
	c.hull = _material(Color(0.72, 0.74, 0.77), 0.4, 0.6)
	c.hull2 = _material(Color(0.72, 0.74, 0.77), 0.4, 0.6)
	c.hull2.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.inner = _material(Color(0.36, 0.38, 0.42), 0.3, 0.8)
	c.floor_mat = _material(Color(0.17, 0.18, 0.2), 0.3, 0.9)
	c.burnt = _material(Color(0.18, 0.18, 0.2), 0.2, 0.6)
	c.stripe = _material(Color(0.95, 0.55, 0.15), 0.1, 0.6)
	c.dark = _material(Color(0.07, 0.07, 0.08), 0.1, 0.9)
	c.sand = _material(Color(0.62, 0.5, 0.36), 0.0, 1.0)
	c.seat = _material(Color(0.3, 0.12, 0.1), 0.0, 0.9)
	c.screen = _material(Color(0.05, 0.12, 0.2), 0.0, 0.5)
	c.screen.emission_enabled = true
	c.screen.emission = Color(0.25, 0.6, 1.0)
	c.screen.emission_energy_multiplier = 0.55
	c.reactor = _material(Color(0.1, 0.16, 0.24), 0.3, 0.5)
	c.reactor.emission_enabled = true
	c.reactor.emission = Color(0.2, 0.5, 1.0)
	c.reactor.emission_energy_multiplier = 0.6
	c.lamp = _material(Color(0.4, 0.05, 0.05), 0.0, 0.5)
	c.lamp.emission_enabled = true
	c.lamp.emission = Color(1.0, 0.15, 0.1)
	c.lamp.emission_energy_multiplier = 1.4
	c.glass = StandardMaterial3D.new()
	c.glass.albedo_color = Color(0.5, 0.75, 1.0, 0.14)
	c.glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.glass.roughness = 0.1
	c.glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.beam = StandardMaterial3D.new()
	c.beam.albedo_color = Color(1.0, 0.85, 0.55, 0.07)
	c.beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	c.beam.cull_mode = BaseMaterial3D.CULL_DISABLED


static func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


## Empieza una sala: su nodo y su lista de piezas para fusionar.
static func _use(c: Ctx, name: String) -> void:
	var node := Node3D.new()
	node.name = name
	c.root.add_child(node)
	c.rooms[name] = {"node": node, "parts": [], "models": {}}
	c.room = node
	c.parts = c.rooms[name]["parts"]
	c.models = c.rooms[name]["models"]


## Fusiona la sala en pocas mallas y pone sus capas y alcance.
static func _merge(c: Ctx, name: String, only_near := true) -> void:
	var node: Node3D = c.rooms[name]["node"]
	MeshMerge.merge(node, c.rooms[name]["parts"])
	ModelParts.flush(c.rooms[name]["models"], node)
	for child in node.get_children():
		if child is MeshInstance3D:
			child.layers = INTERIOR_LAYER
			if only_near:
				child.visibility_range_end = INTERIOR_RANGE


## Pone un modelo de models/ en la sala actual (xf en el sistema del casco).
## false si no existe y hay que dibujar la forma por código.
static func _model(c: Ctx, model: String, xf: Transform3D) -> bool:
	return ModelParts.add(c.models, model, c.frame * xf)


## Igual que _model, pero con xf ya en el sistema del sitio (sin el casco inclinado).
static func _model_root(c: Ctx, model: String, xf: Transform3D) -> bool:
	return ModelParts.add(c.models, model, xf)


static func _xf(pos: Vector3, degrees: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))), pos)


## Punto k del decágono (z, y), k de 0 a 9 en pasos de 36 grados desde +Z.
static func _ring(k: int, radius: float) -> Vector2:
	var a := deg_to_rad(36.0 * k)
	return Vector2(cos(a), sin(a)) * radius


static func _decagon(radius: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for k in 10:
		poly.append(_ring(k, radius))
	return poly


## Decágono del tubo con el hueco de la rampa por encima de la cubierta:
## "half" es la media anchura y "top" la altura (en el cuerpo).
static func _notched(half: float, top: float) -> PackedVector2Array:
	var poly := PackedVector2Array([_ring(9, R)])
	for k in range(0, 7):
		poly.append(_ring(k, R))
	poly.append_array(PackedVector2Array([Vector2(-half, DECK), Vector2(-half, top), Vector2(half, top), Vector2(half, DECK)]))
	return poly


## Panel del casco entre los vértices k y k+1, de x0 a x1: malla y colisión.
static func _hull_panel(c: Ctx, k: int, x0: float, x1: float, mat: StandardMaterial3D) -> void:
	var v0 := _ring(k, R)
	var v1 := _ring(k + 1, R)
	var mid := (v0 + v1) * 0.5
	var center := mid - mid.normalized() * T * 0.5
	var d := v1 - v0
	var xf := Transform3D(Basis(Vector3.RIGHT, atan2(-d.y, d.x)), Vector3((x0 + x1) * 0.5, center.y, center.x))
	var size := Vector3(x1 - x0, T, d.length() + 0.06)
	_box(c, xf, size, mat)
	_collide_box(c, xf, size)


## Mamparo de lado a lado con un hueco de "half" de media anchura hasta la
## altura "top". Va en el nodo de la sala actual.
static func _bulkhead(c: Ctx, x: float, half: float, top: float) -> void:
	_prism(c, _notched(half, top), x - 0.15, x + 0.15, c.hull2)


## Prisma de un polígono (z, y) entre x0 y x1, con colisión convexa.
static func _prism(c: Ctx, poly: PackedVector2Array, x0: float, x1: float, mat: StandardMaterial3D) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	if tris.is_empty():
		push_warning("ship_kit: polígono sin triangular")
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [[x0, Vector3.LEFT], [x1, Vector3.RIGHT]]:
		for i in range(0, tris.size(), 3):
			var p0: Vector2 = poly[tris[i]]
			var p1: Vector2 = poly[tris[i + 1]]
			var p2: Vector2 = poly[tris[i + 2]]
			_tri(st, Vector3(face[0], p0.y, p0.x), Vector3(face[0], p1.y, p1.x), Vector3(face[0], p2.y, p2.x), face[1])
	var clockwise := Geometry2D.is_polygon_clockwise(poly)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var edge := b - a
		var out := Vector2(-edge.y, edge.x) if clockwise else Vector2(edge.y, -edge.x)
		out = out.normalized()
		var normal := Vector3(0, out.y, out.x)
		var a0 := Vector3(x0, a.y, a.x)
		var b0 := Vector3(x0, b.y, b.x)
		var a1 := Vector3(x1, a.y, a.x)
		var b1 := Vector3(x1, b.y, b.x)
		_tri(st, a0, b0, a1, normal)
		_tri(st, b0, b1, a1, normal)
	var part := MeshInstance3D.new()
	part.mesh = st.commit()
	part.material_override = mat
	part.transform = c.frame
	c.room.add_child(part)
	var pieces := Geometry2D.decompose_polygon_in_convex(poly)
	if pieces.is_empty():
		pieces = [poly]
	for piece: PackedVector2Array in pieces:
		var points := PackedVector3Array()
		for p in piece:
			points.append(Vector3(x0, p.y, p.x))
			points.append(Vector3(x1, p.y, p.x))
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		var col := CollisionShape3D.new()
		col.shape = shape
		col.transform = c.frame
		c.root.add_child(col)


## Triángulo con su normal, con el orden de vértices que Godot toma como
## cara delantera (en sentido horario visto de frente).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, d: Vector3, normal: Vector3) -> void:
	var pts := [a, b, d]
	if (b - a).cross(d - a).dot(normal) > 0.0:
		pts = [a, d, b]
	for v in pts:
		st.set_normal(normal)
		st.add_vertex(v)


## Polígono plano y transparente en X = x (el parabrisas), con colisión.
static func _flat(c: Ctx, poly: PackedVector2Array, x: float, mat: StandardMaterial3D) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tris.size(), 3):
		var q0: Vector2 = poly[tris[i]]
		var q1: Vector2 = poly[tris[i + 1]]
		var q2: Vector2 = poly[tris[i + 2]]
		_tri(st, Vector3(x, q0.y, q0.x), Vector3(x, q1.y, q1.x), Vector3(x, q2.y, q2.x), Vector3.LEFT)
	var part := MeshInstance3D.new()
	part.mesh = st.commit()
	part.material_override = mat
	part.transform = c.frame
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.room.add_child(part)
	var points := PackedVector3Array()
	for p in poly:
		points.append(Vector3(x - 0.05, p.y, p.x))
		points.append(Vector3(x + 0.05, p.y, p.x))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = c.frame
	c.root.add_child(col)


## Suelo de una sala entre x0 y x1: malla fina y colisión más gruesa.
static func _floor(c: Ctx, x0: float, x1: float, width: float) -> void:
	_box(c, _xf(Vector3((x0 + x1) / 2.0, DECK - 0.06, 0.0), Vector3.ZERO), Vector3(x1 - x0, 0.12, width), c.floor_mat)
	_collide_box(c, _xf(Vector3((x0 + x1) / 2.0, DECK - 0.3, 0.0), Vector3.ZERO), Vector3(x1 - x0, 0.6, width - 0.6))


## Contenedor de carga volcado: caja con costillas y colisión.
static func _container(c: Ctx, xf: Transform3D) -> void:
	if not _model(c, "resto_contenedor_oxido", xf):
		var rust := _material(Color(0.5, 0.28, 0.16), 0.2, 0.7)
		_box(c, xf, Vector3(3.0, 2.0, 2.0), rust)
		for x in [-1.0, 0.0, 1.0]:
			_box(c, xf * _xf(Vector3(x, 0, 0), Vector3.ZERO), Vector3(0.08, 2.06, 2.06), c.dark)
	_collide_box(c, xf, Vector3(3.0, 2.0, 2.0))


static func _wall(c: Ctx, pos: Vector3, degrees: Vector3, size: Vector3, mat: StandardMaterial3D, visible := true) -> void:
	var xf := _xf(pos, degrees)
	if visible:
		_box(c, xf, size, mat)
	_collide_box(c, xf, size)


static func _mesh(c: Ctx, xf: Transform3D, mesh: Mesh, mat: StandardMaterial3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.transform = c.frame * xf
	c.room.add_child(part)
	if mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		c.parts.append(part)


static func _box(c: Ctx, xf: Transform3D, size: Vector3, mat: StandardMaterial3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(c, xf, mesh, mat)


## Caja transparente (vidrio roto), aparte de las mallas fusionadas.
static func _transparent_box(c: Ctx, xf: Transform3D, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = c.glass
	part.transform = c.frame * xf
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.room.add_child(part)


static func _cyl(c: Ctx, xf: Transform3D, top: float, bottom: float, height: float, mat: StandardMaterial3D, segments: int, caps := true) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	mesh.cap_top = caps
	mesh.cap_bottom = caps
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
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = c.frame * xf
	c.root.add_child(col)


static func _collide_cyl(c: Ctx, xf: Transform3D, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = c.frame * xf
	c.root.add_child(col)


## Colisión de una malla primitiva (el tronco del morro), sin leer de la gráfica.
static func _collide_mesh(c: Ctx, xf: Transform3D, mesh: PrimitiveMesh) -> void:
	var arrays := MeshMerge.mesh_arrays(mesh)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	for i in indices:
		faces.append(vertices[i])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = c.frame * xf
	c.root.add_child(col)
