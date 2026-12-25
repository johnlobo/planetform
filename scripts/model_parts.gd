extends RefCounted
## Junta modelos .glb de models/ (naves, restos, mobiliario) en pocas mallas.
## Cada modelo se coloca con una transformación en un "juego" (set); al final
## flush() crea una malla por sala con un acabado por superficie (mate, metal,
## brillo) y los materiales compartidos de la paleta. Así una sala con veinte
## modelos se dibuja con 3 llamadas, como las piezas por código de MeshMerge.

const Machine := preload("res://scripts/machine.gd")

# modelo -> {acabado: [vértices, normales, uvs, índices]}, para no leer el .glb dos veces.
static var _cache := {}


## Un juego vacío de piezas.
static func new_set() -> Dictionary:
	return {}


## true si el modelo existe (y los modelos están activados).
static func has(model: String) -> bool:
	return Machine.use_models and ResourceLoader.exists("res://models/%s.glb" % model)


## Añade el modelo al juego con la transformación "xf". false si no existe.
static func add(parts: Dictionary, model: String, xf: Transform3D) -> bool:
	if not has(model):
		return false
	var surfaces := _surfaces(model)
	var normal_basis := xf.basis.inverse().transposed()
	for finish: String in surfaces:
		var source: Array = surfaces[finish]
		if not parts.has(finish):
			parts[finish] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
		var group: Array = parts[finish]
		var base: int = group[0].size()
		for v: Vector3 in source[0]:
			group[0].append(xf * v)
		for n: Vector3 in source[1]:
			group[1].append((normal_basis * n).normalized())
		group[2].append_array(source[2])
		for i in source[3]:
			group[3].append(i + base)
	return true


## Crea la malla del juego como hijo de "parent" y la devuelve (null si está
## vacío). "layers" y "range_end" son los de las salas de la nave.
static func flush(parts: Dictionary, parent: Node3D, layers := 1, range_end := 0.0) -> MeshInstance3D:
	if parts.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for finish: String in ["mate", "metal", "brillo"]:
		if not parts.has(finish):
			continue
		var group: Array = parts[finish]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = group[0]
		arrays[Mesh.ARRAY_NORMAL] = group[1]
		arrays[Mesh.ARRAY_TEX_UV] = group[2]
		arrays[Mesh.ARRAY_INDEX] = group[3]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Machine._palette_material(finish))
	var instance := MeshInstance3D.new()
	instance.name = "Modelos"
	instance.mesh = mesh
	instance.layers = layers
	if range_end > 0.0:
		instance.visibility_range_end = range_end
	parent.add_child(instance)
	parts.clear()
	return instance


## Cuelga un modelo suelto (por ejemplo dentro de un cuerpo desmontable) con
## los materiales de la paleta. false si no existe.
static func attach(model: String, parent: Node3D, xf := Transform3D.IDENTITY, layers := 1, range_end := 0.0) -> bool:
	var parts := new_set()
	if not add(parts, model, xf):
		return false
	flush(parts, parent, layers, range_end)
	return true


static func _surfaces(model: String) -> Dictionary:
	if _cache.has(model):
		return _cache[model]
	var result := {}
	var scene: Node3D = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var xf := _relative_transform(node, scene)
		var normal_basis := xf.basis.inverse().transposed()
		for s in node.mesh.get_surface_count():
			var source := node.mesh.surface_get_material(s)
			var finish: String = source.resource_name if source else "mate"
			var arrays := node.mesh.surface_get_arrays(s)
			if not result.has(finish):
				result[finish] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
			var group: Array = result[finish]
			var base: int = group[0].size()
			for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				group[0].append(xf * v)
			for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
				group[1].append((normal_basis * n).normalized())
			group[2].append_array(arrays[Mesh.ARRAY_TEX_UV])
			for i in arrays[Mesh.ARRAY_INDEX]:
				group[3].append(i + base)
	scene.free()
	_cache[model] = result
	return result


static func _relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != root:
		xf = (current as Node3D).transform * xf
		current = current.get_parent()
	return xf
