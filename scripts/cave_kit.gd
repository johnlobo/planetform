extends RefCounted
## Galerías y salas bajo tierra de las cuevas (fase 2).
##
## El generador (generate) hace, para cada cueva, una red de piezas (bajada,
## recta, curva, rampa, cruce, sala, caverna) que cuelga del fondo del
## vestíbulo. Cada pieza son tramos rectos con sección (ancho, alto) y
## cúpulas; todo junto es un campo de distancias (field: negativo = aire).
## La malla sale de ese campo con "surface nets" (begin/step/finish, repartido
## en fotogramas), así las uniones de piezas no dejan rendijas.
##
## Todas las coordenadas de la red son relativas a la posición del sitio
## (site["pos"]), con los ejes del mundo y sin girar. y = 0 es el suelo del
## vestíbulo.

const GAL_W := 5.0 # ancho de las galerías (solo para dejar espacio entre piezas)
const GAL_H := 4.5
const ROCK := 3.0 # roca que tiene que quedar entre galería y superficie
const COVER := 1.0 # y tierra encima
const MAX_DEPTH := 30.0
const MAX_FAR := 75.0 # lo más lejos de la boca
const PIT_LEN := 12.5 # largo del pozo con rampa, ya dentro del vestíbulo
const PIT_EXTRA := 0.7 # lo que el pozo es más ancho (de cada lado) que la galería
const HALL_STUB := 3.0 # tramo que sale de cada salida de una sala
const GRID := 2.5 # separación de los vértices del terreno (Terrain.STEP)
const CELL := 1.25
const CLIP := 0.0 # el suelo del vestíbulo: lo de arriba es del vestíbulo
const BIG := 1000.0
const NET_GLOW := 0.0 # parte de las caras que brillan en las galerías: con linterna se veían como luces sueltas a través de las paredes
const LIP_RAMP_SLOPE := 0.6 # lo que baja por metro la rampa del borde del pozo (31°)
const LIP_HEADROOM := 2.1 # lo que tiene que bajar el suelo bajo el techo de terreno para poder ir de pie
const LIP_RAMP_HALF := 3.6 # medio ancho de la rampa (cabe en la bajada, que es más ancha)

const PROFILE := {
	"lava": {"w": 3.0, "h": 5.0, "round": true, "noise": 0.07, "weights": {"recto": 4, "curva": 4, "rampa": 3, "cruce": 1, "sala": 1}, "target": [7, 10]},
	"falda": {"w": 2.5, "h": 4.5, "round": false, "noise": 0.11, "weights": {"recto": 2, "curva": 4, "rampa": 2, "cruce": 3, "sala": 2}, "target": [8, 12]},
	"hielo": {"w": 2.5, "h": 5.5, "round": false, "noise": 0.05, "weights": {"recto": 2, "curva": 4, "rampa": 3, "cruce": 1, "sala": 2}, "target": [5, 8]},
}


# ---------------------------------------------------------------- generador

static func _seg(a: Vector3, b: Vector3, wa: float, wb: float, ha: float, hb: float) -> PackedFloat32Array:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var len := d.length()
	var u := d / len if len > 0.001 else Vector2.ZERO
	return PackedFloat32Array([a.x, a.y, a.z, u.x, u.y, len, b.y - a.y, wa, wb, ha, hb])


## Una pieza que empieza en p (x, z) a altura y mirando a dir. Devuelve sus
## tramos y cúpulas, los puntos para comprobar que cabe y sus salidas.
static func _piece(kind: String, p: Vector2, dir: Vector2, y: float, rng: RandomNumberGenerator, prof: Dictionary) -> Dictionary:
	var w: float = prof["w"]
	var h: float = prof["h"]
	var segs := []
	var halls := []
	var samples := [] # [Vector2, suelo, alto, radio para chocar]
	var exits := [] # [Vector2, dirección, altura]
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	match kind:
		"recto", "rampa", "bajada":
			var length := 10.0 if kind == "recto" else (12.0 if kind == "rampa" else 18.0)
			var dy := 0.0 if kind == "recto" else (-4.0 if kind == "rampa" else -8.0)
			var end := p + dir * length
			# La bajada empieza ancha: el pozo tiene que ser más ancho que dos cuadros del terreno.
			var wide := w + PIT_EXTRA if kind == "bajada" else w
			segs.append(_seg(Vector3(p.x, y, p.y), Vector3(end.x, y + dy, end.y), wide, w, h, h))
			for i in range(1, 5):
				var t := i / 4.0
				samples.append([p + dir * length * t, y + dy * t, h, GAL_W / 2 + ROCK])
			exits.append([end, dir, y + dy])
		"curva":
			var radius := 8.0
			var perp := Vector2(-dir.y, dir.x) * side
			var center := p + perp * radius
			var a0 := (p - center).angle()
			var last := p
			for i in range(1, 6):
				var a := a0 + side * (PI / 2) * i / 5.0
				var q := center + Vector2.from_angle(a) * radius
				segs.append(_seg(Vector3(last.x, y, last.y), Vector3(q.x, y, q.y), w, w, h, h))
				last = q
				samples.append([q, y, h, GAL_W / 2 + ROCK])
			exits.append([last, perp, y])
		"cruce":
			var end := p + dir * 9.0
			segs.append(_seg(Vector3(p.x, y, p.y), Vector3(end.x, y, end.y), w, w, h, h))
			var mid := p + dir * 6.0
			var lateral := Vector2(-dir.y, dir.x) * side
			var branch := mid + lateral * 3.0
			segs.append(_seg(Vector3(mid.x, y, mid.y), Vector3(branch.x, y, branch.y), w, w, h, h))
			for i in range(1, 4):
				samples.append([p + dir * 9.0 * i / 3.0, y, h, GAL_W / 2 + ROCK])
			exits.append([end, dir, y])
			exits.append([branch, lateral, y])
		"sala", "caverna":
			var rr := 7.0 if kind == "sala" else 11.0
			var hh := 7.0 if kind == "sala" else 10.0
			var c := p + dir * rr
			halls.append(PackedFloat32Array([c.x, y, c.y, rr, hh]))
			samples.append([c, y, hh, rr + ROCK])
			for k in 6:
				samples.append([c + Vector2.from_angle(k * TAU / 6) * rr * 0.75, y, hh * 0.6, 0.0])
			if kind == "sala":
				# De cada salida sale un tramo corto: dos cúpulas pegadas solo se tocan en un punto.
				var perp := Vector2(-dir.y, dir.x)
				for out: Vector2 in [dir, perp, -perp]:
					var rim := c + out * rr
					var tip := c + out * (rr + HALL_STUB)
					segs.append(_seg(Vector3(rim.x, y, rim.y), Vector3(tip.x, y, tip.y), w, w, h, h))
					exits.append([tip, out, y])
	return {"kind": kind, "segs": segs, "halls": halls, "samples": samples, "exits": exits}


## true si la pieza cabe: cubierta de roca y tierra, sin chocar con otras
## piezas ni con otras cuevas y sin salirse de los límites.
static func _fits(pc: Dictionary, st: Dictionary) -> bool:
	var first: bool = pc["parent"] == -1
	var start: Vector2 = pc["from"]
	for smp in pc["samples"]:
		var q: Vector2 = smp[0]
		var wx: float = st["pos"].x + q.x
		var wz: float = st["pos"].z + q.y
		if absf(wx) > 880.0 or absf(wz) > 880.0:
			return false
		if q.length() > MAX_FAR:
			return false
		if smp[1] < -MAX_DEPTH:
			return false
		# El pozo de la primera pieza va bajo el suelo del vestíbulo: ahí manda el suelo.
		var in_pit: bool = first and q.distance_to(start) < PIT_LEN + 2.0
		if not in_pit and st["height"].call(wx, wz) - st["pos"].y < smp[1] + smp[2] + ROCK + COVER:
			return false
		var rad: float = smp[3]
		if rad <= 0.0:
			continue
		if q.distance_to(start) < 6.0:
			continue
		for c in st["own"]:
			if c[2] == pc["parent"]:
				continue
			if q.distance_to(c[0]) < rad + c[1] - 1.0:
				return false
		for c in st["claimed"]:
			if c[2] != st["id"] and Vector2(wx, wz).distance_to(c[0]) < rad + c[1] + 4.0:
				return false
	return true


static func _place(pc: Dictionary, st: Dictionary) -> int:
	pc["id"] = st["pieces"].size()
	for smp in pc["samples"]:
		if smp[3] > 0.0:
			st["own"].append([smp[0], smp[3], pc["id"]])
	st["pieces"].append(pc)
	return pc["id"]


static func _unplace(st: Dictionary) -> void:
	var pc: Dictionary = st["pieces"].pop_back()
	st["own"] = st["own"].filter(func(c): return c[2] != pc["id"])


static func _options(prof: Dictionary, rng: RandomNumberGenerator, allow_halls := true) -> Array:
	var bag := []
	var w: Dictionary = prof["weights"]
	for k in w:
		if k == "sala" and not allow_halls:
			continue
		for n in w[k]:
			bag.append(k)
	var order := []
	while not bag.is_empty():
		var k = bag[rng.randi() % bag.size()]
		order.append(k)
		bag = bag.filter(func(x): return x != k)
	return order


static func _make(kind: String, port: Array, parent: int, st: Dictionary) -> Dictionary:
	var pc := _piece(kind, port[0], port[1], port[2], st["rng"], st["prof"])
	pc["from"] = port[0]
	pc["y"] = port[2]
	pc["parent"] = parent
	return pc


## Crece la rama principal, con vuelta atrás: la caverna del final se reserva.
static func _grow(st: Dictionary, port: Array, parent: int, want: int) -> bool:
	st["budget"] -= 1
	if st["budget"] < 0:
		return false
	var n: int = st["pieces"].size()
	if n >= want - 1:
		for kind in ["caverna", "sala"]:
			var pc := _make(kind, port, parent, st)
			if _fits(pc, st):
				var id := _place(pc, st)
				pc["main"] = true
				if kind == "caverna":
					st["final"] = true
					return true
				if n >= want:
					return true
				# Una sala antes de la caverna: se sigue por su salida de frente.
				var ex: Array = pc["exits"][0]
				if _grow(st, ex, id, want):
					return true
				_unplace(st)
	if n >= want + 1:
		return n >= want
	for kind in _options(st["prof"], st["rng"], n < want - 2):
		var pc := _make(kind, port, parent, st)
		if not _fits(pc, st):
			continue
		var id := _place(pc, st)
		pc["main"] = true
		var ex: Array = pc["exits"][0]
		if _grow(st, ex, id, want):
			return true
		_unplace(st)
		if st["budget"] < 0:
			return false
	return false


## Dónde empieza el pozo si va por el eje "dir": en una línea de vértices del
## terreno que pasa a mitad de camino hacia el fondo, a PIT_LEN metros de la
## pared del vestíbulo. Relativo al sitio.
static func _pit_start(pos: Vector3, basis: Basis, r: float, elong: float, dir: Vector2, back: Vector2) -> Vector2:
	var world := Vector2(pos.x, pos.z) + back * (r * elong * 0.35)
	if absf(dir.x) > 0.5:
		world.y = roundf(world.y / GRID) * GRID
	else:
		world.x = roundf(world.x / GRID) * GRID
	var origin := world - Vector2(pos.x, pos.z)
	var inverse := basis.inverse()
	var reach := 0.0
	for k in 160:
		var t := k * 0.25
		var q := origin + dir * t
		var l := inverse * Vector3(q.x, 0, q.y)
		var rz := r * (elong if l.z < 0.0 else 1.0)
		if (l.x / r) * (l.x / r) + (l.z / rz) * (l.z / rz) > 1.0:
			break
		reach = t
	return origin + dir * (reach - PIT_LEN)


## Ángulo (el de las bóvedas del vestíbulo: x = sen, z = cos) por el que sale el pozo.
static func _exit_angle(basis: Basis, rel: Vector2) -> float:
	var l := basis.inverse() * Vector3(rel.x, 0, rel.y)
	return atan2(l.x, l.z)


## Genera la red de una cueva o {} si no cabe nada. "claimed" son los círculos
## de las redes de otras cuevas (se añaden los de esta). Siempre sale igual.
static func generate(site: Dictionary, id: int, world_seed: int, height: Callable, claimed: Array) -> Dictionary:
	var kind := String(site.get("kind", "falda"))
	var prof: Dictionary = PROFILE[kind]
	var pos: Vector3 = site["pos"]
	var r: float = site["r"]
	var elong: float = site["elong"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(pos.x), roundi(pos.z), "red"]) + world_seed * 7919
	var basis := Basis(Vector3.UP, float(site["rot"]))
	var back3: Vector3 = basis * Vector3(0, 0, -1)
	var back := Vector2(back3.x, back3.z).normalized()
	# El pozo va por un eje del mundo y por una línea de vértices del terreno,
	# para que le toquen dos columnas enteras de cuadros (que se quitan).
	var axes := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
	axes.sort_custom(func(a: Vector2, b: Vector2): return a.dot(back) > b.dot(back))
	var starts := {}
	for axis: Vector2 in axes.slice(0, 3):
		starts[axis] = _pit_start(pos, basis, r, elong, axis, back)
	var dir: Vector2 = axes[0]
	var start: Vector2 = starts[dir]
	var st := {"pos": pos, "height": height, "id": id, "claimed": claimed, "rng": rng, "prof": prof,
		"own": [[Vector2.ZERO, r * elong + ROCK, -1]], "pieces": [], "budget": 400, "final": false}
	var t: Array = prof["target"]
	var want := rng.randi_range(t[0], t[1])
	var main_want := maxi(roundi(want * 0.75), 3)
	# La primera pieza es la bajada: recta o torcida un poco. Se prueba con
	# cadenas cada vez más largas hasta que cabe la caverna del final; si no, se
	# queda con la primera red que salió.
	var best := {}
	var own0: Array = st["own"].duplicate(true)
	for extra_len in [0, 2, 4]:
		for axis: Vector2 in axes.slice(0, 3):
			st["pieces"] = []
			st["own"] = own0.duplicate(true)
			st["final"] = false
			st["budget"] = 400
			dir = axis
			start = starts[axis]
			var pc := _make("bajada", [start, axis, 0.0], -1, st)
			if not _fits(pc, st):
				continue
			var pid := _place(pc, st)
			pc["main"] = true
			var ex: Array = pc["exits"][0]
			if _grow(st, ex, pid, main_want + extra_len):
				if st["final"]:
					best = {"pieces": st["pieces"].duplicate(true), "own": st["own"].duplicate(true), "final": true, "dir": axis, "start": start}
					break
				if best.is_empty():
					best = {"pieces": st["pieces"].duplicate(true), "own": st["own"].duplicate(true), "final": false, "dir": axis, "start": start}
		if not best.is_empty() and best["final"]:
			break
	if best.is_empty():
		# Mejor una red corta que ninguna: solo la bajada, si cabe.
		st["pieces"] = []
		st["own"] = own0.duplicate(true)
		dir = axes[0]
		start = starts[dir]
		var pc := _make("bajada", [start, dir, 0.0], -1, st)
		if not _fits(pc, st):
			return {}
		_place(pc, st)
		pc["main"] = true
		best = {"pieces": st["pieces"], "own": st["own"], "final": false, "dir": dir, "start": start}
	dir = best["dir"]
	start = best["start"]
	st["pieces"] = best["pieces"]
	st["own"] = best["own"]
	st["final"] = best["final"]
	# Ramas laterales con las salidas que quedan (1-3 piezas), hasta llegar al total.
	var extra := true
	var order: Array = st["pieces"].duplicate()
	for pc in order:
		var exits: Array = pc["exits"]
		for k in range(1, exits.size()):
			if st["pieces"].size() >= want:
				extra = false
				break
			var port: Array = exits[k]
			var parent: int = pc["id"]
			var length := rng.randi_range(1, 3)
			for n in length:
				var placed := false
				for kind_b in _options(prof, rng, n == length - 1):
					var b := _make(kind_b, port, parent, st)
					if not _fits(b, st):
						continue
					parent = _place(b, st)
					b["main"] = false
					port = b["exits"][0]
					placed = true
					break
				if not placed:
					break
		if not extra:
			break
	if st["pieces"].size() < 2:
		return {}
	# Reúne todo en una red.
	var segs := []
	var halls := []
	var lowest := 0.0
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var pieces := []
	for pc in st["pieces"]:
		for s in pc["segs"]:
			segs.append(s)
			for end in [Vector3(s[0], s[1], s[2]), Vector3(s[0] + s[3] * s[5], s[1] + s[6], s[2] + s[4] * s[5])]:
				var wide: float = maxf(s[7], s[8]) + 3.0
				lo = lo.min(end - Vector3(wide, 3.0, wide))
				hi = hi.max(end + Vector3(wide, maxf(s[9], s[10]) + 3.0, wide))
				lowest = minf(lowest, end.y)
		for hl in pc["halls"]:
			halls.append(hl)
			lo = lo.min(Vector3(hl[0] - hl[3] - 3.0, hl[1] - 3.0, hl[2] - hl[3] - 3.0))
			hi = hi.max(Vector3(hl[0] + hl[3] + 3.0, hl[1] + hl[4] + 3.0, hl[2] + hl[3] + 3.0))
			lowest = minf(lowest, hl[1])
		var center := Vector3(pc["from"].x, 0, pc["from"].y)
		pieces.append({"kind": pc["kind"], "from": pc["from"], "y": pc["y"], "dir": pc["exits"][0][1] if not pc["exits"].is_empty() else Vector2.ZERO,
			"main": pc.get("main", false), "id": pc["id"], "parent": pc["parent"], "exits": pc["exits"],
			"hall": pc["halls"][0] if not pc["halls"].is_empty() else PackedFloat32Array()})
	for c in st["own"]:
		if c[2] != -1:
			claimed.append([Vector2(pos.x + c[0].x, pos.z + c[0].y), c[1], id])
	var noise := FastNoiseLite.new()
	noise.seed = rng.seed & 0x7fffffff
	noise.frequency = 0.28
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var net := {"segs": segs, "halls": halls, "pieces": pieces, "round": prof["round"], "noise_amp": prof["noise"], "noise": noise,
		"aabb": AABB(lo, hi - lo), "depth": -lowest, "final": st["final"], "kind": kind,
		"pit": {"from": start, "dir": dir, "len": PIT_LEN, "theta": _exit_angle(basis, start + dir * PIT_LEN)}}
	var lip_open := _lip(net, pos, start, dir)
	var lip := lip_open.x
	net["pit"]["lip"] = lip
	# Rampa de dos tramos: hasta que vuelve el terreno (el techo) baja lo justo para que
	# quepa de pie debajo; luego baja LIP_RAMP_SLOPE por metro hasta juntarse con el suelo.
	var first: PackedFloat32Array = segs[0]
	var fall := -first[6] / first[5]
	var roof := lip + lip_open.y
	var join := roof
	if lip_open.y > 0.0 and LIP_RAMP_SLOPE > fall:
		join = roof + (fall * roof - LIP_HEADROOM) / (LIP_RAMP_SLOPE - fall)
	net["pit"]["roof"] = roof
	net["pit"]["join"] = join if join > roof else 0.0
	return net


## Distancia, desde el principio del pozo, a la que empiezan los cuadros de
## terreno que se quitan. Hasta ahí queda terreno a la altura del suelo, y el
## suelo de la bajada ya está más abajo: ahí hay un escalón que impide volver a
## subir, así que "field" le pone una rampa sólida que empieza en el borde.
static func _lip(net: Dictionary, pos: Vector3, start: Vector2, dir: Vector2) -> Vector2:
	var off := Vector2(fposmod(-pos.x, GRID), fposmod(-pos.z, GRID))
	var side := Vector2(-dir.y, dir.x)
	var x_axis := absf(dir.x) > 0.5
	var coord := start.x if x_axis else start.y
	var line := off.x if x_axis else off.y # las líneas del terreno, en la coordenada del eje
	for k in 12:
		# Distancia al inicio hasta una línea de la cuadrícula del terreno, hacia delante.
		var a := fposmod(line - coord, GRID) if dir.x + dir.y > 0.0 else fposmod(coord - line, GRID)
		a += k * GRID
		var ok := true
		for lat: float in [-GRID, 0.0]:
			var c0: Vector2 = start + dir * a + side * lat
			var c1: Vector2 = c0 + dir * GRID + side * GRID
			var lo := c0.min(c1)
			var hi := c0.max(c1)
			if not pit_cell(net, lo.x, lo.y, hi.x, hi.y):
				ok = false
		if ok:
			# Cuántas columnas seguidas se quitan (2,5 m cada una): luego vuelve el terreno, de techo.
			var cols := 1
			for m in range(1, 6):
				var more := true
				for lat: float in [-GRID, 0.0]:
					var c0: Vector2 = start + dir * (a + m * GRID) + side * lat
					var c1: Vector2 = c0 + dir * GRID + side * GRID
					if not pit_cell(net, minf(c0.x, c1.x), minf(c0.y, c1.y), maxf(c0.x, c1.x), maxf(c0.y, c1.y)):
						more = false
				if not more:
					break
				cols += 1
			return Vector2(a, cols * GRID)
	return Vector2(PIT_LEN, 0.0)


# ------------------------------------------------------------------- campo

static func _seg_f(px: float, py: float, pz: float, s: PackedFloat32Array, rnd: bool) -> float:
	var rx := px - s[0]
	var rz := pz - s[2]
	var t := 0.0
	if s[5] > 0.001:
		t = clampf((rx * s[3] + rz * s[4]) / s[5], 0.0, 1.0)
	var cx := rx - s[3] * s[5] * t
	var cz := rz - s[4] * s[5] * t
	var dx := sqrt(cx * cx + cz * cz)
	var w := lerpf(s[7], s[8], t)
	var hh := lerpf(s[9], s[10], t) * 0.5
	var u := dx / w
	var v := (py - (s[1] + s[6] * t) - hh) / hh
	if rnd:
		return sqrt(u * u + v * v) - 1.0
	var u2 := u * u
	var v2 := v * v
	return sqrt(sqrt(u2 * u2 + v2 * v2)) - 1.0


static func _hall_f(px: float, py: float, pz: float, h: PackedFloat32Array) -> float:
	var dx := (px - h[0]) / h[3]
	var dz := (pz - h[2]) / h[3]
	var dy := (py - h[1]) / h[4]
	var e := sqrt(dx * dx + dz * dz + dy * dy) - 1.0
	return maxf(e, -(py - h[1]) * 0.6)


## Campo de distancias en un punto de la red: negativo dentro del aire.
## Con la ruido de la roca y cortado en el suelo del vestíbulo.
static func field(net: Dictionary, p: Vector3) -> float:
	var f := BIG
	var rnd: bool = net["round"]
	for s in net["segs"]:
		f = minf(f, _seg_f(p.x, p.y, p.z, s, rnd))
	for h in net["halls"]:
		f = minf(f, _hall_f(p.x, p.y, p.z, h))
	f += (net["noise"] as FastNoiseLite).get_noise_3dv(p) * float(net["noise_amp"]) * 4.0 * clampf((CLIP - p.y) / 2.0, 0.0, 1.0)
	return maxf(f, p.y - CLIP)


## true si el punto (relativo al sitio) está dentro de alguna galería o sala.
static func inside(net: Dictionary, p: Vector3) -> bool:
	var box: AABB = net["aabb"]
	if not box.grow(1.0).has_point(p):
		return false
	return field(net, p) < 0.15


## true si el cuadro de terreno de esquinas (x0, z0) a (x1, z1) cae entero
## sobre el pozo y hay que quitarlo (relativas al sitio).
static func pit_cell(net: Dictionary, x0: float, z0: float, x1: float, z1: float) -> bool:
	var s: PackedFloat32Array = net["segs"][0]
	var rnd: bool = net["round"]
	for corner in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		if _seg_f(corner.x, -0.4, corner.y, s, rnd) > -0.05:
			return false
	return true


## Altura del suelo en (x, z) (relativas al sitio) buscando desde "from" hacia
## abajo; INF si ahí no hay aire.
static func floor_y(net: Dictionary, x: float, z: float, from: float) -> float:
	var y := from
	if field(net, Vector3(x, y, z)) > 0.0:
		return INF
	for n in 30:
		var f := field(net, Vector3(x, y - 0.25, z))
		if f > 0.0:
			# Entre y y y - 0.25 está el suelo.
			var a := y
			var b := y - 0.25
			for k in 6:
				var m := (a + b) * 0.5
				if field(net, Vector3(x, m, z)) > 0.0:
					b = m
				else:
					a = m
			return a
		y -= 0.25
	return INF


# -------------------------------------------------------------------- malla

## Empieza a sacar la malla de la red. Hay que llamar a step hasta que
## devuelva true y luego a finish. "pal" es la paleta de la clase (Sites._palette).
static func begin(net: Dictionary, pal: Dictionary, seed_value: int) -> Dictionary:
	var box: AABB = net["aabb"]
	var x0 := floorf(box.position.x / CELL) * CELL
	var z0 := floorf(box.position.z / CELL) * CELL
	# Un nivel justo debajo del corte: las paredes llegan hasta el suelo del vestíbulo.
	var level := CLIP - 0.01
	var y0 := level - ceilf((level - box.position.y) / CELL) * CELL
	var nx := int(ceilf((box.end.x - x0) / CELL)) + 2
	var ny := int(ceilf((box.end.y - y0) / CELL)) + 2
	var nz := int(ceilf((box.end.z - z0) / CELL)) + 2
	var field_values := PackedFloat32Array()
	field_values.resize(nx * ny * nz)
	field_values.fill(BIG)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return {"net": net, "pal": pal, "x0": x0, "y0": y0, "z0": z0, "nx": nx, "ny": ny, "nz": nz, "f": field_values,
		"touched": PackedInt32Array(), "items": net["segs"].size() + net["halls"].size(), "item": 0, "phase": 0, "at": 0,
		"neg": PackedInt32Array(), "cell": PackedInt32Array(), "verts": PackedVector3Array(), "rng": rng,
		"tris": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(),
		"glow_tris": PackedVector3Array(), "glow_normals": PackedVector3Array(), "glow_colors": PackedColorArray()}


static func _idx(st: Dictionary, i: int, j: int, k: int) -> int:
	return (i * st["ny"] + j) * st["nz"] + k


## Trabaja hasta gastar "budget_us" microsegundos. true cuando la malla está hecha.
static func step(st: Dictionary, budget_us: int) -> bool:
	var t0 := Time.get_ticks_usec()
	while st["phase"] < 4:
		match int(st["phase"]):
			0:
				if _fill_item(st):
					st["phase"] = 1
					st["at"] = 0
			1:
				if _collect(st, t0, budget_us):
					st["phase"] = 2
					st["at"] = 0
					var cells := PackedInt32Array()
					cells.resize(st["nx"] * st["ny"] * st["nz"])
					cells.fill(-2)
					st["cell"] = cells
			2:
				if _vertices(st, t0, budget_us):
					st["phase"] = 3
					st["at"] = 0
			3:
				if _quads(st, t0, budget_us):
					st["phase"] = 4
		if Time.get_ticks_usec() - t0 > budget_us:
			break
	return st["phase"] >= 4


## Escribe en la rejilla el campo de un tramo o cúpula (el mínimo con lo que ya hay).
static func _fill_item(st: Dictionary) -> bool:
	var net: Dictionary = st["net"]
	var item: int = st["item"]
	var segs: Array = net["segs"]
	var rnd: bool = net["round"]
	var lo := Vector3()
	var hi := Vector3()
	var seg: PackedFloat32Array
	var hall: PackedFloat32Array
	if item < segs.size():
		seg = segs[item]
		var a := Vector3(seg[0], seg[1], seg[2])
		var b := Vector3(seg[0] + seg[3] * seg[5], seg[1] + seg[6], seg[2] + seg[4] * seg[5])
		var wide := maxf(seg[7], seg[8]) * 1.15 + CELL * 2.5
		lo = a.min(b) - Vector3(wide, CELL * 2.5, wide)
		hi = a.max(b) + Vector3(wide, maxf(seg[9], seg[10]) + CELL * 2.5, wide)
	else:
		hall = net["halls"][item - segs.size()]
		lo = Vector3(hall[0] - hall[3] - CELL * 2.5, hall[1] - CELL * 2.5, hall[2] - hall[3] - CELL * 2.5)
		hi = Vector3(hall[0] + hall[3] + CELL * 2.5, hall[1] + hall[4] + CELL * 2.5, hall[2] + hall[3] + CELL * 2.5)
	var ny: int = st["ny"]
	var nz: int = st["nz"]
	var x0: float = st["x0"]
	var y0: float = st["y0"]
	var z0: float = st["z0"]
	var i0 := maxi(int(floorf((lo.x - x0) / CELL)), 0)
	var i1 := mini(int(ceilf((hi.x - x0) / CELL)), st["nx"] - 1)
	var j0 := maxi(int(floorf((lo.y - y0) / CELL)), 0)
	var j1 := mini(int(ceilf((hi.y - y0) / CELL)), ny - 1)
	var k0 := maxi(int(floorf((lo.z - z0) / CELL)), 0)
	var k1 := mini(int(ceilf((hi.z - z0) / CELL)), nz - 1)
	var values: PackedFloat32Array = st["f"]
	var touched: PackedInt32Array = st["touched"]
	var is_seg := item < segs.size()
	for i in range(i0, i1 + 1):
		var px := x0 + i * CELL
		for j in range(j0, j1 + 1):
			var py := y0 + j * CELL
			var base := (i * ny + j) * nz
			for k in range(k0, k1 + 1):
				var pz := z0 + k * CELL
				var v := _seg_f(px, py, pz, seg, rnd) if is_seg else _hall_f(px, py, pz, hall)
				var at := base + k
				var old := values[at]
				if old >= BIG:
					touched.append(at)
				if v < old:
					values[at] = v
	st["touched"] = touched
	st["item"] = item + 1
	return st["item"] >= st["items"]


## Suma el ruido, corta en el suelo del vestíbulo y apunta los puntos de dentro.
static func _collect(st: Dictionary, t0: int, budget_us: int) -> bool:
	var net: Dictionary = st["net"]
	var noise: FastNoiseLite = net["noise"]
	var amp: float = float(net["noise_amp"]) * 4.0
	var values: PackedFloat32Array = st["f"]
	var touched: PackedInt32Array = st["touched"]
	var neg: PackedInt32Array = st["neg"]
	var ny: int = st["ny"]
	var nz: int = st["nz"]
	var x0: float = st["x0"]
	var y0: float = st["y0"]
	var z0: float = st["z0"]
	var n := touched.size()
	var at: int = st["at"]
	while at < n:
		var idx := touched[at]
		var k := idx % nz
		var j := (idx / nz) % ny
		var i := idx / (nz * ny)
		var p := Vector3(x0 + i * CELL, y0 + j * CELL, z0 + k * CELL)
		# Sin ruido junto al corte, para que el borde del pozo sea limpio.
		var f := values[idx] + noise.get_noise_3dv(p) * amp * clampf((CLIP - p.y) / 2.0, 0.0, 1.0)
		f = maxf(f, p.y - CLIP)
		values[idx] = f
		if f < 0.0:
			neg.append(idx)
		at += 1
		if at % 256 == 0 and Time.get_ticks_usec() - t0 > budget_us:
			break
	st["at"] = at
	st["neg"] = neg
	return at >= n


const CORNERS := [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(0, 1, 1)]
const EDGES := [[0, 1], [1, 2], [3, 2], [0, 3], [4, 5], [5, 6], [7, 6], [4, 7], [0, 4], [1, 5], [2, 6], [3, 7]]


## Un vértice por cada celda que cruza la superficie (media de los cortes de sus aristas).
static func _vertices(st: Dictionary, t0: int, budget_us: int) -> bool:
	var neg: PackedInt32Array = st["neg"]
	var cells: PackedInt32Array = st["cell"]
	var values: PackedFloat32Array = st["f"]
	var verts: PackedVector3Array = st["verts"]
	var ny: int = st["ny"]
	var nz: int = st["nz"]
	var nx: int = st["nx"]
	var x0: float = st["x0"]
	var y0: float = st["y0"]
	var z0: float = st["z0"]
	var at: int = st["at"]
	var total := neg.size()
	var corner_values := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
	while at < total:
		var idx := neg[at]
		var k := idx % nz
		var j := (idx / nz) % ny
		var i := idx / (nz * ny)
		for di in 2:
			for dj in 2:
				for dk in 2:
					var ci := i - di
					var cj := j - dj
					var ck := k - dk
					if ci < 0 or cj < 0 or ck < 0 or ci >= nx - 1 or cj >= ny - 1 or ck >= nz - 1:
						continue
					var cidx := (ci * ny + cj) * nz + ck
					if cells[cidx] != -2:
						continue
					var mixed := false
					var any_pos := false
					for c in 8:
						var o: Vector3i = CORNERS[c]
						var v := values[((ci + o.x) * ny + (cj + o.y)) * nz + ck + o.z]
						corner_values[c] = v
						if v >= 0.0:
							any_pos = true
					mixed = any_pos
					if not mixed:
						cells[cidx] = -1
						continue
					var sum := Vector3.ZERO
					var count := 0
					for e in EDGES:
						var va := corner_values[e[0]]
						var vb := corner_values[e[1]]
						if (va < 0.0) != (vb < 0.0):
							var t := va / (va - vb)
							var oa: Vector3i = CORNERS[e[0]]
							var ob: Vector3i = CORNERS[e[1]]
							sum += Vector3(oa).lerp(Vector3(ob), t)
							count += 1
					if count == 0:
						cells[cidx] = -1
						continue
					var local := sum / count
					cells[cidx] = verts.size()
					verts.append(Vector3(x0 + (ci + local.x) * CELL, y0 + (cj + local.y) * CELL, z0 + (ck + local.z) * CELL))
		at += 1
		if at % 64 == 0 and Time.get_ticks_usec() - t0 > budget_us:
			break
	st["at"] = at
	st["verts"] = verts
	return at >= total


## Un cuadrado (dos triángulos) por cada arista que cruza la superficie.
static func _quads(st: Dictionary, t0: int, budget_us: int) -> bool:
	var neg: PackedInt32Array = st["neg"]
	var cells: PackedInt32Array = st["cell"]
	var values: PackedFloat32Array = st["f"]
	var verts: PackedVector3Array = st["verts"]
	var ny: int = st["ny"]
	var nz: int = st["nz"]
	var nx: int = st["nx"]
	var at: int = st["at"]
	var total := neg.size()
	# El plano de corte: las aristas verticales que lo cruzan no hacen cuadrado
	# (así queda abierto hacia el vestíbulo).
	var cut_j := int(floorf((CLIP - float(st["y0"])) / CELL))
	while at < total:
		var idx := neg[at]
		var k := idx % nz
		var j := (idx / nz) % ny
		var i := idx / (nz * ny)
		# Las seis aristas desde este punto de dentro.
		for axis in 3:
			for sign in [-1, 1]:
				var ni: int = i + (sign if axis == 0 else 0)
				var nj: int = j + (sign if axis == 1 else 0)
				var nk: int = k + (sign if axis == 2 else 0)
				if ni < 0 or nj < 0 or nk < 0 or ni >= nx or nj >= ny or nk >= nz:
					continue
				if values[(ni * ny + nj) * nz + nk] < 0.0:
					continue
				if axis == 1 and mini(j, nj) == cut_j:
					continue
				# La celda más baja de la arista en cada eje.
				var li := mini(i, ni)
				var lj := mini(j, nj)
				var lk := mini(k, nk)
				var quad := []
				var ok := true
				for corner in 4:
					var oa := 0
					var ob := 0
					match corner:
						0:
							oa = -1; ob = -1
						1:
							oa = 0; ob = -1
						2:
							oa = 0; ob = 0
						_:
							oa = -1; ob = 0
					var ci := li
					var cj := lj
					var ck := lk
					match axis:
						0:
							cj += oa; ck += ob
						1:
							ci += oa; ck += ob
						_:
							ci += oa; cj += ob
					var v: int = cells[(ci * ny + cj) * nz + ck]
					if v < 0:
						ok = false
						break
					quad.append(verts[v])
				if not ok:
					continue
				# Mira hacia el aire (el punto de dentro).
				var toward := Vector3(-sign if axis == 0 else 0, -sign if axis == 1 else 0, -sign if axis == 2 else 0)
				_emit(st, quad[0], quad[1], quad[2], toward)
				_emit(st, quad[0], quad[2], quad[3], toward)
		at += 1
		if at % 64 == 0 and Time.get_ticks_usec() - t0 > budget_us:
			break
	st["at"] = at
	return at >= total


static func _emit(st: Dictionary, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 0.000001:
		return
	normal = normal.normalized()
	if normal.dot(toward) < 0.0:
		normal = -normal
		var swap := b
		b = c
		c = swap
	var pal: Dictionary = st["pal"]
	var rng: RandomNumberGenerator = st["rng"]
	var base: Color = (pal["base"] as Color).lightened(0.4) # las galerías se ven solo con linterna: algo más claras
	var shade := rng.randf_range(0.85, 1.1)
	var y := (a.y + b.y + c.y) / 3.0
	if pal.get("bands", false):
		shade *= 1.12 if int(floorf(y / 1.1)) % 2 == 0 else 0.86
	# Un poco más oscuro el techo y más claro el suelo, para leer la forma.
	shade *= 1.0 + normal.y * 0.08
	var color := Color(base.r * shade, base.g * shade, base.b * shade)
	var glow: bool = pal["glow_chance"] > 0.0 and rng.randf() < pal["glow_chance"] * NET_GLOW and absf(normal.y) < 0.6
	if glow:
		color = pal["glow"]
	var tris: PackedVector3Array = st["glow_tris"] if glow else st["tris"]
	var normals: PackedVector3Array = st["glow_normals"] if glow else st["normals"]
	var colors: PackedColorArray = st["glow_colors"] if glow else st["colors"]
	tris.append(a)
	tris.append(b)
	tris.append(c)
	for n in 3:
		normals.append(normal)
		colors.append(color)
	if glow:
		st["glow_tris"] = tris
		st["glow_normals"] = normals
		st["glow_colors"] = colors
	else:
		st["tris"] = tris
		st["normals"] = normals
		st["colors"] = colors


## Nodo con la malla, la colisión y las luces de las salas. Va en la capa 2,
## sin sol ni luna: solo lo alumbran sus luces y la linterna.
static func finish(st: Dictionary, root_position: Vector3) -> Node3D:
	var root := finish_mesh(st, root_position)
	finish_collision(st, root)
	finish_extras(st, root)
	return root


## Primera parte de finish: el nodo con la malla. Las tres partes se pueden
## hacer en fotogramas distintos.
static func finish_mesh(st: Dictionary, root_position: Vector3) -> Node3D:
	var pal: Dictionary = st["pal"]
	var root := Node3D.new()
	root.position = root_position
	var mesh := ArrayMesh.new()
	var rock_material := StandardMaterial3D.new()
	rock_material.vertex_color_use_as_albedo = true
	rock_material.roughness = pal["rough"]
	rock_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = st["tris"]
	arrays[Mesh.ARRAY_NORMAL] = st["normals"]
	arrays[Mesh.ARRAY_COLOR] = st["colors"]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, rock_material)
	if (st["glow_tris"] as PackedVector3Array).size() > 0:
		var glow_arrays := []
		glow_arrays.resize(Mesh.ARRAY_MAX)
		glow_arrays[Mesh.ARRAY_VERTEX] = st["glow_tris"]
		glow_arrays[Mesh.ARRAY_NORMAL] = st["glow_normals"]
		glow_arrays[Mesh.ARRAY_COLOR] = st["glow_colors"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, glow_arrays)
		var glow_material := StandardMaterial3D.new()
		glow_material.vertex_color_use_as_albedo = true
		glow_material.emission_enabled = true
		glow_material.emission = pal["glow"]
		glow_material.emission_energy_multiplier = 1.0
		glow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(1, glow_material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.layers = 2
	instance.visibility_range_end = 90.0
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)
	return root


## Segunda parte: la colisión.
static func finish_collision(st: Dictionary, root: Node3D) -> void:
	var faces: PackedVector3Array = (st["tris"] as PackedVector3Array).duplicate()
	if (st["glow_tris"] as PackedVector3Array).size() > 0:
		faces.append_array(st["glow_tris"])
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)


## Tercera parte: la rampa del pozo y las luces.
static func finish_extras(st: Dictionary, root: Node3D) -> void:
	var net: Dictionary = st["net"]
	var pal: Dictionary = st["pal"]
	_add_lip_ramp(net, pal, root)
	# Una luz sin sombras por sala y caverna, del color de la clase y solo para la capa 2.
	for hall: PackedFloat32Array in net["halls"]:
		var light := OmniLight3D.new()
		light.light_color = pal["light"]
		light.light_energy = pal["light_energy"] * (1.2 if hall[3] > 9.0 else 0.8)
		light.omni_range = hall[3] * 1.5 # sin sombras, así que no debe llegar a las galerías de al lado a través de la roca
		light.light_cull_mask = 2
		light.shadow_enabled = false
		light.position = Vector3(hall[0], hall[1] + hall[4] * 0.5, hall[2])
		root.add_child(light)


## Rampa entre el borde del terreno que queda junto al pozo y el suelo de la
## bajada. Los cuadros del terreno que no caen enteros sobre el pozo se quedan
## a la altura del suelo del vestíbulo, y el suelo de la bajada ya está más
## abajo: sin rampa hay un escalón de ~2 m que impide volver a subir. La malla de
## la red (celdas de 1,25 m) no puede dibujar una cuña tan fina, así que va
## aparte: dos prismas con su colisión. El primero baja hasta LIP_HEADROOM bajo
## el borde donde vuelve el terreno (techo); el segundo sigue por debajo del
## techo, LIP_RAMP_SLOPE por metro, hasta juntarse con el suelo.
static func _add_lip_ramp(net: Dictionary, pal: Dictionary, root: Node3D) -> void:
	var pit: Dictionary = net["pit"]
	var join: float = pit["join"]
	if join <= 0.0:
		return
	var from: Vector2 = pit["from"]
	var dir: Vector2 = pit["dir"]
	var side := Vector2(-dir.y, dir.x)
	var lip: float = pit["lip"]
	var roof: float = pit["roof"]
	var y_join := -LIP_HEADROOM - LIP_RAMP_SLOPE * (join - roof)
	# (distancia, altura): la superficie de la rampa.
	var top := [Vector2(lip, 0.0), Vector2(roof, -LIP_HEADROOM), Vector2(join, y_join)]
	var tris := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var base: Color = (pal["base"] as Color).lightened(0.4)
	var body := StaticBody3D.new()
	for k in 2:
		var p0: Vector2 = top[k]
		var p1: Vector2 = top[k + 1]
		var depth := minf(p0.y, p1.y) - 1.5
		var section := [p0, p1, Vector2(p1.x, depth), Vector2(p0.x, depth)]
		var points := PackedVector3Array()
		for lateral: float in [-LIP_RAMP_HALF, LIP_RAMP_HALF]:
			for sec: Vector2 in section:
				var q := from + dir * sec.x + side * lateral
				points.append(Vector3(q.x, sec.y, q.y))
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		var slope := (p0.y - p1.y) / (p1.x - p0.x)
		var normal := Vector3(slope * dir.x, 1.0, slope * dir.y).normalized()
		for tri in [[points[0], points[1], points[5]], [points[0], points[5], points[4]]]:
			for v: Vector3 in tri:
				tris.append(v)
				normals.append(normal)
				colors.append(base)
	root.add_child(body)
	# Cortinas bajo el borde del terreno que queda a los lados del pozo: el terreno es una
	# superficie sin grosor y, a ras, por debajo del borde se colaba el fondo en una línea de píxeles.
	var curtain_depth := 1.6
	for lateral: float in [-GRID, GRID]:
		var q0 := from + dir * (lip - 0.2) + side * lateral
		var q1 := from + dir * (roof + 1.2) + side * lateral
		var corners := [Vector3(q0.x, 0.02, q0.y), Vector3(q1.x, 0.02, q1.y), Vector3(q1.x, -curtain_depth, q1.y), Vector3(q0.x, -curtain_depth, q0.y)]
		for tri in [[corners[0], corners[1], corners[2]], [corners[0], corners[2], corners[3]]]:
			for v: Vector3 in tri:
				tris.append(v)
				normals.append(Vector3(side.x, 0.0, side.y) * -signf(lateral))
				colors.append(base.darkened(0.3))
	# Y otra en el borde donde vuelve el terreno (el techo), de lado a lado.
	var e0 := from + dir * roof + side * -GRID
	var e1 := from + dir * roof + side * GRID
	var end_corners := [Vector3(e0.x, 0.02, e0.y), Vector3(e1.x, 0.02, e1.y), Vector3(e1.x, -curtain_depth, e1.y), Vector3(e0.x, -curtain_depth, e0.y)]
	for tri in [[end_corners[0], end_corners[1], end_corners[2]], [end_corners[0], end_corners[2], end_corners[3]]]:
		for v: Vector3 in tri:
			tris.append(v)
			normals.append(Vector3(-dir.x, 0.0, -dir.y))
			colors.append(base.darkened(0.3))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = tris
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = pal["rough"]
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.layers = 2
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)
