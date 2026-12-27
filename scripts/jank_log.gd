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

# Lo que tardó cada parte del juego en el fotograma que va (etiqueta -> ms): se
# apunta con add() y solo sale en el registro lo que pasa de MARK_MIN_MS.
const MARK_MIN_MS := 2.0
static var _marks := {}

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
var _previous_marks := []
var _file: FileAccess
var _frame_start := 0
var _in_process := 0.0
var _physics_start := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Lo último de cada fotograma, cuando el terreno ya ha hecho su trabajo.
	process_priority = 1000
	# Un nodo que corre el primero de cada fotograma: así se sabe cuánto pasa desde
	# que empieza el proceso hasta que acaba el último nodo (en_proceso), y cuánto
	# queda fuera (mensajes diferidos, liberaciones, física, dibujo).
	var probe := Probe.new()
	probe.jank = self
	add_child(probe)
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


## Suma al fotograma actual lo que tardó "label" desde t0 (Time.get_ticks_usec()).
static func add(label: String, t0: int) -> void:
	_marks[label] = float(_marks.get(label, 0.0)) + (Time.get_ticks_usec() - t0) / 1000.0


static func _take_marks() -> Dictionary:
	var marks := _marks
	_marks = {}
	return marks


class Probe extends Node:
	var jank

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = -1000000

	func _process(_delta: float) -> void:
		jank._frame_start = Time.get_ticks_usec()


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
	_in_process = (now - _frame_start) / 1000.0 if _frame_start > 0 else 0.0
	var land = world.get("land") if world != null else null
	var steps: Array = land.take_steps() if land != null else []
	var marks := _take_marks()
	var current := []
	current.append("nodos de este fotograma %.1f ms" % _in_process)
	for label in marks:
		if marks[label] >= MARK_MIN_MS:
			current.append("%s %.1f ms" % [label, marks[label]])
	var slow := _previous_marks + current
	if enabled and last_ms > THRESHOLD_MS and _file != null:
		count += 1
		_file.store_line(_describe(second, land, _previous_steps + steps, slow))
		_file.flush()
	_previous_steps = steps
	_previous_marks = current


func _describe(second: float, land, steps: Array, marks: Array) -> String:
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
	var parts := []
	for step in steps:
		parts.append("%s (%d,%d) %.1f ms" % [step[0], step[1].x, step[1].y, step[2]])
	text += "terreno: " + (", ".join(parts) if not parts.is_empty() else "sin pasos")
	return text + " | partes lentas: " + (", ".join(marks) if not marks.is_empty() else "ninguna")
