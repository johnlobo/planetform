extends Node3D
## Terreno del planeta: un cuadrado de WORLD_SIZE metros partido en trozos de
## CHUNK metros. Cada trozo tiene siempre una malla lejana con poco detalle; al
## acercarse el jugador se le hace la malla detallada con su colisión, rocas
## grandes, árboles y recursos, y al alejarse se borra. Así solo cuesta lo que
## hay cerca y el mapa puede crecer sin que el juego vaya más lento.
##
## La zona del principio (START_AREA) es igual que el mapa original de 160 m:
## las montañas empiezan más lejos para que las bases guardadas no cambien.

const JankLog := preload("res://scripts/jank_log.gd")
const ResourceNode := preload("res://scripts/resource_node.gd")
const Sites := preload("res://scripts/sites.gd")
const WreckKit := preload("res://scripts/wreck_kit.gd")
const ShipKit := preload("res://scripts/ship_kit.gd")
const Layout := preload("res://scripts/world_layout.gd")
const CaveKit := preload("res://scripts/cave_kit.gd")

const WORLD_SIZE := 2000.0
const CHUNK := 100.0
const STEP := 2.5 # metros entre vértices de la malla detallada
const FAR_STEP := 10.0 # y de la lejana
# Distancias desde el jugador hasta el borde del trozo.
const NEAR_RANGE := 120.0 # hasta aquí se ve la malla detallada
const LOAD_RANGE := 150.0 # se prepara un poco antes de que haga falta
const UNLOAD_RANGE := 260.0
const SKIRT := 12.0 # faldón bajo el borde de cada malla para tapar rendijas
const BUILD_BUDGET_MS := 6.0 # tiempo por fotograma para preparar trozos
# Las mallas lejanas se dibujan en bloques de BLOCK x BLOCK trozos (25 en vez de
# 400). Cerca del jugador un bloque se cambia por las mallas de sus trozos, para
# poder esconder solo los que tienen malla detallada encima.
const BLOCK := 4
const EXPAND_RANGE := 200.0
const COLLAPSE_RANGE := 260.0
# Pasos en que se prepara un trozo (ver _load_step). Los últimos son solo de las
# galerías de las cuevas (CaveKit), que son lo más caro de un trozo.
const CAVE_NET_STEPS := 18
const CAVE_STEP_US := 6000 # lo que se dedica en cada paso a la malla de las galerías
const LOAD_STEPS := 13 + CAVE_NET_STEPS
# Con hilos de fondo (Game.threaded_loading) el cálculo de la malla de cada trozo
# y de las galerías de cada cueva va a WorkerThreadPool; el hilo principal solo
# crea la malla, la colisión y los nodos. Como mucho a la vez, estos trabajos.
const MAX_JOBS_CAP := 4
const HEIGHT := 6.0
const START_AREA := 160.0
# Montañas: empiezan a MOUNTAIN_START metros del centro y crecen hasta MOUNTAIN_FULL.
const MOUNTAIN_START := 150.0
const MOUNTAIN_FULL := 450.0
const MOUNTAIN_HEIGHT := 80.0
const HILL_HEIGHT := 10.0
const EDGE_WALL := 120.0 # franja junto al borde donde las montañas cierran el mapa
const EDGE_HEIGHT := 70.0
# Qué es roca y qué nieve: por pendiente (normal.y) y altura.
const ROCK_SLOPE := 0.8
const ROCK_HEIGHT := 22.0
const SNOW_HEIGHT := 55.0
const TREE_LINE := 18.0 # no hay árboles por encima
const DRY_LEVEL := -0.7 # ni por debajo: el agua sube hasta -1 m
const TREE_TRIES := 100 # sitios que se prueban por trozo
const BOULDER_TRIES := 14
const RESOURCES_PER_CHUNK := 6
const SALT_PER_CHUNK := 40 # intentos de poner sal por trozo que toca el salar
const ICE_SUMMIT := 12.0 # el hielo por encima no se funde
# Sitios recónditos (scripts/sites.gd): como mucho uno por trozo, en los
# lugares que marca el mapa maestro (WorldLayout.site_targets). Las cuevas
# solo salen donde hay una ladera.
const SITE_TRIES := 10
const SITE_SEARCH := 150.0 # metros a la redonda donde se busca sitio para cada objetivo
const BIG_SHIP_RADIUS := 26.0
# La montaña sube detrás de la cueva entre CAVE_RISE y CAVE_MAX_RISE metros.
const CAVE_RISE := 4.0
# La loma que tapa la bóveda por fuera baja hasta el terreno en estos metros
# (cuanto más, más suave la pendiente).
const MOUND_FALL := 14.0
# Anchura de la transición del pasillo de la boca a la loma.
const MOUTH_SOFT := 6.0
# Rampa de la entrada: metros de largo desde la boca y pendiente (unos 30 grados).
const RAMP_LENGTH := 22.0
const RAMP_SLOPE := 0.6
const CAVE_MAX_RISE := 45.0
# Restos de nave que quedan de los 12 objetivos (ver _keep_wrecks).
const WRECKS_KEPT := 6
const SITE_FLAT := {"nave": 3.0, "crater": 4.0}
# Biomas: grandes zonas por ruido de baja frecuencia. Desde BIOME_START metros
# del centro empiezan a mezclarse con la llanura de polvo (el bioma inicial,
# igual que antes) y a BIOME_FULL ya mandan. BIOME_BLEND es lo ancha que es la
# franja de mezcla entre dos biomas, en unidades del ruido.
const BIOME_START := 180.0
const BIOME_FULL := 260.0
const BIOME_BLEND := 0.12
# Orden de los pesos de _biome_weights.
const BIOME_IDS := ["polvo", "oxido", "hielo", "basalto"]
const BIOME_NAMES := {
	"polvo": "Llanura de polvo", "oxido": "Desierto de óxido", "hielo": "Campo de hielo",
	"basalto": "Mesetas de basalto", "montana": "Montañas nevadas",
}
# Color del mapa de cada bioma.
const MAP_WATER := Color(0.25, 0.5, 0.85)
const BIOME_MAP_COLORS := {
	"polvo": Color(0.62, 0.58, 0.52), "oxido": Color(0.78, 0.38, 0.22), "hielo": Color(0.72, 0.88, 0.96),
	"basalto": Color(0.24, 0.25, 0.3), "montana": Color(0.93, 0.95, 1.0),
}
# Por bioma [polvo, óxido, hielo, basalto]: multiplica el color del suelo, el de
# las rocas y la cantidad de árboles. El suelo conserva TINT_KEPT del color de
# la etapa (el verde de la terraformación) donde no manda la llanura.
const GROUND_TINT := [Color(1, 1, 1), Color(1.1, 0.55, 0.36), Color(0.88, 0.98, 1.1), Color(0.5, 0.5, 0.56)]
const ROCK_TINT := [Color(1, 1, 1), Color(1.4, 0.8, 0.62), Color(0.95, 1.05, 1.2), Color(0.6, 0.6, 0.66)]
const TREE_FACTOR := [1.0, 0.35, 0.15, 0.1]
const TINT_KEPT := 0.4
# Qué sale en el suelo llano de cada bioma: probabilidad de [silicio, hierro,
# cobre, hielo]. La llanura es la de siempre.
const RESOURCE_MIX := [[0.35, 0.30, 0.20, 0.15], [0.15, 0.55, 0.20, 0.10], [0.20, 0.15, 0.10, 0.55], [0.35, 0.20, 0.35, 0.10]]
const MIX_TYPES := ["silicio", "hierro", "cobre", "hielo"]
# Mesetas de basalto: cuánto suben y entre qué valores del ruido pasan de llano a alto.
const PLATEAU_HEIGHT := 7.0
const PLATEAU_FROM := -0.1
const PLATEAU_TO := 0.3
# Por encima de esta altura el mapa pone "montaña".
const MOUNTAIN_BIOME_HEIGHT := 28.0

## Texturas del suelo. La malla lleva en UV los pesos de polvo y óxido, en UV2.x
## el de hielo (el de basalto es lo que falta hasta 1) y en UV2.y el material:
## de 0 a 1 es suelo (el valor es la cantidad de sal del salar), 2 roca y 3 nieve.
const MATERIAL_ROCK := 2.0
const MATERIAL_SNOW := 3.0
const TERRAIN_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(1.0);
// Se apaga con F4 para comparar (solo depuración).
uniform bool textured = true;
uniform float scale = 0.25;
uniform sampler2D t_polvo : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_oxido : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hielo : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_basalto : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_sal : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_roca : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_nieve : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
varying vec3 wnrm;
varying vec4 bw;
varying float mat;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	bw = vec4(UV.x, UV.y, UV2.x, max(0.0, 1.0 - UV.x - UV.y - UV2.x));
	mat = UV2.y;
}

// Muestra en dos escalas: la fina da el detalle y la grande rompe la repetición.
vec4 two_scales(sampler2D t, vec2 p) {
	vec4 a = texture(t, p * scale);
	float b = texture(t, p * scale * 0.21 + vec2(0.37, 0.61)).r;
	a.r = a.r + (b - 0.5) * 0.5;
	return a;
}

vec4 ground_sample(vec2 p) {
	vec4 s = vec4(0.0);
	if (bw.x > 0.01) { s += two_scales(t_polvo, p) * bw.x; }
	if (bw.y > 0.01) { s += two_scales(t_oxido, p) * bw.y; }
	if (bw.z > 0.01) { s += two_scales(t_hielo, p) * bw.z; }
	if (bw.w > 0.01) { s += two_scales(t_basalto, p) * bw.w; }
	s /= max(bw.x + bw.y + bw.z + bw.w, 0.001);
	// Salar: su propia textura de placas de sal.
	if (mat > 0.01) { s = mix(s, two_scales(t_sal, p), mat); }
	return s;
}

void fragment() {
	vec3 base = COLOR.rgb * mix(vec3(1.0), tint.rgb, COLOR.a);
	ALBEDO = base;
	ROUGHNESS = 1.0;
	if (textured) {
		float dist = length(wpos - CAMERA_POSITION_WORLD);
		vec3 n = normalize(wnrm);
		vec3 w = pow(abs(n), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec4 s;
		vec3 bump;
		if (mat < 1.5) {
			// Suelo: proyección desde arriba.
			s = ground_sample(wpos.xz);
			bump = vec3(s.g * 2.0 - 1.0, 0.0, s.b * 2.0 - 1.0);
		} else {
			// Roca y nieve: triplanar, para que las laderas no se estiren.
			bool snow = mat > 2.5;
			vec4 sx = snow ? two_scales(t_nieve, wpos.zy) : two_scales(t_roca, wpos.zy);
			vec4 sy = snow ? two_scales(t_nieve, wpos.xz) : two_scales(t_roca, wpos.xz);
			vec4 sz = snow ? two_scales(t_nieve, wpos.xy) : two_scales(t_roca, wpos.xy);
			s = sx * w.x + sy * w.y + sz * w.z;
			bump = w.x * vec3(0.0, sx.b * 2.0 - 1.0, sx.g * 2.0 - 1.0)
				+ w.y * vec3(sy.g * 2.0 - 1.0, 0.0, sy.b * 2.0 - 1.0)
				+ w.z * vec3(sz.g * 2.0 - 1.0, sz.b * 2.0 - 1.0, 0.0);
		}
		// De lejos el detalle se suaviza para que no haga dibujos raros.
		float near = 1.0 - smoothstep(25.0, 140.0, dist) * 0.6;
		ALBEDO = base * clamp(1.0 + (s.r - 0.5) * 2.0 * 0.8 * near, 0.3, 1.8);
		vec3 pn = normalize(n + bump * 0.7 * near);
		NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	}
}
"""

## El nodo main: crea los recursos y lleva el deshielo.
var world: Node3D
## Un solo cuerpo para todo el suelo; cada trozo cercano le añade su forma.
var body := StaticBody3D.new()
var material := ShaderMaterial.new()
var plants_visible := false:
	set(value):
		plants_visible = value
		for chunk in _chunks.values():
			if chunk["trees"]:
				chunk["trees"].visible = value
				_set_trees_solid(chunk["trees"], value)

var noise := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _ridges := FastNoiseLite.new()
var _forest := FastNoiseLite.new()
var _plateau := FastNoiseLite.new()
## Semilla de la partida (Game.world_seed): 0 es el mapa de siempre.
# Mapa maestro: regiones, cordilleras, ríos, lago y salar.
var layout := Layout.new()
var world_seed := 0
# Por trozo (Vector2i): {"center", "far", "detail", "shape", "trees", "ice",
# "site", "stage", "work", "load_ms"}. "site" es el sitio recóndito del trozo
# ({} si no tiene). "far" solo existe con el bloque abierto. "stage" es el paso
# de preparación por el que va (LOAD_STEPS = listo) y "work" lo que lleva hecho.
var _chunks := {}
# Por bloque (Vector2i): {"center", "mesh", "expanded", "ready", "dirty"}.
var _blocks := {}
# Trabajo pendiente, lo más urgente primero: ["expand", bloque] o ["load", trozo].
var _queue := []
## Para el contador F3: ms que costó preparar el último trozo y trozos listos.
var last_chunk_ms := 0.0
var loaded_chunks := 0
var _tree_meshes: Array[Mesh] = []
var _boulder_mesh: Mesh
# Vértices de la malla de las rocas grandes, para darles la misma forma al chocar.
var _boulder_hull := PackedVector3Array()
var _deco_material := StandardMaterial3D.new()
var _check_time := 0.0
var _last_pos := Vector3.ZERO
# Sitio recóndito del trozo que se está preparando.
var _avoid := {}
# Sitios recónditos por trozo (Vector2i), para excavar el terreno.
var _sites := {}
# Lo que más tardó cada clase de paso de preparación (ms, con un decaimiento
# lento): _pump lo usa para no empezar un paso que no cabe en el presupuesto.
var _step_cost := {}
# Trabajos de fondo sin recoger (id de tarea -> true) y los que ya no hacen falta
# pero hay que esperar para liberarlos. WorkerThreadPool pide esperar cada tarea.
var _tasks := {}
var _orphans := []
# Sube cada vez que se excava: un trabajo hecho con las alturas de antes no vale.
var _dig_version := 0
# Pasos hechos desde la última vez que se pidieron, para el registro de tirones
# (scripts/jank_log.gd): [etiqueta, trozo, ms].
var _step_log := []


func _init() -> void:
	noise.seed = 7
	noise.frequency = 0.02
	_hills.seed = 11
	_hills.frequency = 0.006
	_ridges.seed = 3
	_ridges.frequency = 0.004
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 4
	_forest.seed = 13
	_forest.frequency = 0.01
	_plateau.seed = 41
	_plateau.frequency = 0.012
	_apply_seed()


## Cambia las semillas de todos los ruidos según world_seed. Con 0 quedan las
## de siempre, así que las partidas viejas tienen el mismo mapa.
func _apply_seed() -> void:
	var bases := {noise: 7, _hills: 11, _ridges: 3, _forest: 13, _plateau: 41}
	for n in bases:
		n.seed = int(bases[n]) + world_seed * 101


## Prepara el mapa con el jugador en "around": todas las mallas lejanas y las
## detalladas que ya se ven.
func build(around: Vector3) -> void:
	_apply_seed()
	var shader := Shader.new()
	# El color de cada triángulo va en el vértice; el alfa dice si es suelo, que
	# se tiñe con el color de la etapa, o roca y nieve, que no cambian.
	shader.code = TERRAIN_SHADER
	material.shader = shader
	for name in ["polvo", "oxido", "hielo", "basalto", "sal", "roca", "nieve"]:
		material.set_shader_parameter("t_" + name, load("res://textures/suelo/%s.png" % name))
	_deco_material.vertex_color_use_as_albedo = true
	_deco_material.roughness = 1.0
	_build_deco_meshes()
	add_child(body)
	var count := int(WORLD_SIZE / CHUNK)
	# Primero los sitios recónditos: cambian la altura del terreno.
	_assign_sites()
	_assign_nets()
	for i in count:
		for j in count:
			var key := Vector2i(i, j)
			var center := Vector3(-WORLD_SIZE / 2.0 + (i + 0.5) * CHUNK, 0.0, -WORLD_SIZE / 2.0 + (j + 0.5) * CHUNK)
			_chunks[key] = {"center": center, "far": null, "detail": null, "shape": null, "trees": null, "ice": [],
				"site": _sites.get(key, {}), "stage": 0, "work": {}, "load_ms": 0.0}
	var blocks := ceili(float(count) / BLOCK)
	for i in blocks:
		for j in blocks:
			var size := BLOCK * CHUNK
			var center := Vector3(-WORLD_SIZE / 2.0 + (i + 0.5) * size, 0.0, -WORLD_SIZE / 2.0 + (j + 0.5) * size)
			var mesh := MeshInstance3D.new()
			mesh.mesh = _chunk_mesh(center, FAR_STEP, size)[0]
			mesh.material_override = material
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.position = center
			add_child(mesh)
			_blocks[Vector2i(i, j)] = {"center": center, "mesh": mesh, "expanded": false, "ready": false, "dirty": false}
	_update(around, INF)


## Altura del terreno en un vértice de la malla: la del ruido, salvo donde se
## ha excavado para construir (Game.digs).
func height_at(x: float, z: float, weights: Variant = null, lay: Layout = null) -> float:
	var h := _carve(x, z, _noise_height(x, z, weights, lay), lay)
	if not Game.digs.is_empty():
		var key := _vertex(x, z)
		# Solo en los vértices: entre ellos manda el ruido (pendientes).
		var on_grid := absf(-WORLD_SIZE / 2.0 + key.x * STEP - x) < 0.01 and absf(-WORLD_SIZE / 2.0 + key.y * STEP - z) < 0.01
		if on_grid and Game.digs.has(key):
			h = minf(h, float(Game.digs[key]))
	return h


## Vértice de la malla detallada más cercano al punto.
static func _vertex(x: float, z: float) -> Vector2i:
	return Vector2i(roundi((x + WORLD_SIZE / 2.0) / STEP), roundi((z + WORLD_SIZE / 2.0) / STEP))


## Rebaja hasta la altura "level" el terreno bajo un rectángulo de tamaño
## "size" (ancho, fondo) con el centro y el giro de xform, y rehace los trozos
## que cambian. Se bajan también los vértices a menos de STEP del borde para
## que ningún triángulo asome dentro.
func dig(xform: Transform3D, size: Vector2, level: float) -> void:
	# Los hilos de fondo leen Game.digs: se espera a que acaben antes de cambiarlo,
	# y lo que calcularon hasta ahora no vale (ver _dig_version).
	_wait_jobs()
	_dig_version += 1
	var half := size / 2.0 + Vector2(STEP, STEP)
	var reach := half.length()
	var c := xform.origin
	var first := _vertex(c.x - reach, c.z - reach)
	var last := _vertex(c.x + reach, c.z + reach)
	var changed := {}
	for i in range(first.x, last.x + 1):
		for j in range(first.y, last.y + 1):
			var x := -WORLD_SIZE / 2.0 + i * STEP
			var z := -WORLD_SIZE / 2.0 + j * STEP
			var local := xform.basis.inverse() * Vector3(x - c.x, 0.0, z - c.z)
			if absf(local.x) > half.x or absf(local.z) > half.y:
				continue
			var key := Vector2i(i, j)
			if height_at(x, z) <= level:
				continue
			Game.digs[key] = level
			# Un vértice del borde de un trozo es de los dos (o cuatro) trozos.
			for dx in [-0.01, 0.01]:
				for dz in [-0.01, 0.01]:
					changed[_chunk_key(x + dx, z + dz)] = true
	for key in changed:
		if _chunks.has(key):
			_rebuild_ground(key)


func _chunk_key(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x + WORLD_SIZE / 2.0) / CHUNK), floori((z + WORLD_SIZE / 2.0) / CHUNK))


## Rehace las mallas y la colisión de un trozo sin tocar lo que tiene encima.
func _rebuild_ground(key: Vector2i) -> void:
	var jank_t := Time.get_ticks_usec()
	_rebuild_ground_body(key)
	JankLog.add("terreno.rebuild_ground", jank_t)


func _rebuild_ground_body(key: Vector2i) -> void:
	var chunk: Dictionary = _chunks[key]
	var center: Vector3 = chunk["center"]
	if chunk["far"] != null:
		chunk["far"].mesh = _chunk_mesh(center, FAR_STEP)[0]
	var block: Dictionary = _blocks[_block_key(key)]
	if block["expanded"] and block["ready"]:
		# El bloque no se ve: se rehace cuando vuelva a hacer falta.
		block["dirty"] = true
	else:
		_rebuild_block(block)
	if chunk["stage"] < 6:
		# Si la malla detallada va a medias, lleva las alturas de antes: se empieza de nuevo.
		chunk["stage"] = 0
		_drop_work(chunk)
		return
	var built := _chunk_mesh(center, STEP)
	(chunk["detail"].get_child(0) as MeshInstance3D).mesh = built[0]
	if chunk["stage"] >= 7:
		chunk["shape"].shape = _concave(built[1])
	else:
		chunk["work"]["faces"] = built[1]


func _concave(faces: PackedVector3Array) -> ConcavePolygonShape3D:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


static func _block_key(key: Vector2i) -> Vector2i:
	return Vector2i(key.x / BLOCK, key.y / BLOCK)


func _rebuild_block(block: Dictionary) -> void:
	var jank_t := Time.get_ticks_usec()
	_rebuild_block_body(block)
	JankLog.add("terreno.rebuild_block", jank_t)


func _rebuild_block_body(block: Dictionary) -> void:
	block["mesh"].mesh = _chunk_mesh(block["center"], FAR_STEP, BLOCK * CHUNK)[0]
	block["dirty"] = false


func _noise_height(x: float, z: float, weights: Variant = null, lay: Layout = null) -> float:
	var map: Layout = lay if lay != null else layout
	var h := _base_height(x, z, map)
	var d := Vector2(x, z).length()
	if d <= MOUNTAIN_START:
		return h
	if d >= BIOME_START:
		var basalt: float = (weights if weights != null else _biome_weights(x, z, map))[3]
		if basalt > 0.0:
			h += basalt * PLATEAU_HEIGHT * smoothstep(PLATEAU_FROM, PLATEAU_TO, _plateau.get_noise_2d(x, z))
	# Valles de los ríos, lago y salar (aplanan) y cauces (excavan).
	var l := map.s
	var at := Layout.C_COUNT
	if l[at + Layout.F_FLAT] > 0.0:
		h = lerpf(h, l[at + Layout.F_FLAT_L], l[at + Layout.F_FLAT])
	if l[at + Layout.F_CUT] > 0.0:
		h = lerpf(h, minf(h, l[at + Layout.F_CUT_L]), l[at + Layout.F_CUT])
	return h


## Pesos de los biomas en un punto, [polvo, óxido, hielo, basalto], que suman 1.
## Cerca del centro todo es llanura de polvo.
func _biome_weights(x: float, z: float, lay: Layout = null) -> Array:
	var far := smoothstep(BIOME_START, BIOME_FULL, Vector2(x, z).length())
	if far <= 0.0:
		return [1.0, 0.0, 0.0, 0.0]
	var map: Layout = lay if lay != null else layout
	map.sample(x, z)
	var rust: float = map.s[Layout.C_RUST] * far
	var ice: float = map.s[Layout.C_ICE] * far
	var basalt: float = map.s[Layout.C_BASALT] * far
	return [1.0 - rust - basalt - ice, rust, ice, basalt]


## Bioma que manda en un punto: una de las BIOME_NAMES. Las zonas altas son
## montañas, sea cual sea el bioma de debajo.
func biome_at(x: float, z: float) -> String:
	if _noise_height(x, z) > MOUNTAIN_BIOME_HEIGHT:
		return "montana"
	return BIOME_IDS[_dominant(_biome_weights(x, z))]


func _dominant(weights: Array) -> int:
	var best := 0
	for k in weights.size():
		if weights[k] > weights[best]:
			best = k
	return best


## Mezcla de los colores de la lista según los pesos.
func _blend(list: Array, weights: Array) -> Color:
	var c := Color(0, 0, 0)
	for k in weights.size():
		c += list[k] * float(weights[k])
	return c


## Imagen del mapa de "size" x "size" píxeles con el color de cada bioma,
## sombreado por la altura. Norte (-Z) arriba.
func biome_map(size: int) -> Image:
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	for j in size:
		for i in size:
			var x := -WORLD_SIZE / 2.0 + (i + 0.5) * WORLD_SIZE / size
			var z := -WORLD_SIZE / 2.0 + (j + 0.5) * WORLD_SIZE / size
			var h := _noise_height(x, z)
			var id: String = "montana" if h > MOUNTAIN_BIOME_HEIGHT else BIOME_IDS[_dominant(_biome_weights(x, z))]
			var shade := 0.82 + 0.18 * clampf(h / 40.0, -0.5, 1.0)
			var c: Color = BIOME_MAP_COLORS[id] * shade
			# Salar, lago y ríos (con la terraformación se llenan de agua).
			if layout.salt_amount(x, z) > 0.5:
				c = Color(0.93, 0.93, 0.9)
			elif Vector2(x - Layout.LAKE.x, z - Layout.LAKE.y).length() < Layout.LAKE_RADIUS * 1.1 \
					or layout.river_surface(x, z, 1.4) > -INF:
				c = MAP_WATER
			image.set_pixel(i, j, Color(c.r, c.g, c.b))
	return image


## Altura sin biomas ni sitios: ruido de detalle más el mapa maestro (cordilleras,
## volcán, cuenca, polo). Hasta MOUNTAIN_START del centro es solo el ruido.
func _base_height(x: float, z: float, lay: Layout = null) -> float:
	var h := noise.get_noise_2d(x, z) * HEIGHT
	var wild := smoothstep(MOUNTAIN_START, MOUNTAIN_FULL, Vector2(x, z).length())
	if Vector2(x, z).length() <= MOUNTAIN_START:
		return h
	var map: Layout = lay if lay != null else layout
	map.sample(x, z)
	var hills := (_hills.get_noise_2d(x, z) * 0.5 + 0.5) * HILL_HEIGHT
	# Junto al borde siempre hay montañas, que hacen de muro.
	var edge := smoothstep(WORLD_SIZE / 2.0 - EDGE_WALL, WORLD_SIZE / 2.0 - 10.0, maxf(absf(x), absf(z)))
	var peak := maxf(map.s[Layout.C_PEAK], edge * MOUNTAIN_HEIGHT)
	h += wild * hills + map.s[Layout.C_ADD] + edge * EDGE_HEIGHT
	if peak > 0.0:
		var ridge := clampf((_ridges.get_noise_2d(x, z) + 0.8) / 1.8, 0.0, 1.0)
		h += peak * (0.3 + 0.7 * pow(ridge, 1.5))
	return h


func _process(delta: float) -> void:
	var jank_t := Time.get_ticks_usec()
	_process_body(delta)
	JankLog.add("terreno._process", jank_t)


func _process_body(delta: float) -> void:
	if world == null or world.player == null:
		return
	var pos: Vector3 = world.player.global_position
	_check_time -= delta
	if _check_time <= 0.0:
		_check_time = 0.25
		_scan(pos)
	_pump(BUILD_BUDGET_MS)


## Pone al día lo que se ve de cada bloque y cada trozo, borra lo que queda
## lejos y apunta en la cola lo que hay que preparar, lo más cercano primero.
func _update(pos: Vector3, budget_ms: float) -> void:
	_scan(pos)
	_pump(budget_ms)


func _scan(pos: Vector3) -> void:
	var jank_t := Time.get_ticks_usec()
	_scan_body(pos)
	JankLog.add("terreno.scan", jank_t)


func _scan_body(pos: Vector3) -> void:
	var work := []
	for key in _blocks:
		var block: Dictionary = _blocks[key]
		var d := _rect_distance(block["center"], BLOCK * CHUNK / 2.0, pos)
		if not block["expanded"] and d < EXPAND_RANGE:
			block["expanded"] = true
			block["ready"] = false
		elif block["expanded"] and d > COLLAPSE_RANGE and _collapse(block, key):
			continue
		if block["expanded"] and not block["ready"]:
			work.append([d - 1000.0, ["expand", key]])
	for key in _chunks:
		var chunk: Dictionary = _chunks[key]
		var d := _rect_distance(chunk["center"], CHUNK / 2.0, pos)
		if chunk["stage"] < LOAD_STEPS and d < LOAD_RANGE and _blocks[_block_key(key)]["expanded"]:
			work.append([d, ["load", key]])
		elif chunk["detail"] != null and d > UNLOAD_RANGE:
			_unload(key)
		_show(key, d)
	work.sort_custom(func(a, b): return a[0] < b[0])
	_queue.clear()
	for entry in work:
		_queue.append(entry[1])
	_last_pos = pos


## Qué malla se ve en un trozo: la detallada si está lista y cerca; si no, la
## lejana (la del bloque mientras este no esté abierto).
func _show(key: Vector2i, d: float) -> void:
	var chunk: Dictionary = _chunks[key]
	var block: Dictionary = _blocks[_block_key(key)]
	var open: bool = block["expanded"] and block["ready"]
	var near: bool = open and chunk["stage"] >= LOAD_STEPS and d < NEAR_RANGE
	if chunk["far"] != null:
		chunk["far"].visible = not near
	if chunk["detail"] != null:
		chunk["detail"].visible = near and chunk["stage"] >= LOAD_STEPS


## Cierra un bloque abierto y vuelve a dibujarlo entero. false si algún trozo
## suyo sigue con la malla detallada.
func _collapse(block: Dictionary, key: Vector2i) -> bool:
	var jank_t := Time.get_ticks_usec()
	var result := _collapse_body(block, key)
	JankLog.add("terreno.collapse", jank_t)
	return result


func _collapse_body(block: Dictionary, key: Vector2i) -> bool:
	for i in BLOCK:
		for j in BLOCK:
			var chunk_key := key * BLOCK + Vector2i(i, j)
			if _chunks.has(chunk_key) and _chunks[chunk_key]["detail"] != null:
				return false
	if block["dirty"]:
		_rebuild_block(block)
	block["mesh"].visible = true
	block["expanded"] = false
	block["ready"] = false
	for i in BLOCK:
		for j in BLOCK:
			var chunk: Dictionary = _chunks.get(key * BLOCK + Vector2i(i, j), {})
			if chunk.is_empty():
				continue
			chunk["stage"] = 0
			_drop_work(chunk)
			if chunk["far"] != null:
				chunk["far"].queue_free()
				chunk["far"] = null
	return true


## Hace trabajo de la cola sin pasar de budget_ms milisegundos. Antes de cada
## paso se mira cuánto suele tardar (_step_cost): si no cabe en lo que queda del
## presupuesto se deja para el siguiente fotograma. Siempre se hace al menos uno
## por llamada, para que la cola avance. Un paso que espera a un trabajo de fondo
## no se hace: se sigue con el siguiente de la cola. Con INF se vacía la cola
## entera, esperando a los trabajos de fondo si hace falta.
func _pump(budget_ms: float) -> void:
	_reap()
	var block := is_inf(budget_ms)
	var start := Time.get_ticks_usec()
	var done := false
	var at := 0
	while at < _queue.size():
		var spent := (Time.get_ticks_usec() - start) / 1000.0
		var task: Array = _queue[at]
		var label := _task_label(task)
		if spent > budget_ms or (done and spent + float(_step_cost.get(label, 0.0)) > budget_ms):
			return
		var t := Time.get_ticks_usec()
		var ran := true
		var finished := false
		if task[0] == "expand":
			_expand_step(task[1])
			finished = _blocks[task[1]]["ready"]
		else:
			ran = _load_step(task[1], block)
			finished = _chunks[task[1]]["stage"] >= LOAD_STEPS
		if not ran:
			at += 1
			continue
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		_step_cost[label] = maxf(ms, float(_step_cost.get(label, 0.0)) * 0.9)
		if _step_log.size() < 256: # sin registro de tirones no se vacía
			_step_log.append([label, task[1], ms])
		done = true
		if finished:
			_queue.remove_at(at)


## Clase de un paso de la cola, para saber cuánto suele tardar: "expand", o el
## paso de preparación del trozo (los de sitio y galerías dependen del sitio).
func _task_label(task: Array) -> String:
	if task[0] == "expand":
		return "expand"
	var chunk: Dictionary = _chunks[task[1]]
	var stage := int(chunk["stage"])
	if stage < 10:
		return "paso %d" % stage
	var site: Dictionary = chunk["site"]
	if site.is_empty():
		return "paso %d" % (10 if stage == 10 else 11)
	return "paso %s %d" % [String(site["type"]) + ("_big" if site.get("big", false) else ""), mini(stage, 13)]


## Lo que más tardó cada clase de paso (ms), para el resumen del recorrido.
func step_costs() -> Dictionary:
	return _step_cost.duplicate()


## Pasos de preparación hechos desde la última llamada ([etiqueta, trozo, ms]).
func take_steps() -> Array:
	var steps := _step_log
	_step_log = []
	return steps


## Hace la malla lejana de un trozo del bloque que falte; con todas hechas el
## bloque se esconde.
func _expand_step(key: Vector2i) -> void:
	var block: Dictionary = _blocks[key]
	for i in BLOCK:
		for j in BLOCK:
			var chunk_key := key * BLOCK + Vector2i(i, j)
			if not _chunks.has(chunk_key) or _chunks[chunk_key]["far"] != null:
				continue
			var chunk: Dictionary = _chunks[chunk_key]
			var far := MeshInstance3D.new()
			far.mesh = _chunk_mesh(chunk["center"], FAR_STEP)[0]
			far.material_override = material
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			far.position = chunk["center"]
			add_child(far)
			chunk["far"] = far
			return
	block["ready"] = true
	block["mesh"].visible = false
	if block["dirty"]:
		_rebuild_block(block)


## Distancia en horizontal del punto al borde de un cuadrado (0 si está dentro).
func _rect_distance(c: Vector3, half: float, pos: Vector3) -> float:
	var dx := maxf(0.0, absf(pos.x - c.x) - half)
	var dz := maxf(0.0, absf(pos.z - c.z) - half)
	return Vector2(dx, dz).length()


## Prepara un trozo de golpe (al empezar y al teletransportarse).
func _load(key: Vector2i) -> void:
	while _chunks[key]["stage"] < LOAD_STEPS:
		_load_step(key, true)


## Un paso de la preparación de un trozo. Cada uno es corto para repartir el
## trabajo en varios fotogramas; entre pasos el trozo no se ve.
## Con "block" espera a los trabajos de fondo; sin él, si el paso depende de uno
## que no ha acabado no hace nada. Devuelve false si no se pudo hacer el paso.
func _load_step(key: Vector2i, block := false) -> bool:
	var chunk: Dictionary = _chunks[key]
	var center: Vector3 = chunk["center"]
	var work: Dictionary = chunk["work"]
	var t := Time.get_ticks_usec()
	var cells := int(CHUNK / STEP)
	match int(chunk["stage"]):
		0:
			if Game.threaded_loading:
				if not _start_jobs(chunk, block):
					return false
			else:
				work["mesh"] = _mesh_start(center, STEP, CHUNK)
				_mesh_heights(work["mesh"], cells / 2)
			chunk["load_ms"] = 0.0
		1:
			if work.has("job"):
				var job: Dictionary = work["job"]
				if not _job_done(job, block):
					return false
				work.erase("job")
				_release(job)
				if job["version"] != _dig_version:
					# Se ha excavado mientras se calculaba: se empieza de nuevo.
					_drop_work(chunk)
					chunk["stage"] = 0
					chunk["work"] = {}
					return true
				work["built"] = job["res"]["built"]
			elif work.has("mesh"):
				_mesh_heights(work["mesh"], cells + 1)
		2:
			if work.has("mesh"):
				_mesh_rows(work["mesh"], cells / 3)
		3:
			if work.has("mesh"):
				_mesh_rows(work["mesh"], cells * 2 / 3)
		4:
			if work.has("mesh"):
				_mesh_rows(work["mesh"], cells)
		5:
			var built: Array
			if work.has("built"):
				built = [_arrays_mesh(work["built"][0]), work["built"][1]]
				work.erase("built")
			else:
				built = _mesh_finish(work["mesh"])
				work.erase("mesh")
			work["faces"] = built[1]
			var detail := Node3D.new()
			detail.position = center
			detail.visible = false
			var mesh_instance := MeshInstance3D.new()
			mesh_instance.mesh = built[0]
			mesh_instance.material_override = material
			# El suelo no proyecta sombra: las sombras son para lo que hay encima.
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			detail.add_child(mesh_instance)
			add_child(detail)
			chunk["detail"] = detail
		6:
			var collision := CollisionShape3D.new()
			collision.shape = _concave(work["faces"])
			collision.position = center
			body.add_child(collision)
			chunk["shape"] = collision
			work.erase("faces")
			# La misma semilla para cada trozo: al volver, todo está en el mismo sitio.
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(key) + world_seed * 7919
			work["rng"] = rng
		7:
			# Lo demás no se pone dentro del sitio recóndito, pero se sortea igual
			# para que no cambie de sitio respecto a antes.
			_avoid = chunk["site"]
			chunk["trees"] = _plant_trees(chunk["detail"], center, work["rng"])
			_avoid = {}
		8:
			if not _is_start(center):
				_avoid = chunk["site"]
				_place_boulders(chunk["detail"], center, work["rng"])
				_avoid = {}
		9:
			if not _is_start(center):
				_avoid = chunk["site"]
				_place_resources(chunk, chunk["detail"], center, work["rng"])
				_avoid = {}
		10:
			_build_site(chunk, chunk["detail"], key, work, 0, block)
		11:
			_build_site(chunk, chunk["detail"], key, work, 1, block)
		12:
			if not _build_site(chunk, chunk["detail"], key, work, 2, block):
				return false
		_:
			# Galerías de la cueva, a trozos; en el último paso se acaban sí o sí.
			if not _build_site(chunk, chunk["detail"], key, work, int(chunk["stage"]) - 10, block):
				return false
			if chunk["stage"] >= LOAD_STEPS - 1:
				work.clear()
	chunk["stage"] += 1
	chunk["load_ms"] += (Time.get_ticks_usec() - t) / 1000.0
	if chunk["stage"] >= LOAD_STEPS:
		loaded_chunks += 1
		last_chunk_ms = chunk["load_ms"]
		_show(key, _rect_distance(center, CHUNK / 2.0, _last_pos))
	return true


## Cuántos trabajos de fondo a la vez: dejan libres un par de núcleos para el
## dibujo y el juego.
func _max_jobs() -> int:
	return clampi(OS.get_processor_count() - 2, 1, MAX_JOBS_CAP)


## Cuántos trabajos de fondo siguen calculando.
func _busy_jobs() -> int:
	var busy := 0
	for id in _tasks:
		if not WorkerThreadPool.is_task_completed(id):
			busy += 1
	return busy


## Empieza el cálculo del trozo (y de las galerías de su cueva) en hilos de
## fondo. Con "block" lo hace ahora mismo en este hilo. false si ya hay
## demasiados trabajos en marcha.
func _start_jobs(chunk: Dictionary, block: bool) -> bool:
	if not block and _busy_jobs() >= _max_jobs():
		return false
	var work: Dictionary = chunk["work"]
	var res := {}
	work["job"] = _spawn(_job_chunk.bind(res, chunk["center"]), res, block)
	var site: Dictionary = chunk["site"]
	if not site.is_empty() and String(site["type"]) == "cueva" and site.has("net"):
		var pos: Vector3 = site["pos"]
		var net_res := {}
		var pal := Sites.palette(String(site["kind"]))
		var seed_value := hash([roundi(pos.x), roundi(pos.z), "malla"])
		work["net_job"] = _spawn(_job_net.bind(net_res, site["net"], pal, seed_value), net_res, block)
		work["net_threaded"] = true
	if block:
		# Ya está hecho: el paso siguiente lo recoge sin esperar.
		work["built"] = res["built"]
		work.erase("job")
	return true


## Lanza "call" en un hilo de fondo (o lo hace ya con "block"). Devuelve el
## trabajo: {"id" (-1 si ya está hecho), "res" (donde deja el resultado), "version"}.
func _spawn(call: Callable, res: Dictionary, block: bool) -> Dictionary:
	if block:
		call.call()
		return {"id": -1, "res": res, "version": _dig_version}
	var id := WorkerThreadPool.add_task(call, false, "terreno")
	_tasks[id] = true
	return {"id": id, "res": res, "version": _dig_version}


## true si el trabajo ha acabado; con "block" espera a que acabe.
func _job_done(job: Dictionary, block: bool) -> bool:
	var id: int = job["id"]
	if id < 0:
		return true
	if block:
		while not WorkerThreadPool.is_task_completed(id):
			OS.delay_usec(200)
	return WorkerThreadPool.is_task_completed(id)


## Libera un trabajo acabado (WorkerThreadPool pide esperar a cada tarea).
func _release(job: Dictionary) -> void:
	var id: int = job["id"]
	if id >= 0:
		WorkerThreadPool.wait_for_task_completion(id)
		_tasks.erase(id)


## Deja de hacer falta el trabajo de un trozo (se descarta o se rehace).
func _drop_work(chunk: Dictionary) -> void:
	var work: Dictionary = chunk["work"]
	for name in ["job", "net_job"]:
		if work.has(name) and int(work[name]["id"]) >= 0:
			_orphans.append(work[name]["id"])
	chunk["work"] = {}


## Libera los trabajos descartados que ya han acabado.
func _reap() -> void:
	var i := 0
	while i < _orphans.size():
		var id: int = _orphans[i]
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
			_orphans.remove_at(i)
		else:
			i += 1


func _exit_tree() -> void:
	_wait_jobs()


## Espera a que acaben todos los trabajos en marcha (antes de tocar lo que leen).
func _wait_jobs() -> void:
	for id in _tasks:
		while not WorkerThreadPool.is_task_completed(id):
			OS.delay_usec(200)


## Cálculo de la malla de un trozo, en un hilo de fondo: solo toca datos. Cada
## hilo usa su propia copia del mapa maestro, que guarda el último punto leído.
func _job_chunk(res: Dictionary, center: Vector3) -> void:
	var st := _mesh_start(center, STEP, CHUNK, layout.fork())
	_mesh_heights(st, st["cells"] + 1)
	_mesh_rows(st, st["cells"])
	res["built"] = _mesh_arrays(st)


## Cálculo del campo y los triángulos de las galerías de una cueva, en un hilo de fondo.
func _job_net(res: Dictionary, net: Dictionary, pal: Dictionary, seed_value: int) -> void:
	var state := CaveKit.begin(net, pal, seed_value)
	while not CaveKit.step(state, 1000000):
		pass
	res["state"] = state


func _is_start(center: Vector3) -> bool:
	return absf(center.x) < START_AREA / 2.0 + CHUNK / 2.0 and absf(center.z) < START_AREA / 2.0 + CHUNK / 2.0


## Pone los sitios del mapa maestro, a lo sumo uno por trozo (el terreno de
## cada uno se excava dentro de su trozo). Cada objetivo de world_layout se
## busca en los trozos de alrededor, el más cercano primero, hasta que cabe.
## Siempre sale igual. Se mira con la altura del ruido, antes de excavar.
func _assign_sites() -> void:
	_sites = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 987654321
	for target in layout.site_targets():
		var site := _find_site(target, rng)
		if site.is_empty():
			continue
		_sites[_chunk_key(site["pos"].x, site["pos"].z)] = site
	_keep_wrecks()


## Las galerías de cada cueva, calculadas con el mapa ya excavado por los
## sitios (pero sin lo que haya cavado el jugador, para que salgan siempre
## igual). Se guardan en site["net"].
func _assign_nets() -> void:
	var claimed := []
	var height := func(x: float, z: float) -> float: return _carve(x, z, _noise_height(x, z))
	var id := 0
	for key in _sites:
		var site: Dictionary = _sites[key]
		if site["type"] != "cueva":
			continue
		var net := CaveKit.generate(site, id, world_seed, height, claimed)
		id += 1
		if not net.is_empty():
			site["net"] = net
	_mark_refuge()


## El refugio de la tripulación: el tubo de lava con galerías (y caverna al fondo)
## más cercano al salar. Sale siempre igual; no toca nada de lo demás.
func _mark_refuge() -> void:
	var best = null
	var best_dist := INF
	for key in _sites:
		var site: Dictionary = _sites[key]
		if site["type"] != "cueva" or site["kind"] != "lava" or not site.has("net"):
			continue
		var has_cavern := false
		for pc: Dictionary in site["net"]["pieces"]:
			if pc["kind"] == "caverna" and not (pc["hall"] as PackedFloat32Array).is_empty():
				has_cavern = true
		var d := Vector2(site["pos"].x, site["pos"].z).distance_to(layout.SALT)
		if has_cavern and d < best_dist:
			best_dist = d
			best = site
	if best != null:
		best["refuge"] = true


## Los 12 objetivos de resto se generan y colocan siempre igual (si se
## quitaran de la lista cambiaría el consumo del generador al azar y se
## moverían las cuevas y los cráteres que vienen después); aquí se descartan
## los que sobran, se reparten los que quedan por la estela y se giran con la
## X en su dirección. "wreck" es el puesto: 0 el más lejano de la nave.
func _keep_wrecks() -> void:
	var ship: Vector2 = layout.SHIP
	var found := []
	for key in _sites:
		var site: Dictionary = _sites[key]
		if site["type"] == "nave" and site["kind"] == "resto":
			found.append(key)
	found.sort_custom(func(a, b): return Vector2(_sites[a]["pos"].x, _sites[a]["pos"].z).distance_to(ship) < Vector2(_sites[b]["pos"].x, _sites[b]["pos"].z).distance_to(ship))
	var kept := []
	if found.size() <= WRECKS_KEPT:
		kept = found.duplicate()
	else:
		for n in WRECKS_KEPT:
			kept.append(found[int((n + 0.5) * found.size() / WRECKS_KEPT)])
	for key in found:
		if not key in kept:
			_sites.erase(key)
	var trail: Vector2 = (layout.SHIP_TRAIL_END - ship).normalized()
	var along := atan2(-trail.y, trail.x)
	for n in kept.size():
		var site: Dictionary = _sites[kept[n]]
		site["wreck"] = kept.size() - 1 - n
		# Giro de antes (0 a TAU) convertido en +-30 grados alrededor de la estela.
		site["rot"] = along + (float(site["rot"]) / TAU - 0.5) * PI / 3.0


func _find_site(target: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var type: String = target["type"]
	var big: bool = target["kind"] == "principal"
	var radius: float = BIG_SHIP_RADIUS if big else float(Sites.RADIUS[type])
	var margin := radius + 2.0
	var at: Vector2 = target["at"]
	# Trozos a menos de SITE_SEARCH del objetivo, los más cercanos primero.
	var options := []
	var first := _chunk_key(at.x - SITE_SEARCH, at.y - SITE_SEARCH)
	var last := _chunk_key(at.x + SITE_SEARCH, at.y + SITE_SEARCH)
	for i in range(first.x, last.x + 1):
		for j in range(first.y, last.y + 1):
			var key := Vector2i(i, j)
			if i < 0 or j < 0 or i >= int(WORLD_SIZE / CHUNK) or j >= int(WORLD_SIZE / CHUNK) or _sites.has(key):
				continue
			var c := Vector2(-WORLD_SIZE / 2.0 + (i + 0.5) * CHUNK, -WORLD_SIZE / 2.0 + (j + 0.5) * CHUNK)
			if c.distance_to(at) <= SITE_SEARCH:
				options.append([c.distance_to(at), c])
	options.sort_custom(func(p, q): return p[0] < q[0])
	if big:
		return _find_main_ship(options, rng, radius, target)
	for option in options:
		var c: Vector2 = option[1]
		var room := CHUNK / 2.0 - margin
		for n in SITE_TRIES:
			var x := c.x + rng.randf_range(-room, room)
			var z := c.y + rng.randf_range(-room, room)
			var rot := rng.randf_range(0.0, TAU)
			var site := {}
			match type:
				"cueva":
					site = _cave_site(x, z)
				"nave":
					if _flat(x, z, Sites.RADIUS[type], SITE_FLAT[type]):
						site = {"pos": Vector3(x, _noise_height(x, z), z), "rot": rot}
				"crater":
					# El fondo del cráter tiene que quedar por encima del agua.
					if _flat(x, z, Sites.RADIUS[type], SITE_FLAT[type]) and _noise_height(x, z) - Sites.CRATER_DEPTH > DRY_LEVEL + 0.5:
						site = {"pos": Vector3(x, _noise_height(x, z) - Sites.CRATER_DEPTH, z), "rot": rot}
			if not site.is_empty():
				site["type"] = type
				site["kind"] = target["kind"]
				return site
	return {}


## La nave principal: de los primeros trozos cerca del objetivo, el sitio con
## el suelo más llano que quede seco.
func _find_main_ship(options: Array, rng: RandomNumberGenerator, radius: float, target: Dictionary) -> Dictionary:
	var best := {}
	var best_spread := INF
	var room := CHUNK / 2.0 - radius - 2.0
	for option in options.slice(0, 8):
		var c: Vector2 = option[1]
		for n in 16:
			var x := c.x + rng.randf_range(-room, room)
			var z := c.y + rng.randf_range(-room, room)
			var spread := _spread(x, z, radius)
			if spread < best_spread and _spread_low(x, z, radius) >= DRY_LEVEL + 0.5:
				best_spread = spread
				best = {"type": "nave", "kind": target["kind"], "pos": Vector3(x, _noise_height(x, z), z),
					"rot": rng.randf_range(0.0, TAU), "radius": radius, "big": true}
	return best


## Diferencia de altura (alto - bajo) en un círculo de radio "radius".
func _spread(x: float, z: float, radius: float) -> float:
	var low := INF
	var high := -INF
	for k in 9:
		var p := Vector2(x, z) if k == 8 else Vector2(x, z) + Vector2.from_angle(k * TAU / 8.0) * radius
		var h := _noise_height(p.x, p.y)
		low = minf(low, h)
		high = maxf(high, h)
	return high - low


func _spread_low(x: float, z: float, radius: float) -> float:
	var low := INF
	for k in 9:
		var p := Vector2(x, z) if k == 8 else Vector2(x, z) + Vector2.from_angle(k * TAU / 8.0) * radius
		low = minf(low, _noise_height(p.x, p.y))
	return low


## Cueva metida en la ladera de una montaña: la boca mira cuesta abajo y
## detrás el terreno sube al menos CAVE_RISE metros, así que la bóveda queda
## dentro de la montaña. {} si en (x, z) no hay ladera que sirva.
func _cave_site(x: float, z: float) -> Dictionary:
	var dx := _noise_height(x + 2.0, z) - _noise_height(x - 2.0, z)
	var dz := _noise_height(x, z + 2.0) - _noise_height(x, z - 2.0)
	var downhill := -Vector2(dx, dz)
	if downhill.length() < 0.01:
		return {}
	var rot := atan2(downhill.x, downhill.y)
	var basis := Basis(Vector3.UP, rot)
	var dims := Sites.cave_dims(x, z, world_seed)
	var r: float = dims["r"]
	var elong: float = dims["elong"]
	var at := func(local: Vector3) -> float:
		var p := Vector3(x, 0, z) + basis * local
		return _noise_height(p.x, p.z)
	var floor_y: float = at.call(Vector3(0, 0, r * 0.9))
	var back: float = at.call(Vector3(0, 0, -r * elong))
	if floor_y < DRY_LEVEL + 0.5 or back - floor_y < CAVE_RISE or back - floor_y > CAVE_MAX_RISE:
		return {}
	# A los lados el suelo no puede quedar por debajo del borde de la bóveda.
	for side in [-1.0, 1.0]:
		if at.call(Vector3(side * r, 0, 0)) < floor_y - 2.0:
			return {}
	# Y al final de la rampa de la entrada tiene que llegar al suelo.
	if at.call(Vector3(0, 0, r + RAMP_LENGTH)) < floor_y - RAMP_LENGTH * RAMP_SLOPE:
		return {}
	return {"pos": Vector3(x, floor_y - 0.2, z), "rot": rot, "r": r, "h": dims["h"], "elong": elong}


## true si la diferencia de altura en un círculo de radio "radius" no pasa de "flat".
func _flat(x: float, z: float, radius: float, flat: float) -> bool:
	var low := INF
	var high := -INF
	for k in 9:
		var p := Vector2(x, z) if k == 8 else Vector2(x, z) + Vector2.from_angle(k * TAU / 8.0) * radius
		var h := _noise_height(p.x, p.y)
		low = minf(low, h)
		high = maxf(high, h)
	return high - low <= flat and low >= DRY_LEVEL + 0.5


## Altura del terreno con lo que cambia el sitio recóndito del trozo: la
## cueva excava su suelo y un pasillo hasta la boca; el cráter hunde el
## centro y levanta un borde.
func _carve(x: float, z: float, h: float, lay: Layout = null) -> float:
	var site: Dictionary = _sites.get(_chunk_key(x, z), {})
	if site.is_empty():
		return h
	var pos: Vector3 = site["pos"]
	match String(site["type"]):
		"cueva":
			var local := Basis(Vector3.UP, -float(site["rot"])) * Vector3(x - pos.x, 0.0, z - pos.z)
			var r: float = site.get("r", Sites.CAVE_RADIUS)
			var cave_h: float = site.get("h", Sites.CAVE_HEIGHT)
			var elong: float = site.get("elong", 1.0)
			var mouth := Sites.MOUTH_HALF * r / Sites.CAVE_RADIUS
			# Distancia al centro con el fondo alargado.
			var d := Vector2(local.x, local.z / (elong if local.z < 0.0 else 1.0)).length()
			# Delante de la boca no hay montaña: queda un pasillo hasta fuera,
			# con los lados suaves.
			var front := 0.0
			if local.z > 0.0:
				front = 1.0 - smoothstep(mouth, mouth + MOUTH_SOFT, absf(local.x))
			# Alrededor, una loma tan alta como la bóveda de fuera la tapa
			# aunque la ladera sea suave; luego baja poco a poco hasta el terreno.
			# Delante, en el pasillo de la boca, solo hasta algo más allá de la sala
			# (después empieza la rampa); a los lados, hasta pasada la roca.
			var inner := lerpf(r + Sites.ROCK * 0.6, r * 1.1, front)
			var mound := pos.y + (cave_h + Sites.ROCK * 0.9) * smoothstep(inner, inner + 3.0, d)
			mound = lerpf(mound, h, smoothstep(r + Sites.ROCK + 2.0, r + Sites.ROCK + 2.0 + MOUND_FALL, d))
			h = maxf(h, lerpf(mound, h, front))
			# Dentro, el suelo se excava hasta el de la cueva, algo más allá de
			# la bóveda para que la pared de tierra no asome por dentro.
			if d < inner:
				return minf(h, pos.y)
			# Delante, una rampa hasta la boca: se excava lo que sobra y se
			# rellena lo que falta para que se pueda subir andando.
			# La rampa va en línea recta desde la boca hasta la altura que tiene
			# el terreno al final, así no tiene escalones.
			if local.z > 0.0:
				var end := Vector3(pos.x, 0.0, pos.z) + Basis(Vector3.UP, float(site["rot"])) * Vector3(0, 0, r + RAMP_LENGTH)
				var end_y := clampf(_noise_height(end.x, end.z, null, lay), pos.y - RAMP_LENGTH * RAMP_SLOPE, pos.y)
				var ramp := lerpf(pos.y, end_y, clampf((local.z - r) / RAMP_LENGTH, 0.0, 1.0))
				var weight := front * (1.0 - smoothstep(r + RAMP_LENGTH - 3.0, r + RAMP_LENGTH + 2.0, local.z))
				return lerpf(h, ramp, weight)
			return h
		"nave":
			if not site.get("big", false):
				return h
			# La nave principal: el suelo bajo el casco es un plano paralelo a su
			# eje, medio metro enterrado, con un caballón a los lados y fundido
			# con el terreno de alrededor.
			var local := Basis(Vector3.UP, -float(site["rot"])) * Vector3(x - pos.x, 0.0, z - pos.z)
			var dx := maxf(maxf(ShipKit.FOOT_X0 - local.x, local.x - ShipKit.FOOT_X1), 0.0)
			var dz := maxf(absf(local.z) - ShipKit.FOOT_HALF, 0.0)
			var away := Vector2(dx, dz).length()
			var berm := smoothstep(0.0, 0.8, away) * (1.0 - smoothstep(1.2, 3.2, away))
			var plane: float = pos.y + ShipKit.ground_rel(local.x) + berm
			return lerpf(h, plane, 1.0 - smoothstep(2.0, 8.0, away))
		"crater":
			var d := Vector2(x - pos.x, z - pos.z).length()
			var rc := Sites.CRATER_RADIUS
			if d > rc + 8.0:
				return h
			# Perfil de coseno: la pendiente no pasa de unos 40 grados y se
			# puede salir andando.
			var bowl := Sites.CRATER_DEPTH * (0.5 + 0.5 * cos(PI * d / rc)) if d < rc else 0.0
			var rim := Sites.CRATER_RIM * exp(-pow((d - rc - 1.0) / 3.0, 2.0))
			return h - bowl + rim
	return h


## Construye el sitio recóndito del trozo. Cuevas y restos de nave son lo más
## caro de un trozo y se hacen en dos pasos (part 0 y 1) para no pasar del
## presupuesto de un fotograma, y la nave principal en tres (0, 1 y 2); el
## resto de sitios se hace entero en el 0.
func _build_site(chunk: Dictionary, detail: Node3D, key: Vector2i, work: Dictionary, part: int, block := false) -> bool:
	var site: Dictionary = chunk["site"]
	if site.is_empty():
		return true
	var kind := String(site["type"])
	var big: bool = kind == "nave" and site.get("big", false)
	if part >= 1 and kind != "cueva" and kind != "nave":
		return true
	if part >= 2 and not big and kind != "cueva":
		return true
	# La nave principal acaba en el paso 2; los pasos de galerías (3 en adelante)
	# no son suyos y ya no tiene el estado de la preparación.
	if part >= 3 and kind == "nave":
		return true
	if kind == "cueva" and part >= 2:
		return _build_cave_net(chunk, detail, site, work, part >= LOAD_STEPS - 10 - 1, block)
	var id := "%s_%d_%d" % [kind, key.x, key.y]
	if part == 0:
		var first := RandomNumberGenerator.new()
		first.seed = hash([key.x, key.y, "contenido"]) + world_seed * 1299709
		work["site_rng"] = first
	var rng: RandomNumberGenerator = work["site_rng"]
	var node: Node3D
	match kind:
		"cueva":
			if part == 0:
				work["site_state"] = Sites.cave_shell(world, site, chunk["center"], id, _boulder_mesh, rng)
				return true
			node = Sites.cave_contents(work["site_state"])
		"nave":
			if big:
				if part == 0:
					work["site_state"] = ShipKit.begin(world, site["pos"], site["rot"], chunk["center"], id, rng)
					return true
				if part == 1:
					ShipKit.middle(work["site_state"])
					return true
				node = ShipKit.finish(work["site_state"])
			elif part == 0:
				work["site_state"] = WreckKit.begin(world, int(site.get("wreck", 0)), site["pos"], site["rot"], chunk["center"], id, rng)
				return true
			else:
				node = WreckKit.finish(work["site_state"], int(site.get("wreck", 0)))
		"crater":
			node = Sites.crater(world, site["pos"], site["rot"], chunk["center"], _boulder_mesh, rng)
	work.erase("site_state")
	detail.add_child(node)
	return true


## Un paso de las galerías de la cueva del trozo. Con hilos de fondo, la malla
## ya se calcula aparte desde el primer paso: aquí se espera a que acabe y se
## crean en pasos distintos la malla, la colisión y las luces. Sin ellos, saca
## la malla a trozos y, cuando está, la pone en el trozo. Con "finish" no se
## deja para luego. false si hay que esperar a un trabajo de fondo.
func _build_cave_net(chunk: Dictionary, detail: Node3D, site: Dictionary, work: Dictionary, finish: bool, block: bool) -> bool:
	if not site.has("net") or work.get("net_done", false):
		return true
	var pos: Vector3 = site["pos"]
	if work.has("net_threaded"):
		if not work.has("net_state"):
			var job: Dictionary = work["net_job"]
			if not _job_done(job, block):
				return false
			work.erase("net_job")
			_release(job)
			work["net_state"] = job["res"]["state"]
			return true
		var state: Dictionary = work["net_state"]
		if not work.has("net_root"):
			work["net_root"] = CaveKit.finish_mesh(state, pos - chunk["center"])
		elif not work.get("net_collision", false):
			CaveKit.finish_collision(state, work["net_root"])
			work["net_collision"] = true
		else:
			CaveKit.finish_extras(state, work["net_root"])
			detail.add_child(work["net_root"])
			work.erase("net_root")
			work.erase("net_state")
			work["net_done"] = true
		return true
	if not work.has("net_state"):
		work["net_state"] = CaveKit.begin(site["net"], Sites.palette(String(site["kind"])), hash([roundi(pos.x), roundi(pos.z), "malla"]))
	var state: Dictionary = work["net_state"]
	if not CaveKit.step(state, 1000000 if finish else CAVE_STEP_US):
		return true
	detail.add_child(CaveKit.finish(state, pos - chunk["center"]))
	work.erase("net_state")
	work["net_done"] = true
	return true


## Prepara ya los trozos que se ven desde pos, sin repartirlo en fotogramas.
func load_around(pos: Vector3) -> void:
	_update(pos, INF)


## true si el punto está dentro del casco de la nave principal.
func ship_at(pos: Vector3) -> bool:
	var key := _chunk_key(pos.x, pos.z)
	if not _chunks.has(key):
		return false
	var site: Dictionary = _chunks[key]["site"]
	if site.is_empty() or site["type"] != "nave" or not site.get("big", false):
		return false
	return ShipKit.inside(Basis(Vector3.UP, -float(site["rot"])) * (pos - site["pos"]))


## true si el punto está dentro de una cueva: el vestíbulo o sus galerías, que
## pueden asomar a los trozos de al lado.
func cave_at(pos: Vector3) -> bool:
	if _in_vestibule(pos):
		return true
	var here := _chunk_key(pos.x, pos.z)
	for di in range(-1, 2):
		for dj in range(-1, 2):
			var site: Dictionary = _sites.get(here + Vector2i(di, dj), {})
			if site.has("net") and CaveKit.inside(site["net"], pos - (site["pos"] as Vector3)):
				return true
	return false


## Profundidad bajo el vestíbulo (m) del punto si está en las galerías, 0 si no.
func cave_depth(pos: Vector3) -> float:
	var here := _chunk_key(pos.x, pos.z)
	for di in range(-1, 2):
		for dj in range(-1, 2):
			var site: Dictionary = _sites.get(here + Vector2i(di, dj), {})
			if site.has("net") and CaveKit.inside(site["net"], pos - (site["pos"] as Vector3)):
				return maxf(0.0, (site["pos"] as Vector3).y - pos.y)
	return 0.0


func _in_vestibule(pos: Vector3) -> bool:
	var key := _chunk_key(pos.x, pos.z)
	if not _chunks.has(key):
		return false
	var site: Dictionary = _chunks[key]["site"]
	if site.is_empty() or site["type"] != "cueva":
		return false
	var offset: Vector3 = pos - site["pos"]
	var r: float = site.get("r", Sites.CAVE_RADIUS)
	var local := Basis(Vector3.UP, -float(site["rot"])) * offset
	var elong: float = site.get("elong", 1.0)
	if Vector2(local.x, local.z / (elong if local.z < 0.0 else 1.0)).length() < r * 0.8 and offset.y < site.get("h", Sites.CAVE_HEIGHT):
		return true
	# En el túnel de la entrada también, salvo en los últimos metros.
	return absf(local.x) < 4.0 * r / Sites.CAVE_RADIUS and local.z > 0.0 and local.z < r + 8.0 and local.y < 5.0


## Todos los sitios recónditos del mapa: [{"type", "pos", "rot"}].
func sites() -> Array:
	var list := []
	for key in _sites:
		var site: Dictionary = _sites[key].duplicate()
		site["id"] = "%s_%d_%d" % [site["type"], key.x, key.y]
		list.append(site)
	return list


## true si el punto cae dentro del sitio que se está evitando.
func _in_site(x: float, z: float) -> bool:
	if _avoid.is_empty():
		return false
	var pos: Vector3 = _avoid["pos"]
	return Vector2(x - pos.x, z - pos.z).length() < float(_avoid.get("radius", Sites.RADIUS[_avoid["type"]]))


func _unload(key: Vector2i) -> void:
	var jank_t := Time.get_ticks_usec()
	_unload_body(key)
	JankLog.add("terreno.unload", jank_t)


func _unload_body(key: Vector2i) -> void:
	var chunk: Dictionary = _chunks[key]
	for node in chunk["ice"]:
		world.remove_ice(node)
	chunk["ice"] = []
	if chunk["stage"] >= LOAD_STEPS:
		loaded_chunks -= 1
	if chunk["detail"] != null:
		chunk["detail"].queue_free()
	if chunk["shape"] != null:
		chunk["shape"].queue_free()
	chunk["detail"] = null
	chunk["shape"] = null
	chunk["trees"] = null
	chunk["stage"] = 0
	_drop_work(chunk)


## Malla de un cuadrado de "size" metros con vértices cada "step" metros, en
## coordenadas relativas a su centro. Devuelve [malla, triángulos para la colisión].
func _chunk_mesh(center: Vector3, step: float, size := CHUNK) -> Array:
	var mesh_state := _mesh_start(center, step, size)
	_mesh_heights(mesh_state, mesh_state["cells"] + 1)
	_mesh_rows(mesh_state, mesh_state["cells"])
	return _mesh_finish(mesh_state)


## Prepara la malla. Después hay que llamar a _mesh_heights, _mesh_rows y
## _mesh_finish, que se pueden repartir en varios fotogramas.
func _mesh_start(center: Vector3, step: float, size: float, lay: Layout = null) -> Dictionary:
	var cells := int(size / step)
	var x0 := center.x - size / 2.0
	var z0 := center.z - size / 2.0
	var width := cells + 1
	var heights := PackedFloat32Array()
	heights.resize(width * width)
	var weights := PackedFloat32Array()
	weights.resize(width * width * 4)
	var count := cells * cells * 6
	# Sitio para los triángulos y el faldón de una vez: es más rápido que ir añadiendo.
	var verts := PackedVector3Array()
	verts.resize(count + cells * 24)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	var colors := PackedColorArray()
	colors.resize(verts.size())
	# UV y UV2: pesos de bioma y material, ver TERRAIN_SHADER.
	var uvs := PackedVector2Array()
	uvs.resize(verts.size())
	var uvs2 := PackedVector2Array()
	uvs2.resize(verts.size())
	# El pozo de una cueva deja sin suelo los cuadros que caen entero sobre su rampa.
	var pit := {}
	if step == STEP and size == CHUNK:
		var site: Dictionary = _sites.get(_chunk_key(center.x, center.z), {})
		if site.has("net"):
			var net: Dictionary = site["net"]
			var from: Vector2 = net["pit"]["from"]
			var to: Vector2 = from + (net["pit"]["dir"] as Vector2) * float(net["pit"]["len"])
			var area := Rect2(from, Vector2.ZERO).expand(to).grow(5.0)
			pit = {"net": net, "origin": Vector2((site["pos"] as Vector3).x, (site["pos"] as Vector3).z), "area": area}
	return {"center": center, "step": step, "size": size, "cells": cells, "heights": heights, "weights": weights,
		"verts": verts, "normals": normals, "colors": colors, "uvs": uvs, "uvs2": uvs2, "n": 0, "row": 0, "hrow": 0, "pit": pit, "lay": lay}


## Calcula las alturas y los pesos de bioma de las filas de vértices que faltan
## hasta "until" (sin incluirla; hay cells + 1 filas).
func _mesh_heights(st: Dictionary, until: int) -> void:
	var cells: int = st["cells"]
	var step: float = st["step"]
	var center: Vector3 = st["center"]
	var x0: float = center.x - float(st["size"]) / 2.0
	var z0: float = center.z - float(st["size"]) / 2.0
	var width := cells + 1
	var heights: PackedFloat32Array = st["heights"]
	var weights: PackedFloat32Array = st["weights"]
	var lay: Layout = st["lay"]
	for i in range(st["hrow"], until):
		for j in width:
			var x: float = x0 + i * step
			var z: float = z0 + j * step
			# Los pesos se calculan una vez por vértice y sirven para la altura y el color.
			var w := _biome_weights(x, z, lay)
			var at := i * width + j
			heights[at] = height_at(x, z, w, lay)
			for k in 4:
				weights[at * 4 + k] = w[k]
	st["hrow"] = until


## Hace los triángulos de las filas que faltan hasta la fila "until" (sin incluirla).
func _mesh_rows(st: Dictionary, until: int) -> void:
	var cells: int = st["cells"]
	var step: float = st["step"]
	var half: float = st["size"] / 2.0
	var heights: PackedFloat32Array = st["heights"]
	var weights: PackedFloat32Array = st["weights"]
	var verts: PackedVector3Array = st["verts"]
	var normals: PackedVector3Array = st["normals"]
	var colors: PackedColorArray = st["colors"]
	var uvs: PackedVector2Array = st["uvs"]
	var uvs2: PackedVector2Array = st["uvs2"]
	var center: Vector3 = st["center"]
	var offset := Vector3(center.x, 0.0, center.z)
	var width := cells + 1
	var n: int = st["n"]
	var pit: Dictionary = st["pit"]
	for i in range(st["row"], until):
		for j in cells:
			var lx := -half + i * step
			var lz := -half + j * step
			if not pit.is_empty():
				var rel := Vector2(center.x + lx, center.z + lz) - (pit["origin"] as Vector2)
				if (pit["area"] as Rect2).has_point(rel) and CaveKit.pit_cell(pit["net"], rel.x, rel.y, rel.x + step, rel.y + step):
					continue
			var ia := i * width + j
			var ib := ia + width
			var a := Vector3(lx, heights[ia], lz)
			var b := Vector3(lx + step, heights[ib], lz)
			var c := Vector3(lx, heights[ia + 1], lz + step)
			var d := Vector3(lx + step, heights[ib + 1], lz + step)
			# Cada cuadro se parte en (a, b, c) y (b, d, c), como en surface_height.
			n = _triangle(verts, normals, colors, uvs, uvs2, n, a, b, c, offset, weights, ia, ib, ia + 1)
			n = _triangle(verts, normals, colors, uvs, uvs2, n, b, d, c, offset, weights, ib, ib + 1, ia + 1)
	st["n"] = n
	st["row"] = until


## Cierra la malla: faldón y superficie. Devuelve [malla, triángulos para la colisión].
func _mesh_finish(st: Dictionary) -> Array:
	var built := _mesh_arrays(st)
	return [_arrays_mesh(built[0]), built[1]]


## Crea la malla con los arreglos de _mesh_arrays (solo en el hilo principal).
func _arrays_mesh(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Faldón y arreglos de la malla, sin crear nada del motor: se puede hacer en un
## hilo de fondo. Devuelve [arreglos, triángulos para la colisión].
func _mesh_arrays(st: Dictionary) -> Array:
	var cells: int = st["cells"]
	var step: float = st["step"]
	var half: float = st["size"] / 2.0
	var heights: PackedFloat32Array = st["heights"]
	var verts: PackedVector3Array = st["verts"]
	var normals: PackedVector3Array = st["normals"]
	var colors: PackedColorArray = st["colors"]
	var uvs: PackedVector2Array = st["uvs"]
	var uvs2: PackedVector2Array = st["uvs2"]
	var n: int = st["n"]
	var faces := verts.slice(0, n)
	# Faldón: una tira vertical bajo cada borde que tapa el hueco con el trozo
	# vecino cuando este tiene otro nivel de detalle.
	for side in 4:
		for k in cells:
			var p: Vector3
			var q: Vector3
			var out: Vector3
			match side:
				0:
					p = Vector3(-half, heights[k], -half + k * step)
					q = Vector3(-half, heights[k + 1], -half + (k + 1) * step)
					out = Vector3.LEFT
				1:
					p = Vector3(half, heights[cells * (cells + 1) + k], -half + k * step)
					q = Vector3(half, heights[cells * (cells + 1) + k + 1], -half + (k + 1) * step)
					out = Vector3.RIGHT
				2:
					p = Vector3(-half + k * step, heights[k * (cells + 1)], -half)
					q = Vector3(-half + (k + 1) * step, heights[(k + 1) * (cells + 1)], -half)
					out = Vector3.FORWARD
				_:
					p = Vector3(-half + k * step, heights[k * (cells + 1) + cells], half)
					q = Vector3(-half + (k + 1) * step, heights[(k + 1) * (cells + 1) + cells], half)
					out = Vector3.BACK
			var pd := p + Vector3.DOWN * SKIRT
			var qd := q + Vector3.DOWN * SKIRT
			for v in [p, q, pd, q, qd, pd]:
				verts[n] = v
				normals[n] = out
				colors[n] = Color(0.45, 0.42, 0.4, 0.0)
				uvs[n] = Vector2(1.0, 0.0)
				uvs2[n] = Vector2(0.0, MATERIAL_ROCK)
				n += 1
	if n < verts.size():
		verts.resize(n)
		normals.resize(n)
		colors.resize(n)
		uvs.resize(n)
		uvs2.resize(n)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uvs2
	return [arrays, faces]


## Escribe el triángulo en la posición n de las listas y devuelve la siguiente.
## ia, ib e ic son los índices de sus vértices en "weights" (pesos de bioma).
func _triangle(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array, uvs2: PackedVector2Array, n: int, a: Vector3, b: Vector3, c: Vector3, offset: Vector3, weights: PackedFloat32Array, ia: int, ib: int, ic: int) -> int:
	var normal := (c - a).cross(b - a).normalized()
	var mid := weights_mean(weights, ia, ib, ic)
	var shade := _shade(a + offset, b + offset, c + offset, normal, mid)
	var color: Color = shade[0]
	var material: float = shade[1]
	verts[n] = a
	verts[n + 1] = b
	verts[n + 2] = c
	var idx := [ia, ib, ic]
	for k in 3:
		normals[n + k] = normal
		colors[n + k] = color
		var at: int = idx[k] * 4
		uvs[n + k] = Vector2(weights[at], weights[at + 1])
		uvs2[n + k] = Vector2(weights[at + 2], material)
	return n + 3


## Media de los pesos de bioma de tres vértices.
static func weights_mean(weights: PackedFloat32Array, ia: int, ib: int, ic: int) -> Array:
	var out := []
	for k in 4:
		out.append((weights[ia * 4 + k] + weights[ib * 4 + k] + weights[ic * 4 + k]) / 3.0)
	return out


## Color y material de un triángulo, como [color, material]. Suelo (alfa 1): gris
## más oscuro en pendiente y en los valles, que se tiñe según la etapa; el material
## es su cantidad de sal. Roca y nieve (alfa 0): color propio.
func _shade(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, weights: Array) -> Array:
	var mid := (a + b + c) / 3.0
	var flat := absf(normal.y)
	var jitter := _hash(mid.x, mid.z) * 0.1 - 0.05
	if mid.y > SNOW_HEIGHT and flat > 0.6 and float(weights[3]) < 0.5:
		var s := 0.9 + jitter
		return [Color(s, s + 0.02, s + 0.06, 0.0), MATERIAL_SNOW]
	if flat < ROCK_SLOPE or mid.y > ROCK_HEIGHT:
		var r := 0.22 + 0.12 * flat + jitter
		var rock := _blend(ROCK_TINT, weights)
		return [Color(r * rock.r, r * 0.97 * rock.g, r * 1.02 * rock.b, 0.0), MATERIAL_ROCK]
	var height := clampf((mid.y + HEIGHT) / (2.0 * HEIGHT), 0.0, 1.0)
	var v := 0.7 + 0.2 * flat + 0.15 * height + jitter
	var salt := layout.salt_amount(mid.x, mid.z) if float(weights[1]) > 0.0 else 0.0
	if salt > 0.0:
		# Salar: blanco, sin teñir con el color de la etapa.
		var white := 0.55 + jitter
		return [Color(lerpf(v, white, salt), lerpf(v, white, salt), lerpf(v, white * 0.98, salt), 1.0 - salt), salt]
	var ground := _blend(GROUND_TINT, weights)
	# Donde no manda la llanura, el color de la etapa pesa menos.
	return [Color(v * ground.r, v * ground.g, v * ground.b, 1.0 - (1.0 - TINT_KEPT) * (1.0 - float(weights[0]))), 0.0]


## Valor de la lista mezclado según los pesos de los biomas.
func _blend_number(list: Array, weights: Array) -> float:
	var total := 0.0
	for k in weights.size():
		total += float(list[k]) * float(weights[k])
	return total


## Número entre 0 y 1 que depende solo del punto.
func _hash(x: float, z: float) -> float:
	return fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)


## Normal del terreno en un punto (para saber si hay mucha pendiente).
func _slope(x: float, z: float) -> float:
	var dx := height_at(x + 1.0, z) - height_at(x - 1.0, z)
	var dz := height_at(x, z + 1.0) - height_at(x, z - 1.0)
	return Vector3(-dx, 2.0, -dz).normalized().y


## Los árboles solo chocan mientras se ven: con ellos ocultos se pasa de largo.
func _set_trees_solid(trees: Node3D, solid: bool) -> void:
	var collider := trees.get_node_or_null("Collision") as StaticBody3D
	if collider:
		collider.collision_layer = 1 if solid else 0


## Árboles y arbustos del trozo, juntos en bosques. Están ocultos hasta que la
## biomasa los hace crecer (plants_visible).
func _plant_trees(detail: Node3D, center: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var lists := []
	for m in _tree_meshes:
		lists.append([])
	for n in TREE_TRIES:
		var x := center.x + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		var z := center.z + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		var chance := smoothstep(0.0, 0.5, _forest.get_noise_2d(x, z)) * 0.8 + 0.05
		chance *= _blend_number(TREE_FACTOR, _biome_weights(x, z))
		var kind := rng.randi() % _tree_meshes.size()
		var size := rng.randf_range(0.8, 1.8)
		var turn := rng.randf_range(0.0, TAU)
		var shade := Color.from_hsv(rng.randf_range(0.22, 0.36), rng.randf_range(0.0, 0.25), rng.randf_range(0.85, 1.1))
		if rng.randf() > chance or _in_site(x, z):
			continue
		var y: float = world.surface_height(x, z)
		if y < DRY_LEVEL or y > TREE_LINE or _slope(x, z) < 0.85:
			continue
		var xform := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, y - 0.1, z) - center)
		lists[kind].append([xform, shade])
	var trees := Node3D.new()
	trees.visible = plants_visible
	var collider := StaticBody3D.new()
	collider.name = "Collision"
	for k in lists.size():
		if lists[k].is_empty():
			continue
		trees.add_child(_multimesh(_tree_meshes[k], lists[k]))
		for entry in lists[k]:
			collider.add_child(_tree_collision(k, entry[0]))
	trees.add_child(collider)
	_set_trees_solid(trees, plants_visible)
	detail.add_child(trees)
	return trees


## Forma con la que se choca con un árbol: el tronco (un cilindro) o, en el
## arbusto, la mata entera. Crece con el tamaño del árbol.
func _tree_collision(kind: int, xform: Transform3D) -> CollisionShape3D:
	var size := xform.basis.get_scale().x
	var shape := CylinderShape3D.new()
	var height := 3.0 * size
	if kind == _tree_meshes.size() - 1:
		shape.radius = 0.6 * size
		height = 0.8 * size
	else:
		shape.radius = 0.22 * size
	shape.height = height
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = xform.origin + Vector3(0, height / 2.0, 0)
	return collision


## Rocas grandes que no se recogen; más en las montañas.
func _place_boulders(detail: Node3D, center: Vector3, rng: RandomNumberGenerator) -> void:
	var list := []
	var rocks := StaticBody3D.new()
	for n in BOULDER_TRIES:
		var x := center.x + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		var z := center.z + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		var size := rng.randf_range(1.2, 4.5)
		var stretch := Vector3(rng.randf_range(0.8, 1.4), rng.randf_range(0.6, 1.1), rng.randf_range(0.8, 1.4))
		var turn := rng.randf_range(0.0, TAU)
		var shade := rng.randf_range(0.8, 1.15)
		var rock := _blend(ROCK_TINT, _biome_weights(x, z))
		var y: float = world.surface_height(x, z)
		var rocky := y > ROCK_HEIGHT or _slope(x, z) < ROCK_SLOPE
		if (not rocky and rng.randf() > 0.3) or _in_site(x, z):
			continue
		var basis := Basis(Vector3.UP, turn).scaled(stretch * size)
		list.append([Transform3D(basis, Vector3(x, y - 0.3 * size, z) - center), Color(shade * rock.r, shade * rock.g, shade * rock.b)])
		# Misma forma que la malla (sin la parte hundida en el suelo no se nota).
		var xform := list[list.size() - 1][0] as Transform3D
		var points := PackedVector3Array()
		for point in _boulder_hull:
			points.append(xform * point)
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		var collision := CollisionShape3D.new()
		collision.shape = shape
		rocks.add_child(collision)
	if list.is_empty():
		rocks.free()
		return
	detail.add_child(_multimesh(_boulder_mesh, list))
	detail.add_child(rocks)


## Depósitos de recursos: en la roca sobre todo hierro y cobre, hielo en lo
## alto y silicio en el llano.
func _place_resources(chunk: Dictionary, detail: Node3D, center: Vector3, rng: RandomNumberGenerator) -> void:
	_place_salt(chunk, detail, center, rng)
	for n in RESOURCES_PER_CHUNK:
		var x := center.x + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		var z := center.z + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		var roll := rng.randf()
		var turn := rng.randf_range(0.0, TAU)
		var y: float = world.surface_height(x, z)
		if _slope(x, z) < 0.7 or _in_site(x, z):
			continue
		var weights := _biome_weights(x, z)
		var type := ""
		if y > ROCK_HEIGHT:
			type = "hielo" if roll < 0.4 else ("hierro" if roll < 0.7 else "cobre")
		else:
			type = _flat_resource(roll, weights)
		var node: ResourceNode = world.make_resource(type)
		node.position = Vector3(x, y, z) - center
		node.rotation.y = turn
		detail.add_child(node)
		if type == "hielo":
			chunk["ice"].append(node)
			# Funde antes el más bajo; el de las cumbres no se funde nunca.
			var start := INF
			# El hielo del campo de hielo es permanente y no se funde.
			if y < ICE_SUMMIT and float(weights[2]) < 0.5:
				start = (1.0 - world.MELT_TIME) * clampf(inverse_lerp(-HEIGHT, ICE_SUMMIT, y), 0.0, 1.0)
			world.add_ice(node, start)


## Cristales de sal en el salar: más densos que los demás depósitos.
func _place_salt(chunk: Dictionary, detail: Node3D, center: Vector3, rng: RandomNumberGenerator) -> void:
	if Vector2(center.x - Layout.SALT.x, center.z - Layout.SALT.y).length() > Layout.SALT_RADIUS + CHUNK:
		return
	for n in SALT_PER_CHUNK:
		var x := center.x + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		var z := center.z + rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0)
		if layout.salt_amount(x, z) < 0.9 or _in_site(x, z):
			continue
		var node: ResourceNode = world.make_resource("sal")
		node.position = Vector3(x, world.surface_height(x, z), z) - center
		node.rotation.y = rng.randf_range(0.0, TAU)
		detail.add_child(node)


## Recurso del suelo llano para una tirada de 0 a 1 según los biomas.
func _flat_resource(roll: float, weights: Array) -> String:
	var total := 0.0
	for k in MIX_TYPES.size():
		for b in weights.size():
			total += float(RESOURCE_MIX[b][k]) * float(weights[b])
		if roll < total:
			return MIX_TYPES[k]
	return MIX_TYPES[MIX_TYPES.size() - 1]


func _multimesh(mesh: Mesh, list: Array) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = list.size()
	for k in list.size():
		multimesh.set_instance_transform(k, list[k][0])
		multimesh.set_instance_color(k, list[k][1])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = _deco_material
	return instance


## Mallas de los árboles (pino, frondoso y arbusto) y de las rocas grandes,
## con el color en los vértices para dibujarlas en una sola pasada.
func _build_deco_meshes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var bark := Color(0.4, 0.28, 0.18)
	var green := Color(0.28, 0.58, 0.25)
	# Pino: tronco y tres conos apilados.
	var parts := []
	parts.append([_cylinder(0.12, 0.18, 1.2), Vector3(0, 0.6, 0), bark, 0.0])
	for k in 3:
		parts.append([_cylinder(0.0, 1.1 - k * 0.25, 1.8), Vector3(0, 1.7 + k * 0.8, 0), green, 0.0])
	_tree_meshes.append(_combine(parts, rng))
	# Frondoso: tronco alto y copa redonda.
	parts = []
	parts.append([_cylinder(0.12, 0.2, 2.0), Vector3(0, 1.0, 0), bark, 0.0])
	parts.append([_sphere(1.3, 1.6, 7, 4), Vector3(0, 2.7, 0), green.lightened(0.1), 0.2])
	_tree_meshes.append(_combine(parts, rng))
	# Arbusto.
	parts = [[_sphere(0.7, 1.0, 6, 3), Vector3(0, 0.35, 0), green.darkened(0.1), 0.2]]
	_tree_meshes.append(_combine(parts, rng))
	_boulder_mesh = _combine([[_sphere(1.0, 1.6, 8, 5), Vector3(0, 0.5, 0), Color(0.42, 0.39, 0.37), 0.25]], rng)
	_boulder_hull = (_boulder_mesh.create_convex_shape(true, false) as ConvexPolygonShape3D).points


func _cylinder(top: float, bottom: float, height: float) -> PrimitiveMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 1
	return mesh


func _sphere(radius: float, height: float, segments: int, rings: int) -> PrimitiveMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh


## Junta piezas [malla, posición, color, irregularidad] en una malla de caras
## planas. La irregularidad mueve los vértices al azar (sin abrir huecos).
func _combine(parts: Array, rng: RandomNumberGenerator) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for part in parts:
		var arrays: Array = part[0].get_mesh_arrays()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var offsets := {}
		st.set_color(part[2])
		for index in arrays[Mesh.ARRAY_INDEX]:
			var v: Vector3 = vertices[index]
			var key := v.snapped(Vector3.ONE * 0.001)
			if not offsets.has(key):
				offsets[key] = 1.0 + rng.randf_range(-part[3], part[3])
			st.add_vertex(v * offsets[key] + part[1])
	st.generate_normals()
	return st.commit()
