extends Node
## Registro de tirones. Mide la duración real de cada fotograma; los de más de
## THRESHOLD_MS se apuntan en user://tirones.txt con la posición, el tiempo de
## script, de física y de dibujo (CPU y GPU, 0 si el motor no lo da) y los pasos
## de preparación del terreno que se hicieron en ese fotograma y el anterior.
## F3 enseña además el peor fotograma de los últimos WINDOW_S segundos.

const THRESHOLD_MS := 33.0
const WINDOW_S := 10.0
const PATH := "user://tirones.txt"
const MAX_BYTES := 2000000

var world: Node3D
## false durante la pantalla de carga (los fotogramas lentos de allí son esperados).
var enabled := false
## Duración (ms) del último fotograma y cuántos tirones se han apuntado.
var last_ms := 0.0
var count := 0
var _ring := [] # [segundo, ms]
var _last_us := 0
var _frames := 0
var _previous_steps := []
var _file: FileAccess


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Lo último de cada fotograma, cuando el terreno ya ha hecho su trabajo.
	process_priority = 1000
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(PATH) else FileAccess.WRITE
	_file = FileAccess.open(PATH, mode)
	if _file != null:
		if _file.get_length() > MAX_BYTES:
			_file = FileAccess.open(PATH, FileAccess.WRITE)
		_file.seek_end()
		_file.store_line("== Sesión %s | Godot %s | %s | %s | %s ==" % [
			Time.get_datetime_string_from_system(), Engine.get_version_info()["string"],
			OS.get_name(), RenderingServer.get_video_adapter_name(), OS.get_processor_name()])
		_file.flush()


func worst_recent_ms() -> float:
	var worst := 0.0
	for entry in _ring:
		worst = maxf(worst, entry[1])
	return worst


func file_path() -> String:
	return ProjectSettings.globalize_path(PATH)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_us == 0:
		_last_us = now
		return
	last_ms = (now - _last_us) / 1000.0
	_last_us = now
	_frames += 1
	var second := now / 1000000.0
	_ring.append([second, last_ms])
	while not _ring.is_empty() and second - float(_ring[0][0]) > WINDOW_S:
		_ring.pop_front()
	var land = world.get("land") if world != null else null
	var steps: Array = land.take_steps() if land != null else []
	if enabled and last_ms > THRESHOLD_MS and _file != null:
		count += 1
		_file.store_line(_describe(second, land, _previous_steps + steps))
		_file.flush()
	_previous_steps = steps


func _describe(second: float, land, steps: Array) -> String:
	var viewport := get_viewport().get_viewport_rid()
	var where := Vector3.ZERO
	var player = world.get("player") if world != null else null
	if player != null:
		where = player.global_position
	var text := "t=%.1fs dt=%.0f ms | script %.1f física %.1f dibujo CPU %.1f GPU %.1f | pos (%d, %d) | " % [
		second, last_ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(viewport),
		RenderingServer.viewport_get_measured_render_time_gpu(viewport), where.x, where.z]
	if steps.is_empty():
		return text + "terreno: sin pasos"
	var parts := []
	for step in steps:
		parts.append("%s (%d,%d) %.1f ms" % [step[0], step[1].x, step[1].y, step[2]])
	return text + "terreno: " + ", ".join(parts)
