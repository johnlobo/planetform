extends Area3D
## Superficie de los lagos que aparecen con el Deshielo. El rayo de la
## herramienta la detecta para recoger agua, que no se agota.

const AMOUNT := 1

var resource_type := "agua"


func get_hint() -> String:
	return "Agua · mantén clic para recoger"


# El rendimiento del taladro se aplica como en los depósitos.
func harvest(yield_rate: float, room := 1 << 30) -> int:
	return mini(AMOUNT * Game.roll_yield(yield_rate), room)
