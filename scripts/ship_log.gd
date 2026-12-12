extends StaticBody3D
## Consola de la bitácora en el puente de la nave principal: con E o clic abre
## el panel con lo que pasó (el HUD lo pinta) y marca los restos en el mapa.


func get_hint() -> String:
	return "Bitácora de la nave · E o clic para leer"


func read_log() -> void:
	Game.ship_log_requested.emit()
