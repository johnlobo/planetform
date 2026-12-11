extends StaticBody3D
## Chatarra suelta de un resto de nave. Con la herramienta de desmontaje se
## convierte en hierro (o en una placa, la "placa de casco"), una sola vez:
## el id se guarda en Game.salvaged.

var scrap_id := ""
var label := "Chatarra"
var reward := {"hierro": 1}


func get_hint() -> String:
	return "%s · desmontar (3) para sacar %s" % [label, Game.cost_text(reward)]
