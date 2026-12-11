extends Node3D
## Cintas de agua de los ríos del mapa maestro. El cauce lo excava el terreno
## (WorldLayout); aquí solo está el agua, que aparece con el Deshielo y se
## ensancha hasta el 100 %. Cada tramo tiene un Area3D para recoger agua.

const Layout := preload("res://scripts/world_layout.gd")
const WaterBody := preload("res://scripts/water_body.gd")

const MIN_WIDTH := 0.35 # parte de la anchura que tiene el agua al empezar
const STEP := 12.0 # metros entre puntos de la cinta
const FAR_LIFT := 1.8 # lo que sube el agua de lejos: las mallas lejanas no tienen cauce

var layout: Layout
var width := MIN_WIDTH
var _material := ShaderMaterial.new()


func build(source: Layout) -> void:
	layout = source
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform float width = 1.0;
uniform vec4 color : source_color = vec4(0.1, 0.32, 0.6, 0.85);
uniform float lift = 1.8;
varying float across;
void vertex() {
	across = UV.x * 2.0 - 1.0;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = distance(world, INV_VIEW_MATRIX[3].xyz);
	VERTEX.y += lift * smoothstep(110.0, 220.0, dist);
}
void fragment() {
	if (abs(across) > width) discard;
	float flow = sin(UV.y * 90.0 - TIME * 2.0 + across * 3.0) * 0.5 + 0.5;
	ALBEDO = color.rgb + vec3(0.05) * flow;
	ALPHA = color.a;
	ROUGHNESS = 0.1;
	SPECULAR = 1.0;
}
"""
	_material.shader = shader
	for river in Layout.RIVERS:
		_build_river(river)


func set_width(w: float) -> void:
	width = w
	_material.set_shader_parameter("width", w)


func _build_river(river: Dictionary) -> void:
	var pts: Array = river["pts"]
	var bed: Array = river["bed"]
	var half: float = river["half"]
	# Puntos cada STEP metros, con la distancia recorrida.
	var line: Array = []
	var total := 0.0
	for k in pts.size() - 1:
		total += (pts[k + 1] - pts[k]).length()
	var run := 0.0
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var n := maxi(1, ceili((b - a).length() / STEP))
		for m in n:
			var t := float(m) / n
			line.append({"p": a.lerp(b, t), "s": (run + (b - a).length() * t) / total})
		run += (b - a).length()
	line.append({"p": pts[pts.size() - 1], "s": 1.0})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var length := 0.0
	for k in line.size():
		var dir := Vector2.ZERO
		if k > 0:
			dir += (line[k]["p"] - line[k - 1]["p"]).normalized()
		if k < line.size() - 1:
			dir += (line[k + 1]["p"] - line[k]["p"]).normalized()
		dir = dir.normalized()
		var side := Vector2(-dir.y, dir.x) * half
		var p: Vector2 = line[k]["p"]
		var y := lerpf(float(bed[0]), float(bed[1]), float(line[k]["s"])) + Layout.SURFACE
		if k > 0:
			length += (p - Vector2(rows[k - 1][2].x, rows[k - 1][2].z)).length()
		rows.append([Vector3(p.x - side.x, y, p.y - side.y), Vector3(p.x + side.x, y, p.y + side.y), Vector3(p.x, y, p.y), length])
	for k in rows.size() - 1:
		var a: Array = rows[k]
		var b: Array = rows[k + 1]
		var va: float = float(a[3]) / 20.0
		var vb: float = float(b[3]) / 20.0
		for tri in [[a[0], 0.0, va, b[0], 0.0, vb, a[1], 1.0, va], [a[1], 1.0, va, b[0], 0.0, vb, b[1], 1.0, vb]]:
			for n in 3:
				st.set_uv(Vector2(tri[n * 3 + 1], tri[n * 3 + 2]))
				st.set_normal(Vector3.UP)
				st.add_vertex(tri[n * 3])
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = _material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	# Un Area3D por tramo: el rayo de la herramienta recoge agua de él.
	for k in rows.size() - 1:
		var a: Vector3 = rows[k][2]
		var b: Vector3 = rows[k + 1][2]
		var area := WaterBody.new()
		area.monitoring = false
		var box := BoxShape3D.new()
		box.size = Vector3(half * 2.0, 3.0, (b - a).length() + 2.0)
		var collision := CollisionShape3D.new()
		collision.shape = box
		area.add_child(collision)
		area.position = (a + b) / 2.0 - Vector3(0, 1.5, 0)
		area.rotation.y = atan2((b - a).x, (b - a).z)
		add_child(area)
