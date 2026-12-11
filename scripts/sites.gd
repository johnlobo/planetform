extends RefCounted
## Sitios recónditos del mapa, lejos de la base: cuevas con titanio y cuarzo,
## restos de naves con cajas de suministros y cráteres con un meteorito de
## iridio. El terreno es una sola superficie de alturas y no puede tener
## huecos, así que las cuevas son una sala de roca gruesa metida en la ladera
## de una montaña, con un túnel de entrada: el terreno excava el suelo y la
## rampa (Terrain._carve).

const LootCrate := preload("res://scripts/loot_crate.gd")

const CAVE_RADIUS := 11.0 # radio y alto de referencia: cada cueva elige los suyos (cave_dims)
const CAVE_HEIGHT := 7.0
const CAVE_MIN_RADIUS := 8.0
const CAVE_MAX_RADIUS := 14.0
const CAVE_MIN_HEIGHT := 6.0
const CAVE_MAX_HEIGHT := 9.0
const CAVE_MAX_ELONG := 1.35 # lo que se alarga hacia el fondo
const CAVE_SEGMENTS := 16
const CAVE_RINGS := 6
# Anillos de abajo que se quitan en la boca y ángulo de la boca a cada lado.
const MOUTH_RINGS := 3
const MOUTH_ANGLE := 0.35
# Grosor de la roca de la sala y túnel de entrada, que baja por la rampa.
const ROCK := 3.0
const TUNNEL_START := 9.5
const TUNNEL_END := CAVE_RADIUS + 10.0
const TUNNEL_STEPS := 6
# Sección del túnel por dentro y por fuera (x, y), con los mismos puntos
# para poder cerrar las dos caras de la entrada.
const TUNNEL_INNER := [Vector2(-4.6, -0.5), Vector2(-4.6, 3.0), Vector2(-3.6, 4.3), Vector2(0, 4.8), Vector2(3.6, 4.3), Vector2(4.6, 3.0), Vector2(4.6, -0.5)]
const TUNNEL_OUTER := [Vector2(-8.0, -6.0), Vector2(-8.0, 5.0), Vector2(-5.5, 7.0), Vector2(0, 7.5), Vector2(5.5, 7.0), Vector2(8.0, 5.0), Vector2(8.0, -6.0)]
const CRATER_RADIUS := 11.0
const CRATER_DEPTH := 6.0 # metros que se hunde el centro
const CRATER_RIM := 1.5 # y lo que se levanta el borde
# Media anchura de la boca y del pasillo excavado delante.
const MOUTH_HALF := 4.5
# Radio que ocupa cada sitio: dentro no se ponen rocas, árboles ni depósitos.
const RADIUS := {"cueva": CAVE_MAX_RADIUS + 24.0, "nave": 8.0, "crater": CRATER_RADIUS + 8.0}


## Tamaño de una cueva, siempre el mismo para el mismo sitio: radio de la sala,
## alto, cuánto se alarga hacia el fondo y "k", la escala de la boca y el túnel
## (la boca se hace más ancha y alta con la sala para que encaje).
static func cave_dims(x: float, z: float, world_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(x * 4.0), roundi(z * 4.0), "tamano"]) + world_seed * 7919
	var r := rng.randf_range(CAVE_MIN_RADIUS, CAVE_MAX_RADIUS)
	var h := rng.randf_range(CAVE_MIN_HEIGHT, CAVE_MAX_HEIGHT)
	var elong := rng.randf_range(1.0, CAVE_MAX_ELONG)
	return {"r": r, "h": h, "elong": elong}


## Colores y brillo por clase de cueva: lava (basalto negro con grietas que
## brillan), hielo (azulado) y falda (roca rojiza con bandas).
static func _palette(kind: String) -> Dictionary:
	match kind:
		"lava":
			return {"base": Color(0.17, 0.15, 0.16), "rough": 1.0, "glow": Color(1.0, 0.42, 0.1), "glow_chance": 0.04,
				"light": Color(1.0, 0.45, 0.22), "light_energy": 2.2, "crystal": Color(1.0, 0.55, 0.15), "rock": Color(0.13, 0.12, 0.13)}
		"hielo":
			return {"base": Color(0.58, 0.72, 0.84), "rough": 0.35, "glow": Color(), "glow_chance": 0.0,
				"light": Color(0.55, 0.78, 1.0), "light_energy": 2.0, "crystal": Color(0.5, 0.88, 1.0), "rock": Color(0.75, 0.88, 1.0)}
	return {"base": Color(0.52, 0.31, 0.24), "rough": 1.0, "glow": Color(), "glow_chance": 0.0, "bands": true,
		"light": Color(1.0, 0.7, 0.5), "light_energy": 1.8, "crystal": Color(0.82, 0.45, 1.0), "rock": Color(0.5, 0.3, 0.23)}


## Cueva en "pos" (coordenadas del mundo) con la boca hacia "rot". Devuelve
## el nodo para añadir al trozo, ya colocado respecto a "center". "site"
## trae la clase ("kind") y el tamaño ("r", "h", "elong").
static func cave(world: Node3D, site: Dictionary, center: Vector3, id: String, boulder: Mesh, rng: RandomNumberGenerator) -> Node3D:
	var pos: Vector3 = site["pos"]
	var rot: float = site["rot"]
	var r: float = site.get("r", CAVE_RADIUS)
	var h: float = site.get("h", CAVE_HEIGHT)
	var elong: float = site.get("elong", 1.0)
	var pal := _palette(String(site.get("kind", "falda")))
	var kind_is_ice := String(site.get("kind", "")) == "hielo"
	var root := Node3D.new()
	root.position = pos - center
	root.rotation.y = rot
	var basis := Basis(Vector3.UP, rot)
	var faces := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow_st := SurfaceTool.new()
	glow_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	pal["glow_st"] = glow_st
	pal["glow_count"] = 0
	var no_glow := pal.duplicate()
	no_glow["glow_chance"] = 0.0
	# Por fuera la roca se ve de un color más neutro, como la montaña.
	var outer_pal := no_glow.duplicate()
	outer_pal["base"] = (pal["base"] as Color).lerp(Color(0.4, 0.38, 0.37), 0.5 if kind_is_ice else 0.0)
	# La sala es una bóveda con otra por fuera, ROCK metros más grande, para
	# que la piedra tenga grosor. Se entra por un túnel de roca maciza.
	_dome(st, faces, r, h, elong, rng, pal)
	_dome(st, faces, r + ROCK, h + ROCK, elong, rng, outer_pal)
	_tunnel(world, st, faces, pos, basis, rng, no_glow, outer_pal, r, h)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = pal["rough"]
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell := MeshInstance3D.new()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, material)
	if pal["glow_count"] > 0:
		glow_st.commit(mesh)
		var glow_mat := StandardMaterial3D.new()
		glow_mat.vertex_color_use_as_albedo = true
		glow_mat.emission_enabled = true
		glow_mat.emission = pal["glow"]
		glow_mat.emission_energy_multiplier = 1.3
		glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(1, glow_mat)
	shell.mesh = mesh
	root.add_child(shell)
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)

	# Titanio en las paredes y cristales de cuarzo al fondo, que dan algo de luz.
	var taken := []
	var veins := rng.randi_range(3, 4)
	for n in veins:
		var theta := lerpf(1.0, TAU - 1.0, (n + 0.5) / veins) + rng.randf_range(-0.2, 0.2)
		var local := Vector3(sin(theta), 0, cos(theta) * (elong if cos(theta) < 0.0 else 1.0)) * r * 0.7
		taken.append(Vector2(local.x, local.z))
		_deposit(world, root, "titanio", local, pos, basis, rng)
	for n in 2:
		var theta := PI + (n - 0.5) * 0.7
		var local := Vector3(sin(theta), 0, cos(theta) * elong) * r * 0.62
		taken.append(Vector2(local.x, local.z))
		_deposit(world, root, "cuarzo", local, pos, basis, rng)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.95, 0.5, 0.9)
	glow.light_energy = 0.8
	glow.omni_range = 7.0
	glow.position = Vector3(0, 1.5, -r * 0.55)
	root.add_child(glow)
	# Una luz suave del color de la clase, para que dentro no sea todo negro.
	var ambient := OmniLight3D.new()
	ambient.light_color = pal["light"]
	ambient.light_energy = pal["light_energy"]
	ambient.omni_range = r * 1.8
	ambient.position = Vector3(0, h * 0.5, 0)
	root.add_child(ambient)
	# En todas las cuevas hay una caja al fondo.
	var crate_at := Vector3(rng.randf_range(-2.0, 2.0), 0, -r * 0.3 * elong)
	taken.append(Vector2(crate_at.x, crate_at.z))
	_crate(world, root, id, crate_at, pos, basis)
	_decorate(root, pal, String(site.get("kind", "falda")), r, h, elong, taken, rng)
	_frame_rocks(world, root, boulder, pos, basis, r, rng)
	return root


## Estalactitas, estalagmitas y racimos de cristales, cada tipo en un solo
## MultiMesh. Las estalagmitas tienen colisión; lo de arriba y los cristales no.
static func _decorate(root: Node3D, pal: Dictionary, kind: String, r: float, h: float, elong: float, taken: Array, rng: RandomNumberGenerator) -> void:
	var cone := CylinderMesh.new()
	cone.height = 1.0
	cone.bottom_radius = 0.5
	cone.top_radius = 0.0
	cone.radial_segments = 6 if kind == "lava" else 5
	cone.rings = 1
	if kind == "lava":
		cone.top_radius = 0.38 # columnas de basalto
	var cone_mat := StandardMaterial3D.new()
	cone_mat.vertex_color_use_as_albedo = true
	cone_mat.roughness = pal["rough"]
	var count := rng.randi_range(12, 25)
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var body := StaticBody3D.new()
	root.add_child(body)
	for n in count:
		var up := n % 2 == 1 # estalagmita (sube del suelo) o estalactita (cuelga)
		var theta := rng.randf_range(0.0, TAU)
		var d := rng.randf_range(0.5, 0.85) if up else rng.randf_range(0.1, 0.72)
		var x := sin(theta) * d * r
		var z := cos(theta) * d * r * (elong if cos(theta) < 0.0 else 1.0)
		# Fuera del camino de la boca y lejos de lo que ya hay.
		if z > 0.0 and absf(x) < 3.5:
			continue
		var clear := true
		for t: Vector2 in taken:
			if t.distance_to(Vector2(x, z)) < 2.2:
				clear = false
		if not clear:
			continue
		var ceiling := h * sqrt(maxf(1.0 - d * d, 0.0)) * 0.82
		var length := rng.randf_range(1.6, 3.4) if kind == "hielo" else rng.randf_range(1.0, 2.6)
		var width := rng.randf_range(0.5, 1.1) * (0.6 if kind == "hielo" else 1.0)
		var tone := rng.randf_range(0.85, 1.15)
		var color: Color = pal["rock"]
		color = Color(color.r * tone, color.g * tone, color.b * tone)
		if up:
			length = minf(length, ceiling * 0.5)
			transforms.append(Transform3D(Basis.from_scale(Vector3(width, length, width)), Vector3(x, length * 0.5 - 0.1, z)))
			var shape := CylinderShape3D.new()
			shape.radius = width * 0.35
			shape.height = length
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.position = Vector3(x, length * 0.5, z)
			body.add_child(cs)
		else:
			length = minf(length, ceiling - 2.3)
			if length < 0.6:
				continue
			var flip := Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(width, length, width))
			transforms.append(Transform3D(flip, Vector3(x, ceiling - length * 0.5, z)))
		colors.append(color)
	_multimesh(root, cone, cone_mat, transforms, colors)
	# Racimos de cristales que brillan solos (sin luces nuevas).
	var crystal := CylinderMesh.new()
	crystal.height = 1.0
	crystal.bottom_radius = 0.28
	crystal.top_radius = 0.0
	crystal.radial_segments = 4
	crystal.rings = 1
	var glow_mat := StandardMaterial3D.new()
	glow_mat.vertex_color_use_as_albedo = true
	glow_mat.roughness = 0.2
	glow_mat.emission_enabled = true
	glow_mat.emission = pal["crystal"]
	glow_mat.emission_energy_multiplier = 1.8
	var ct: Array[Transform3D] = []
	var cc: Array[Color] = []
	var clusters := rng.randi_range(2, 3) if kind == "lava" else rng.randi_range(4, 6)
	for n in clusters:
		var theta := rng.randf_range(0.0, TAU)
		var d := rng.randf_range(0.6, 0.88)
		var x := sin(theta) * d * r
		var z := cos(theta) * d * r * (elong if cos(theta) < 0.0 else 1.0)
		if z > 0.0 and absf(x) < 4.5:
			continue
		var near := false
		for t: Vector2 in taken:
			if t.distance_to(Vector2(x, z)) < 2.2:
				near = true
		if near:
			continue
		for k in rng.randi_range(3, 5):
			var clen := rng.randf_range(0.6, 1.5)
			var tilt := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(0.0, 0.5))
			var at := Vector3(x + rng.randf_range(-0.5, 0.5), 0.0, z + rng.randf_range(-0.5, 0.5))
			ct.append(Transform3D(tilt * Basis.from_scale(Vector3(1, clen, 1)), at + tilt * Vector3(0, clen * 0.5 - 0.1, 0)))
			var tone := rng.randf_range(0.75, 1.0)
			var base: Color = pal["crystal"]
			cc.append(Color(base.r * tone, base.g * tone, base.b * tone))
	_multimesh(root, crystal, glow_mat, ct, cc)


static func _multimesh(root: Node3D, mesh: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color]) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	instance.material_override = material
	root.add_child(instance)


## Rocas grandes a los lados de la boca, a modo de marco.
static func _frame_rocks(world: Node3D, root: Node3D, boulder: Mesh, pos: Vector3, basis: Basis, r: float, rng: RandomNumberGenerator) -> void:
	var rock := StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo = true
	rock.roughness = 1.0
	var count := rng.randi_range(3, 5)
	for n in count:
		var side := -1.0 if n % 2 == 0 else 1.0
		var local := Vector3(side * rng.randf_range(7.5, 11.0), 0, r + rng.randf_range(-3.0, 9.0))
		var global := pos + basis * local
		var size := rng.randf_range(1.6, 2.8)
		local.y = world.surface_height(global.x, global.z) - pos.y - 0.4 * size
		var instance := MeshInstance3D.new()
		instance.mesh = boulder
		instance.material_override = rock
		instance.position = local
		instance.scale = Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.7, 1.0), rng.randf_range(0.9, 1.3)) * size
		instance.rotation.y = rng.randf_range(0.0, TAU)
		root.add_child(instance)
		var body := StaticBody3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.8 * size
		var cs := CollisionShape3D.new()
		cs.shape = sphere
		body.add_child(cs)
		body.position = local + Vector3(0, 0.3 * size, 0)
		root.add_child(body)


## Restos de una nave estrellada, medio enterrados, con una caja al lado.
static func wreck(world: Node3D, pos: Vector3, rot: float, center: Vector3, id: String, rng: RandomNumberGenerator) -> Node3D:
	var root := StaticBody3D.new()
	root.position = pos - center
	root.rotation.y = rot
	var hull := _material(Color(0.72, 0.74, 0.77), 0.4)
	var burnt := _material(Color(0.18, 0.18, 0.2), 0.2)
	var stripe := _material(Color(0.95, 0.55, 0.15), 0.1)
	var tilt := rng.randf_range(8.0, 16.0)
	# El casco, tumbado a lo largo de X y algo inclinado, con el morro enterrado.
	var body := Node3D.new()
	body.rotation_degrees = Vector3(0, 0, -tilt)
	body.position.y = 0.6
	root.add_child(body)
	var tube := CylinderMesh.new()
	tube.top_radius = 1.4
	tube.bottom_radius = 1.5
	tube.height = 8.0
	tube.radial_segments = 8
	tube.rings = 1
	_part(body, tube, Vector3.ZERO, hull, Vector3(0, 0, 90))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.2
	nose.bottom_radius = 1.4
	nose.height = 2.5
	nose.radial_segments = 8
	_part(body, nose, Vector3(-5.2, 0, 0), burnt, Vector3(0, 0, 90))
	var band := CylinderMesh.new()
	band.top_radius = 1.52
	band.bottom_radius = 1.52
	band.height = 0.5
	band.radial_segments = 8
	_part(body, band, Vector3(1.5, 0, 0), stripe, Vector3(0, 0, 90))
	# Ala rota y aleta trasera.
	var wing := BoxMesh.new()
	wing.size = Vector3(2.6, 0.15, 4.5)
	_part(body, wing, Vector3(1.0, -0.4, 2.6), hull, Vector3(0, 12, -8))
	var fin := BoxMesh.new()
	fin.size = Vector3(1.8, 1.8, 0.15)
	_part(body, fin, Vector3(3.4, 1.6, 0), burnt, Vector3(0, 0, 20))
	for n in 4:
		var scrap := BoxMesh.new()
		scrap.size = Vector3(rng.randf_range(0.4, 1.2), 0.1, rng.randf_range(0.3, 0.9))
		var spot := Vector3(rng.randf_range(-4.0, 4.0), 0, rng.randf_range(-4.5, -2.0))
		var y: float = world.surface_height(pos.x + spot.rotated(Vector3.UP, rot).x, pos.z + spot.rotated(Vector3.UP, rot).z) - pos.y
		_part(root, scrap, spot + Vector3(0, y + 0.05, 0), hull if n % 2 == 0 else burnt, Vector3(rng.randf_range(-10, 10), rng.randf_range(0, 180), 0))
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 2.8, 2.8)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = body.position
	collision.rotation = body.rotation
	root.add_child(collision)
	_crate(world, root, id, Vector3(0.5, 0, 2.8), pos, Basis(Vector3.UP, rot))
	return root


## La nave principal, tumbada en la llanura: un casco enorme que se ve de lejos
## y cuatro cajas de suministros alrededor.
static func main_ship(world: Node3D, pos: Vector3, rot: float, center: Vector3, id: String, rng: RandomNumberGenerator) -> Node3D:
	var root := StaticBody3D.new()
	root.position = pos - center
	root.rotation.y = rot
	var hull := _material(Color(0.72, 0.74, 0.77), 0.4)
	var burnt := _material(Color(0.18, 0.18, 0.2), 0.2)
	var stripe := _material(Color(0.95, 0.55, 0.15), 0.1)
	var body := Node3D.new()
	body.rotation_degrees = Vector3(0, 0, -7.0)
	body.position.y = 3.2
	root.add_child(body)
	var tube := CylinderMesh.new()
	tube.top_radius = 5.5
	tube.bottom_radius = 6.0
	tube.height = 32.0
	tube.radial_segments = 10
	tube.rings = 1
	_part(body, tube, Vector3.ZERO, hull, Vector3(0, 0, 90))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.6
	nose.bottom_radius = 5.5
	nose.height = 9.0
	nose.radial_segments = 10
	_part(body, nose, Vector3(-20.5, 0, 0), burnt, Vector3(0, 0, 90))
	for k in 3:
		var band := CylinderMesh.new()
		band.top_radius = 6.05
		band.bottom_radius = 6.05
		band.height = 1.4
		band.radial_segments = 10
		_part(body, band, Vector3(-6.0 + k * 9.0, 0, 0), stripe, Vector3(0, 0, 90))
	var wing := BoxMesh.new()
	wing.size = Vector3(9.0, 0.5, 16.0)
	_part(body, wing, Vector3(6.0, -2.0, 10.0), hull, Vector3(0, 14, -10))
	var wing_b := BoxMesh.new()
	wing_b.size = Vector3(7.0, 0.5, 8.0)
	_part(body, wing_b, Vector3(7.0, -2.0, -9.0), burnt, Vector3(0, -20, 12))
	var fin := BoxMesh.new()
	fin.size = Vector3(6.0, 7.0, 0.5)
	_part(body, fin, Vector3(14.0, 7.0, 0), burnt, Vector3(0, 0, 18))
	# Un hueco negro en el casco, por donde se ve que está rota.
	var rip := BoxMesh.new()
	rip.size = Vector3(5.0, 0.2, 3.5)
	_part(body, rip, Vector3(-1.0, 5.6, 1.0), _material(Color(0.04, 0.04, 0.05), 0.0), Vector3.ZERO)
	var box := BoxShape3D.new()
	box.size = Vector3(32.0, 10.5, 11.0)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = body.position
	collision.rotation = body.rotation
	root.add_child(collision)
	var basis := Basis(Vector3.UP, rot)
	for n in 4:
		var theta := n * TAU / 4.0 + 0.6
		var local := Vector3(sin(theta), 0, cos(theta)) * rng.randf_range(10.0, 14.0)
		_crate(world, root, "%s_%d" % [id, n], local, pos, basis)
	return root


## Cráter: el terreno se hunde en medio (Terrain._carve) con un anillo de
## rocas en el borde y un meteorito de iridio en el fondo.
static func crater(world: Node3D, pos: Vector3, rot: float, center: Vector3, boulder: Mesh, rng: RandomNumberGenerator) -> Node3D:
	var root := StaticBody3D.new()
	root.position = pos - center
	root.rotation.y = rot
	var basis := Basis(Vector3.UP, rot)
	var rock := StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo = true
	rock.albedo_color = Color(1.0, 0.85, 0.75)
	rock.roughness = 1.0
	var count := 9
	for n in count:
		var theta := n * TAU / count + rng.randf_range(-0.1, 0.1)
		var local := Vector3(sin(theta), 0, cos(theta)) * CRATER_RADIUS * rng.randf_range(1.1, 1.25)
		var global := pos + basis * local
		var size := rng.randf_range(0.6, 1.1)
		local.y = world.surface_height(global.x, global.z) - pos.y - 0.3 * size
		var instance := MeshInstance3D.new()
		instance.mesh = boulder
		instance.material_override = rock
		instance.position = local
		instance.scale = Vector3(rng.randf_range(1.2, 1.8), rng.randf_range(0.4, 0.7), rng.randf_range(0.8, 1.2)) * size
		instance.rotation.y = theta
		root.add_child(instance)
		var sphere := SphereShape3D.new()
		sphere.radius = 0.75 * size
		var collision := CollisionShape3D.new()
		collision.shape = sphere
		collision.position = local + Vector3(0, 0.3 * size, 0)
		root.add_child(collision)
	var meteor: Node3D = world.make_resource("iridio")
	meteor.scale *= 2.0
	root.add_child(meteor)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.6, 0.35, 1.0)
	glow.light_energy = 1.2
	glow.omni_range = 6.0
	glow.position = Vector3(0, 1.2, 0)
	root.add_child(glow)
	return root



## Bóveda de anillos desde algo por debajo del suelo hasta arriba, con los
## vértices movidos al azar para que parezca roca y la boca hacia +Z.
static func _dome(st: SurfaceTool, faces: PackedVector3Array, radius: float, height: float, elong: float, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var points := []
	for i in CAVE_RINGS + 1:
		var ring := []
		var phi := lerpf(-0.25, 1.0, float(i) / CAVE_RINGS) * PI / 2.0
		for j in CAVE_SEGMENTS:
			var theta := j * TAU / CAVE_SEGMENTS
			# Sin mover: los dos anillos de abajo, que rodean justo el suelo
			# excavado, el de arriba y el borde de la boca, que encaja con el túnel.
			var fixed := i <= 1 or i == CAVE_RINGS or (i <= MOUTH_RINGS and minf(theta, TAU - theta) < 0.8)
			var jitter := 1.0 if fixed else rng.randf_range(0.85, 1.12)
			# Hacia el fondo (z negativa) la sala se alarga; la boca queda como estaba.
			var back := elong if cos(theta) < 0.0 else 1.0
			ring.append(Vector3(sin(theta) * cos(phi) * radius * jitter, sin(phi) * height * jitter, cos(theta) * cos(phi) * radius * jitter * back))
		points.append(ring)
	for i in CAVE_RINGS:
		for j in CAVE_SEGMENTS:
			var mid := (j + 0.5) * TAU / CAVE_SEGMENTS
			if i < MOUTH_RINGS and minf(mid, TAU - mid) < MOUTH_ANGLE:
				continue # la boca
			var k := (j + 1) % CAVE_SEGMENTS
			_quad(st, faces, points[i][j], points[i][k], points[i + 1][j], points[i + 1][k], rng, pal)


## Túnel de la boca hasta fuera: pared de dentro, pared de fuera y las dos
## caras que las unen, así se ve el grosor de la roca. El suelo sigue la
## rampa que excava el terreno.
static func _tunnel(world: Node3D, st: SurfaceTool, faces: PackedVector3Array, pos: Vector3, basis: Basis, rng: RandomNumberGenerator, pal_in: Dictionary, pal_out: Dictionary, radius: float, height: float) -> void:
	var k := radius / CAVE_RADIUS # la boca y el túnel crecen con la sala
	var ky := height / CAVE_HEIGHT
	var inner := []
	var outer := []
	var start := TUNNEL_START * k
	var end := radius + 10.0
	for step in TUNNEL_STEPS + 1:
		var z := lerpf(start, end, float(step) / TUNNEL_STEPS)
		var global := pos + basis * Vector3(0, 0, z)
		var floor_y: float = world.surface_height(global.x, global.z) - pos.y
		var ring_in := []
		var ring_out := []
		for n in TUNNEL_INNER.size():
			var a: Vector2 = TUNNEL_INNER[n]
			var b: Vector2 = TUNNEL_OUTER[n]
			# Lo de abajo, que toca el suelo, no se mueve.
			var edge := n == 0 or n == TUNNEL_INNER.size() - 1
			var wobble := Vector3.ZERO if edge else Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25), 0)
			ring_in.append(Vector3(a.x * k, a.y * ky + floor_y, z) + wobble)
			wobble = Vector3.ZERO if edge else Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6), rng.randf_range(-0.5, 0.5))
			ring_out.append(Vector3(b.x * k, b.y * ky + floor_y, z) + wobble)
		inner.append(ring_in)
		outer.append(ring_out)
	for step in TUNNEL_STEPS:
		for n in TUNNEL_INNER.size() - 1:
			_quad(st, faces, inner[step][n], inner[step][n + 1], inner[step + 1][n], inner[step + 1][n + 1], rng, pal_in)
			_quad(st, faces, outer[step][n], outer[step][n + 1], outer[step + 1][n], outer[step + 1][n + 1], rng, pal_out)
	for step in [0, TUNNEL_STEPS]:
		for n in TUNNEL_INNER.size() - 1:
			_quad(st, faces, inner[step][n], inner[step][n + 1], outer[step][n], outer[step][n + 1], rng, pal_out)


static func _quad(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	for tri in [[a, c, b], [b, c, d]]:
		var normal: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		var shade := rng.randf_range(0.85, 1.1)
		if pal.get("bands", false):
			# Bandas horizontales de roca más clara y más oscura.
			var y: float = (tri[0].y + tri[1].y + tri[2].y) / 3.0
			shade *= 1.12 if int(floorf(y / 1.1)) % 2 == 0 else 0.86
		var color := Color(base.r * shade, base.g * shade, base.b * shade)
		var target := st
		if pal["glow_chance"] > 0.0 and rng.randf() < pal["glow_chance"]:
			# Una grieta que brilla: va en la segunda superficie, con emisión.
			target = pal["glow_st"]
			pal["glow_count"] += 1
			color = pal["glow"]
		for v in tri:
			target.set_normal(normal)
			target.set_color(color)
			target.add_vertex(v)
			faces.append(v)

static func _deposit(world: Node3D, root: Node3D, type: String, local: Vector3, pos: Vector3, basis: Basis, rng: RandomNumberGenerator) -> void:
	var global := pos + basis * local
	var node: Node3D = world.make_resource(type)
	node.position = Vector3(local.x, world.surface_height(global.x, global.z) - pos.y, local.z)
	node.rotation.y = rng.randf_range(0.0, TAU)
	root.add_child(node)


static func _crate(world: Node3D, root: Node3D, id: String, local: Vector3, pos: Vector3, basis: Basis) -> void:
	var global := pos + basis * local
	var crate := LootCrate.new()
	crate.id = id
	crate.position = Vector3(local.x, world.surface_height(global.x, global.z) - pos.y, local.z)
	crate.rotation.y = 0.3
	root.add_child(crate)


static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material, degrees := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	part.rotation_degrees = degrees
	parent.add_child(part)
	return part


static func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.6
	return material
