extends RefCounted
## Junta las piezas fijas de una construcción en pocas mallas para dibujarlas
## con muy pocas llamadas. El color de cada pieza pasa a los vértices; piezas
## con el mismo brillo y emisión comparten material, así que una máquina de 20
## piezas se dibuja con 3 o 4 llamadas en vez de 20.

## Las piezas más pequeñas que esto (en metros) no proyectan sombra y se
## dejan de ver pasados SMALL_RANGE metros.
const SMALL_SIZE := 0.35
const SMALL_RANGE := 80.0

static var _materials := {}


## true si la pieza se puede juntar con otras: malla simple con material
## opaco y sin texturas. "keep" son los materiales que cambian mientras se juega.
static func can_merge(part: MeshInstance3D, keep: Array = []) -> bool:
	if not part.visible or part.get_child_count() > 0 or part.has_meta("sample_drone"):
		return false
	if not (part.mesh is PrimitiveMesh):
		return false
	var material := part.material_override as StandardMaterial3D
	if material == null or material in keep:
		return false
	return material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and material.albedo_texture == null \
		and not material.vertex_color_use_as_albedo


## Junta las piezas en mallas hijas de "parent" (que es su padre actual) y
## borra las piezas.
static func merge(parent: Node3D, parts: Array) -> void:
	# Un grupo por (tamaño de la pieza, material); cada uno lleva sus arrays.
	var groups := {}
	for part: MeshInstance3D in parts:
		var material := part.material_override as StandardMaterial3D
		var arrays: Array = mesh_arrays(part.mesh)
		var xform := part.transform
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var low := Vector3(INF, INF, INF)
		var high := Vector3(-INF, -INF, -INF)
		var moved := PackedVector3Array()
		moved.resize(vertices.size())
		for k in vertices.size():
			var v := xform * vertices[k]
			moved[k] = v
			low = low.min(v)
			high = high.max(v)
		var small := maxf(high.x - low.x, maxf(high.y - low.y, high.z - low.z)) < SMALL_SIZE
		var key := [small, material.metallic, material.roughness, material.emission_enabled, material.emission,
			material.emission_energy_multiplier, material.shading_mode, material.cull_mode]
		if not groups.has(key):
			groups[key] = {"small": small, "material": material, "verts": PackedVector3Array(), "normals": PackedVector3Array(),
				"colors": PackedColorArray(), "indices": PackedInt32Array()}
		var group: Dictionary = groups[key]
		var base: int = group["verts"].size()
		var normal_basis := xform.basis.inverse().transposed()
		var color := material.albedo_color
		for k in vertices.size():
			group["verts"].append(moved[k])
			group["normals"].append((normal_basis * normals[k]).normalized())
			group["colors"].append(color)
		for index in indices:
			group["indices"].append(index + base)
	for part in parts:
		parent.remove_child(part)
		part.free()
	# Una malla con los grupos grandes (con sombra) y otra con los pequeños.
	for small in [false, true]:
		var mesh := ArrayMesh.new()
		for group in groups.values():
			if group["small"] != small:
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = group["verts"]
			arrays[Mesh.ARRAY_NORMAL] = group["normals"]
			arrays[Mesh.ARRAY_COLOR] = group["colors"]
			arrays[Mesh.ARRAY_INDEX] = group["indices"]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _shared_material(group["material"]))
		if mesh.get_surface_count() == 0:
			continue
		var instance := MeshInstance3D.new()
		instance.name = "Merged"
		instance.mesh = mesh
		if small:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			instance.visibility_range_end = SMALL_RANGE
		parent.add_child(instance)


## Material de vértices con las propiedades de "source" (menos el color), uno
## por combinación y compartido por todas las construcciones.
static func _shared_material(source: StandardMaterial3D) -> StandardMaterial3D:
	var key := [source.metallic, source.roughness, source.emission_enabled, source.emission,
		source.emission_energy_multiplier, source.shading_mode, source.cull_mode]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.metallic = source.metallic
	material.roughness = source.roughness
	material.emission_enabled = source.emission_enabled
	material.emission = source.emission
	material.emission_energy_multiplier = source.emission_energy_multiplier
	material.shading_mode = source.shading_mode
	material.cull_mode = source.cull_mode
	_materials[key] = material
	return material


## Vértices, normales e índices de la malla. Para cajas, cilindros y esferas se
## calculan aquí mismo, con el mismo resultado que la primitiva; en el
## navegador get_mesh_arrays() lee de la gráfica y espera a que acabe (de 1 a
## 11 ms por pieza). Los demás tipos usan get_mesh_arrays().
static func mesh_arrays(mesh: PrimitiveMesh) -> Array:
	if mesh is BoxMesh and mesh.subdivide_width == 0 and mesh.subdivide_height == 0 and mesh.subdivide_depth == 0:
		return _box_arrays(mesh.size)
	if mesh is CylinderMesh:
		return _cylinder_arrays(mesh)
	if mesh is SphereMesh:
		return _sphere_arrays(mesh)
	return mesh.get_mesh_arrays()


static func _pack(vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


static func _box_arrays(size: Vector3) -> Array:
	var h := size * 0.5
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	# Cada cara: normal, y dos ejes tales que (u x v) = normal.
	for face in [[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
			[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
			[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP]]:
		var normal: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		var base := vertices.size()
		var center := normal * h
		var du := u * h
		var dv := v * h
		vertices.append(center - du + dv)
		vertices.append(center + du + dv)
		vertices.append(center + du - dv)
		vertices.append(center - du - dv)
		for n in 4:
			normals.append(normal)
		indices.append_array(PackedInt32Array([base + 3, base, base + 1, base + 3, base + 1, base + 2]))
	return _pack(vertices, normals, indices)


static func _cylinder_arrays(mesh: CylinderMesh) -> Array:
	var top := mesh.top_radius
	var bottom := mesh.bottom_radius
	var height := mesh.height
	var segments := mesh.radial_segments
	var rings := mesh.rings
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var side_y := (bottom - top) / height
	var prev := 0
	var current := 0
	for j in rings + 2:
		var v := float(j) / (rings + 1)
		var radius := top + (bottom - top) * v
		var y := height * 0.5 - height * v
		for i in segments + 1:
			var angle := float(i) / segments * TAU
			var x := sin(angle)
			var z := cos(angle)
			vertices.append(Vector3(x * radius, y, z * radius))
			normals.append(Vector3(x, side_y, z).normalized())
			if i > 0 and j > 0:
				indices.append_array(PackedInt32Array([prev + i - 1, prev + i, current + i - 1, prev + i, current + i, current + i - 1]))
		prev = current
		current = vertices.size()
	for cap in [0, 1]:
		var radius := top if cap == 0 else bottom
		if radius <= 0.0 or not (mesh.cap_top if cap == 0 else mesh.cap_bottom):
			continue
		var y := height * 0.5 if cap == 0 else -height * 0.5
		var normal := Vector3.UP if cap == 0 else Vector3.DOWN
		var center := vertices.size()
		vertices.append(Vector3(0, y, 0))
		normals.append(normal)
		for i in segments + 1:
			var angle := float(i) / segments * TAU
			vertices.append(Vector3(sin(angle) * radius, y, cos(angle) * radius))
			normals.append(normal)
			if i > 0:
				var point := vertices.size() - 1
				if cap == 0:
					indices.append_array(PackedInt32Array([point - 1, center, point]))
				else:
					indices.append_array(PackedInt32Array([point - 1, point, center]))
	return _pack(vertices, normals, indices)


static func _sphere_arrays(mesh: SphereMesh) -> Array:
	var radius := mesh.radius
	var segments := mesh.radial_segments
	var rings := mesh.rings
	var scale := mesh.height * (1.0 if mesh.is_hemisphere else 0.5)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var prev := 0
	var current := 0
	for j in rings + 2:
		var v := float(j) / (rings + 1)
		var w := sin(PI * v)
		var y := scale * cos(PI * v)
		for i in segments + 1:
			var angle := float(i) / segments * TAU
			var x := sin(angle)
			var z := cos(angle)
			if mesh.is_hemisphere and y < 0.0:
				vertices.append(Vector3(x * radius * w, 0.0, z * radius * w))
				normals.append(Vector3.DOWN)
			else:
				vertices.append(Vector3(x * radius * w, y, z * radius * w))
				normals.append(Vector3(x * w * scale, radius * (y / scale), z * w * scale).normalized())
			if i > 0 and j > 0:
				indices.append_array(PackedInt32Array([prev + i - 1, prev + i, current + i - 1, prev + i, current + i, current + i - 1]))
		prev = current
		current = vertices.size()
	return _pack(vertices, normals, indices)
