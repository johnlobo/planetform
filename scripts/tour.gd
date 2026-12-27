extends Node
## Recorrido automático para medir tirones sin jugar:
##   godot --path <carpeta> -- --tour [--tour-passes=3] [--tour-speed=12]
## Parte de una partida nueva (no toca la guardada) y recorre cápsula, cueva,
## nave principal, otra cueva, volcán y una tercera cueva a velocidad de róver,
## varias veces. Al final escribe el resumen en user://tour_resumen.txt, lo
## imprime y cierra el juego. Un parón que sale en el mismo sitio en todas las
## pasadas es del juego; uno que sale solo en una probablemente es de otro programa.

const SPIKE_MS := 50.0
const BIN_M := 40.0 # los parones se agrupan por tramos de esta longitud
const OUT_PATH := "user://tour_resumen.txt"

var _world: Node3D
var _jank: Node
var _route := [] # [{"name", "pos"}]
var _passes := 3
var _speed := 12.0
var _pass := 0
var _seg := 0
var _travelled := 0.0 # metros dentro del tramo actual
var _pos := Vector3.ZERO
var _frames := [] # por fotograma: [pasada, tramo, bin, ms, x, z]
var _started := false


static func requested() -> bool:
	return "--tour" in OS.get_cmdline_user_args()


static func _option(name: String, fallback: float) -> float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name + "="):
			return float(arg.substr(name.length() + 1))
	return fallback


func start(world: Node3D, jank: Node) -> void:
	_world = world
	_jank = jank
	_passes = maxi(1, int(_option("--tour-passes", 3.0)))
	_speed = _option("--tour-speed", 12.0)
	process_priority = 1001 # después del registro de tirones: ya tiene los ms de este fotograma
	var land = world.land
	var caves := []
	var ship := {}
	for site in land.sites():
		if site["type"] == "cueva" and site.has("net"):
			caves.append(site)
		elif site["type"] == "nave" and site.get("big", false):
			ship = site
	caves.sort_custom(func(a, b): return (a["pos"] as Vector3).length() < (b["pos"] as Vector3).length())
	_route = [{"name": "cápsula", "pos": Vector3(0, 0, 30)}]
	_route.append({"name": "cueva 1", "pos": caves[0]["pos"]})
	if not ship.is_empty():
		_route.append({"name": "nave principal", "pos": ship["pos"]})
	_route.append({"name": "cueva 2", "pos": caves[1]["pos"]})
	_route.append({"name": "volcán", "pos": Vector3(560, 0, 120)})
	_route.append({"name": "cueva 3", "pos": caves[2]["pos"]})
	_pos = _route[0]["pos"]
	_started = true
	print("TOUR %d pasadas, %.0f m/s, registro en %s" % [_passes, _speed, _jank.file_path()])


func _process(delta: float) -> void:
	if not _started:
		return
	# Que no se muera durante los minutos que dura.
	Game.player_oxygen = Game.PLAYER_O2_MAX
	Game.warmth = Game.WARMTH_MAX
	Game.hunger = Game.HUNGER_MAX
	var target: Vector3 = _route[_seg + 1]["pos"]
	var flat := Vector3(target.x - _pos.x, 0, target.z - _pos.z)
	var step := _speed * delta
	if flat.length() <= step:
		_seg += 1
		_travelled = 0.0
		if _seg + 1 >= _route.size():
			_pass += 1
			_seg = 0
			if _pass >= _passes:
				_finish()
				return
			_pos = _route[0]["pos"]
	else:
		_pos += flat.normalized() * step
		_travelled += step
	var player = _world.player
	player.global_position = Vector3(_pos.x, _world.surface_height(_pos.x, _pos.z) + 1.5, _pos.z)
	player.velocity = Vector3.ZERO
	_frames.append([_pass, _seg, int(_travelled / BIN_M), _jank.last_ms, _pos.x, _pos.z])


func _finish() -> void:
	_started = false
	var lines := PackedStringArray()
	lines.append("Recorrido: %d pasadas a %.0f m/s. Ruta: %s" % [_passes, _speed, " → ".join(_route.map(func(r): return r["name"]))])
	var spikes := {} # (tramo, bin) -> pasadas en que hubo un parón
	for p in _passes:
		var times := []
		var worst := []
		for f in _frames:
			if f[0] == p:
				times.append(f[3])
				worst.append(f)
				if f[3] > SPIKE_MS:
					var key := Vector2i(f[1], f[2])
					if not spikes.has(key):
						spikes[key] = {}
					spikes[key][p] = maxf(float(spikes[key].get(p, 0.0)), f[3])
		if times.is_empty():
			continue
		times.sort()
		var n := times.size()
		lines.append("")
		lines.append("Pasada %d: %d fotogramas, mediana %.1f ms, p95 %.1f, p99 %.1f, máximo %.1f" % [p + 1, n, times[n / 2], times[int(n * 0.95)], times[int(n * 0.99)], times[n - 1]])
		var counts := []
		for limit in [25, 33, 50, 100, 200]:
			counts.append(">%d ms: %d" % [limit, times.filter(func(t): return t > limit).size()])
		lines.append("  " + ", ".join(counts))
		worst.sort_custom(func(a, b): return a[3] > b[3])
		for f in worst.slice(0, 8):
			lines.append("  %.0f ms en (%d, %d), tramo %s → %s" % [f[3], f[4], f[5], _route[f[1]]["name"], _route[f[1] + 1]["name"]])
	lines.append("")
	lines.append("Parones de más de %.0f ms por sitio (tramos de %.0f m):" % [SPIKE_MS, BIN_M])
	var keys := spikes.keys()
	keys.sort_custom(func(a, b): return a.x < b.x or (a.x == b.x and a.y < b.y))
	for key in keys:
		var passes: Dictionary = spikes[key]
		var kind := "EN TODAS LAS PASADAS (del juego)" if passes.size() == _passes and _passes > 1 else ("solo en %d de %d" % [passes.size(), _passes])
		var detail := []
		for p in passes:
			detail.append("pasada %d: %.0f ms" % [p + 1, passes[p]])
		lines.append("  %s → %s, a %d m del inicio del tramo: %s (%s)" % [_route[key.x]["name"], _route[key.x + 1]["name"], key.y * int(BIN_M), kind, ", ".join(detail)])
	if keys.is_empty():
		lines.append("  ninguno")
	lines.append("")
	var costs: Dictionary = _world.land.step_costs()
	var names := costs.keys()
	names.sort()
	lines.append("Lo que más tardó cada clase de paso del terreno (ms):")
	for name in names:
		lines.append("  %s: %.1f" % [name, costs[name]])
	lines.append("")
	lines.append("Tirones apuntados en %s: %d" % [_jank.file_path(), _jank.count])
	var text := "\n".join(lines)
	print(text)
	var file := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(text + "\n")
		file.close()
		print("Resumen en ", ProjectSettings.globalize_path(OUT_PATH))
	get_tree().quit()
