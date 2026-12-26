extends RefCounted
## Mapa maestro: dónde está cada región, cordillera, río y lugar importante.
## Es siempre el mismo (no depende de la semilla). Se hornea una vez en dos
## rejillas y Terrain las lee con interpolación; el ruido solo pone el detalle.
##
## - Rejilla gruesa (8 m, 257 x 257 puntos desde -1024): altura de las
##   cordilleras, relieve suave (volcán, cuenca, polo) y pesos de bioma.
## - Rejilla fina (2,5 m, 801 x 801 puntos desde -1000, justo los vértices de
##   la malla detallada): valles de los ríos, lago, salar y cauces.
## El norte es -Z, la cápsula está en (0, 0) y los 150 m del centro no cambian.

const WORLD := 2000.0
const COARSE := 8.0
const COARSE_ORIGIN := -1024.0
const COARSE_N := 257
const FINE := 2.5
const FINE_ORIGIN := -1000.0
const FINE_N := 801
# Hasta aquí el terreno es el de siempre; se mezcla el mapa maestro entre 150 y 175.
const KEEP_RADIUS := 150.0
const KEEP_BLEND := 25.0

# Canales de la rejilla gruesa.
const C_PEAK := 0
const C_ADD := 1
const C_RUST := 2
const C_ICE := 3
const C_BASALT := 4
const C_COUNT := 5
# Canales de la fina: máscara y máscara por nivel del aplanado (valle, lago,
# salar) y del cauce.
const F_FLAT := 0
const F_FLAT_L := 1
const F_CUT := 2
const F_CUT_L := 3
const F_COUNT := 4

# Cordilleras: línea quebrada, media anchura y altura de los picos (m).
const RANGES := [
	{"pts": [Vector2(-1000, -415), Vector2(-780, -425), Vector2(-560, -440), Vector2(-330, -430)], "half": 45.0, "peak": 110.0},
	{"pts": [Vector2(-205, -432), Vector2(-70, -445), Vector2(55, -438)], "half": 40.0, "peak": 95.0},
	{"pts": [Vector2(205, -425), Vector2(450, -440), Vector2(720, -430), Vector2(1000, -420)], "half": 45.0, "peak": 110.0},
	{"pts": [Vector2(-1000, 40), Vector2(-760, 100), Vector2(-560, 150), Vector2(-440, 175)], "half": 40.0, "peak": 95.0},
	{"pts": [Vector2(-70, 270), Vector2(10, 430), Vector2(100, 620), Vector2(220, 880), Vector2(250, 1000)], "half": 42.0, "peak": 110.0},
]
const RANGE_INNER := 0.55
const RANGE_OUTER := 1.6

# Polo (norte), volcán (este) y cuenca de óxido (suroeste).
const POLE_Z := -520.0
const POLE_RISE := 8.0
const VOLCANO := Vector2(560, 120)
const VOLCANO_BASALT := 330.0
const VOLCANO_BASE := 170.0
const VOLCANO_HEIGHT := 90.0
const VOLCANO_CRATER := 24.0
const VOLCANO_DEPTH := 22.0
const RUST := Vector2(-430, 470)
const RUST_AXES := Vector2(300, 250)
const RUST_TURN := 0.35
const RUST_DEPTH := 3.0
const WARP := 40.0

# Salar (fondo de la cuenca) y lago central.
const SALT := Vector2(-430, 470)
const SALT_RADIUS := 60.0
const SALT_LEVEL := -1.9
const LAKE := Vector2(-60, -215)
const LAKE_RADIUS := 55.0
const LAKE_FLOOR := -6.0

# Ríos: puntos, altura del cauce al principio y al final, media anchura de la
# lámina de agua. El valle es llano y mide VALLEY_FULL a cada lado, y se
# mezcla con el terreno hasta VALLEY_OUT.
const RIVERS := [
	{"pts": [Vector2(-265, -570), Vector2(-262, -480), Vector2(-240, -400), Vector2(-170, -330), Vector2(-110, -262)], "bed": [5.0, -3.4], "half": 6.5},
	{"pts": [Vector2(130, -570), Vector2(128, -480), Vector2(95, -400), Vector2(30, -325), Vector2(-25, -262)], "bed": [5.0, -3.4], "half": 6.5},
	{"pts": [Vector2(-105, -178), Vector2(-200, -60), Vector2(-235, 120), Vector2(-330, 300), Vector2(-418, 430)], "bed": [-1.5, -2.2], "half": 6.5},
]
const BANK := 2.5 # lo que el valle sube sobre el cauce
const SURFACE := 0.8 # lo que sube el agua sobre el cauce
const VALLEY_FULL := 14.0
const VALLEY_OUT := 46.0

var _coarse := PackedFloat32Array()
var _fine := PackedFloat32Array()
var _near_fine := PackedByteArray()
var _warp := FastNoiseLite.new()
var _baked := false
# Resultado de sample(): lo que hay en el último punto consultado.
var s := PackedFloat32Array()
var _last := Vector2(INF, INF)


func _init() -> void:
	_warp.seed = 21
	_warp.frequency = 0.004
	s.resize(C_COUNT + F_COUNT)


## Copia que comparte las rejillas ya horneadas (solo se leen) pero tiene su
## propio "s": cada hilo de fondo necesita la suya, porque sample() la escribe.
func fork() -> RefCounted:
	ensure()
	var copy = get_script().new()
	copy._coarse = _coarse
	copy._fine = _fine
	copy._near_fine = _near_fine
	copy._baked = true
	return copy


func ensure() -> void:
	if not _baked:
		bake()


func bake() -> void:
	_baked = true
	_coarse.resize(COARSE_N * COARSE_N * C_COUNT)
	_coarse.fill(0.0)
	_fine.resize(FINE_N * FINE_N * F_COUNT)
	_fine.fill(0.0)
	_near_fine.resize((COARSE_N - 1) * (COARSE_N - 1))
	_near_fine.fill(0)
	_bake_regions()
	for r in RANGES:
		_paint_range(r)
	for r in RIVERS:
		_paint_river(r)
	_paint_lake()
	_paint_salt()


# --- Rejilla gruesa -------------------------------------------------------

func _bake_regions() -> void:
	var cs := cos(RUST_TURN)
	var sn := sin(RUST_TURN)
	for j in COARSE_N:
		var z := COARSE_ORIGIN + j * COARSE
		for i in COARSE_N:
			var x := COARSE_ORIGIN + i * COARSE
			var w := _warp.get_noise_2d(x, z) * WARP
			var base := (j * COARSE_N + i) * C_COUNT
			# Polo.
			var zb := POLE_Z + 25.0 * sin(x * 0.004)
			var ice := 1.0 - smoothstep(-30.0, 30.0, z + w - zb)
			# Basalto.
			var bd := Vector2(x - VOLCANO.x, z - VOLCANO.y).length() + w
			var basalt := 1.0 - smoothstep(VOLCANO_BASALT - 45.0, VOLCANO_BASALT + 45.0, bd)
			# Óxido: elipse girada.
			var rx := x - RUST.x
			var rz := z - RUST.y
			var u := (rx * cs + rz * sn) / RUST_AXES.x
			var v := (-rx * sn + rz * cs) / RUST_AXES.y
			var rd := sqrt(u * u + v * v) + w / 280.0
			var rust := 1.0 - smoothstep(0.82, 1.1, rd)
			var total := ice + basalt + rust
			if total > 1.0:
				ice /= total
				basalt /= total
				rust /= total
			_coarse[base + C_ICE] = ice
			_coarse[base + C_BASALT] = basalt
			_coarse[base + C_RUST] = rust
			# Relieve suave: polo alto, cuenca baja y cono del volcán.
			var add := POLE_RISE * ice - RUST_DEPTH * rust
			var cone := Vector2(x - VOLCANO.x, z - VOLCANO.y).length()
			if cone < VOLCANO_BASE:
				add += VOLCANO_HEIGHT * pow(1.0 - cone / VOLCANO_BASE, 1.8)
				add -= VOLCANO_DEPTH * (1.0 - smoothstep(0.0, VOLCANO_CRATER, cone))
			_coarse[base + C_ADD] = add


func _paint_range(r: Dictionary) -> void:
	var pts: Array = r["pts"]
	var half: float = r["half"]
	var reach := half * RANGE_OUTER
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(reach, reach)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(reach, reach)
		var i0 := maxi(0, floori((lo.x - COARSE_ORIGIN) / COARSE))
		var i1 := mini(COARSE_N - 1, ceili((hi.x - COARSE_ORIGIN) / COARSE))
		var j0 := maxi(0, floori((lo.y - COARSE_ORIGIN) / COARSE))
		var j1 := mini(COARSE_N - 1, ceili((hi.y - COARSE_ORIGIN) / COARSE))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var p := Vector2(COARSE_ORIGIN + i * COARSE, COARSE_ORIGIN + j * COARSE)
				var d := _segment_distance(p, a, b)
				var m := 1.0 - smoothstep(half * RANGE_INNER, reach, d)
				var idx := (j * COARSE_N + i) * C_COUNT + C_PEAK
				_coarse[idx] = maxf(_coarse[idx], m * float(r["peak"]))


static func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# --- Rejilla fina ---------------------------------------------------------

func _fine_index(i: int, j: int) -> int:
	return (j * FINE_N + i) * F_COUNT


## Apunta que la rejilla fina tiene algo en (i, j): marca las casillas gruesas
## de alrededor para que sample() la consulte.
func _mark(i: int, j: int) -> void:
	var cx := floori((FINE_ORIGIN + i * FINE - COARSE_ORIGIN) / COARSE)
	var cz := floori((FINE_ORIGIN + j * FINE - COARSE_ORIGIN) / COARSE)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var x := cx + dx
			var z := cz + dz
			if x >= 0 and z >= 0 and x < COARSE_N - 1 and z < COARSE_N - 1:
				_near_fine[z * (COARSE_N - 1) + x] = 1


func _put(i: int, j: int, channel: int, m: float, level: float) -> void:
	var idx := _fine_index(i, j)
	if m > _fine[idx + channel]:
		_fine[idx + channel] = m
		_fine[idx + channel + 1] = m * level
		_mark(i, j)


func _paint_river(r: Dictionary) -> void:
	var pts: Array = r["pts"]
	var bed: Array = r["bed"]
	var half: float = r["half"]
	var total := 0.0
	for k in pts.size() - 1:
		total += (pts[k + 1] - pts[k]).length()
	var run := 0.0
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var len := (b - a).length()
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(VALLEY_OUT, VALLEY_OUT)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(VALLEY_OUT, VALLEY_OUT)
		var i0 := maxi(0, floori((lo.x - FINE_ORIGIN) / FINE))
		var i1 := mini(FINE_N - 1, ceili((hi.x - FINE_ORIGIN) / FINE))
		var j0 := maxi(0, floori((lo.y - FINE_ORIGIN) / FINE))
		var j1 := mini(FINE_N - 1, ceili((hi.y - FINE_ORIGIN) / FINE))
		var ab := b - a
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var p := Vector2(FINE_ORIGIN + i * FINE, FINE_ORIGIN + j * FINE)
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
				var d := p.distance_to(a + ab * t)
				if d > VALLEY_OUT:
					continue
				var level := lerpf(float(bed[0]), float(bed[1]), (run + t * len) / total)
				_put(i, j, F_FLAT, 1.0 - smoothstep(VALLEY_FULL, VALLEY_OUT, d), level + BANK)
				var cut := 1.0 - smoothstep(half * 0.65, half * 1.25, d)
				if cut > 0.0:
					_put(i, j, F_CUT, cut, level)
		run += len


func _paint_disc(center: Vector2, inner: float, outer: float, level_of: Callable) -> void:
	var i0 := maxi(0, floori((center.x - outer - FINE_ORIGIN) / FINE))
	var i1 := mini(FINE_N - 1, ceili((center.x + outer - FINE_ORIGIN) / FINE))
	var j0 := maxi(0, floori((center.y - outer - FINE_ORIGIN) / FINE))
	var j1 := mini(FINE_N - 1, ceili((center.y + outer - FINE_ORIGIN) / FINE))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var p := Vector2(FINE_ORIGIN + i * FINE, FINE_ORIGIN + j * FINE)
			var d := p.distance_to(center)
			if d > outer:
				continue
			var w := _warp.get_noise_2d(p.x * 2.0, p.y * 2.0) * 0.12
			_put(i, j, F_FLAT, 1.0 - smoothstep(inner, outer, d * (1.0 + w)), float(level_of.call(d)))


func _paint_lake() -> void:
	_paint_disc(LAKE, LAKE_RADIUS, LAKE_RADIUS * 1.7, func(d: float) -> float:
		return LAKE_FLOOR + 6.5 * smoothstep(0.0, LAKE_RADIUS * 1.5, d))


func _paint_salt() -> void:
	_paint_disc(SALT, SALT_RADIUS, SALT_RADIUS + 90.0, func(_d: float) -> float: return SALT_LEVEL)


# --- Consulta -------------------------------------------------------------

## Mira el mapa maestro en (x, z) y deja el resultado en s:
## [pico, relieve, óxido, hielo, basalto, aplanado, nivel, cauce, nivel].
## Los cuatro últimos son 0 donde no hay valle, lago, salar ni cauce.
## Todo se apaga cerca del centro (KEEP_RADIUS).
func sample(x: float, z: float) -> void:
	if x == _last.x and z == _last.y:
		return
	_last = Vector2(x, z)
	if not _baked:
		bake()
	var keep := smoothstep(KEEP_RADIUS, KEEP_RADIUS + KEEP_BLEND, Vector2(x, z).length())
	if keep <= 0.0:
		for c in C_COUNT + F_COUNT:
			s[c] = 0.0
		return
	var fx := clampf((x - COARSE_ORIGIN) / COARSE, 0.0, COARSE_N - 1.001)
	var fz := clampf((z - COARSE_ORIGIN) / COARSE, 0.0, COARSE_N - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var b00 := (j * COARSE_N + i) * C_COUNT
	var b10 := b00 + C_COUNT
	var b01 := b00 + COARSE_N * C_COUNT
	var b11 := b01 + C_COUNT
	for c in C_COUNT:
		var top := lerpf(_coarse[b00 + c], _coarse[b10 + c], tx)
		var bottom := lerpf(_coarse[b01 + c], _coarse[b11 + c], tx)
		s[c] = lerpf(top, bottom, tz)
	s[C_PEAK] *= keep
	s[C_ADD] *= keep
	# Los pesos de bioma los apaga Terrain con su propia distancia.
	var c4 := C_COUNT
	s[c4] = 0.0
	s[c4 + 1] = 0.0
	s[c4 + 2] = 0.0
	s[c4 + 3] = 0.0
	if _near_fine[j * (COARSE_N - 1) + i] == 0:
		return
	var gx := clampf((x - FINE_ORIGIN) / FINE, 0.0, FINE_N - 1.001)
	var gz := clampf((z - FINE_ORIGIN) / FINE, 0.0, FINE_N - 1.001)
	var gi := int(gx)
	var gj := int(gz)
	var ux := gx - gi
	var uz := gz - gj
	var f00 := (gj * FINE_N + gi) * F_COUNT
	var f10 := f00 + F_COUNT
	var f01 := f00 + FINE_N * F_COUNT
	var f11 := f01 + F_COUNT
	for c in F_COUNT:
		var top := lerpf(_fine[f00 + c], _fine[f10 + c], ux)
		var bottom := lerpf(_fine[f01 + c], _fine[f11 + c], ux)
		s[c4 + c] = lerpf(top, bottom, uz)
	# De máscara y máscara por nivel a máscara y nivel.
	for k in [F_FLAT, F_CUT]:
		var m := s[c4 + k]
		if m > 0.0001:
			s[c4 + k + 1] = s[c4 + k + 1] / m
			s[c4 + k] = m * keep
		else:
			s[c4 + k] = 0.0
			s[c4 + k + 1] = 0.0


## 1 en el salar y 0 fuera.
func salt_amount(x: float, z: float) -> float:
	return 1.0 - smoothstep(SALT_RADIUS * 0.85, SALT_RADIUS + 8.0, Vector2(x - SALT.x, z - SALT.y).length())


## Cuánto calienta el volcán en (x, z): 1 junto al cono, 0 a 300 m.
func volcano_warmth(x: float, z: float) -> float:
	return 1.0 - smoothstep(90.0, 300.0, Vector2(x - VOLCANO.x, z - VOLCANO.y).length())


## Altura sobre la que flota el agua del río en (x, z) o -INF si no hay río
## ahí. "width" es la parte de la anchura que tiene el agua ahora (0 a 1).
func river_surface(x: float, z: float, width: float) -> float:
	var p := Vector2(x, z)
	for r in RIVERS:
		var pts: Array = r["pts"]
		var half: float = r["half"] * width
		var total := 0.0
		for k in pts.size() - 1:
			total += (pts[k + 1] - pts[k]).length()
		var run := 0.0
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var ab := b - a
			var len := ab.length()
			var t := clampf((p - a).dot(ab) / maxf(len * len, 0.001), 0.0, 1.0)
			if p.distance_to(a + ab * t) <= half:
				var bed: Array = r["bed"]
				return lerpf(float(bed[0]), float(bed[1]), (run + t * len) / total) + SURFACE
			run += len
	return -INF


# --- Lugares fijos --------------------------------------------------------

const SHIP := Vector2(-180, 170) # nave principal
const SHIP_TRAIL_END := Vector2(-410, 440) # la estela acaba en el salar
const WRECKS := 12
const LAVA_TUBES := 12
const FLANK_CAVES := 10
const ICE_CAVES := 6
const CRATERS := 10
const IMPACT_FIELD := Vector2(640, -790)
const IMPACT_RADIUS := 170.0


## Dónde van los sitios, sin comprobar el terreno: [{"type", "at", "kind"}].
## Terrain busca cerca de cada uno un sitio donde quepa y vuelve a empezar con
## el siguiente si no hay. "type" es cueva, nave o crater; "kind" distingue
## la nave principal y de qué clase es cada cueva.
func site_targets() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261211
	var list := []
	list.append({"type": "nave", "kind": "principal", "at": SHIP})
	# Restos de la nave a lo largo de la estela, hasta el salar.
	for k in WRECKS:
		var t := (k + 1.0) / (WRECKS + 0.5)
		var at := SHIP.lerp(SHIP_TRAIL_END, t) + Vector2(rng.randf_range(-45, 45), rng.randf_range(-45, 45)) * (1.0 - t * 0.5)
		list.append({"type": "nave", "kind": "resto", "at": at})
	# Tubos de lava alrededor del cono del volcán.
	for k in LAVA_TUBES:
		var a := (k + rng.randf_range(-0.25, 0.25)) * TAU / LAVA_TUBES
		var r := rng.randf_range(70.0, 130.0)
		list.append({"type": "cueva", "kind": "lava", "at": VOLCANO + Vector2(cos(a), sin(a)) * r})
	# Cuevas en las faldas de las cordilleras.
	var flank := 0
	var ranges := RANGES.duplicate()
	while flank < FLANK_CAVES:
		var r: Dictionary = ranges[flank % ranges.size()]
		var pts: Array = r["pts"]
		var k := rng.randi_range(0, pts.size() - 2)
		var p: Vector2 = pts[k].lerp(pts[k + 1], rng.randf())
		var dir: Vector2 = (pts[k + 1] - pts[k]).normalized()
		var side := Vector2(-dir.y, dir.x) * (1.0 if rng.randf() < 0.5 else -1.0)
		var at := p + side * float(r["half"]) * rng.randf_range(0.9, 1.3)
		if absf(at.x) < 900.0 and absf(at.y) < 900.0:
			list.append({"type": "cueva", "kind": "falda", "at": at})
			flank += 1
	# Cuevas de hielo en el borde sur del polo y en la falda norte de la cordillera norte.
	for k in ICE_CAVES:
		var x := lerpf(-850.0, 850.0, (k + rng.randf_range(0.2, 0.8)) / ICE_CAVES)
		list.append({"type": "cueva", "kind": "hielo", "at": Vector2(x, -480.0 + rng.randf_range(-25, 25))})
	# Campo de impactos al noreste del polo.
	for k in CRATERS:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * IMPACT_RADIUS
		list.append({"type": "crater", "kind": "impacto", "at": IMPACT_FIELD + Vector2(cos(a), sin(a)) * r})
	return list
