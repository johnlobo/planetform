extends OmniLight3D
const JankLog := preload("res://scripts/jank_log.gd")
## Luz de la nave que no es fija: "flicker" parpadea (el pasillo) y "reactor"
## brilla azul y de vez en cuando suelta una chispa naranja.

var mode := "flicker"
var _base := 1.0
var _base_color := Color.WHITE
var _timer := 0.0


func _ready() -> void:
	_base = light_energy
	_base_color = light_color
	_timer = randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	var jank_t := Time.get_ticks_usec()
	_process_body(delta)
	JankLog.add("luces nave._process", jank_t)


func _process_body(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	if mode == "flicker":
		light_energy = _base * (randf_range(0.0, 0.25) if light_energy > _base * 0.5 and randf() < 0.45 else 1.0)
		_timer = randf_range(0.04, 0.2) if light_energy < _base * 0.5 else randf_range(0.3, 2.2)
	elif light_color == _base_color:
		# Chispa: un destello naranja corto.
		light_color = Color(1.0, 0.6, 0.2)
		light_energy = _base * 2.2
		_timer = randf_range(0.05, 0.14)
	else:
		light_color = _base_color
		light_energy = _base
		_timer = randf_range(2.5, 8.0)
