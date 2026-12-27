extends RefCounted
## Misiones: la cadena de la historia (MAIN, una activa cada vez, sin premio) y
## las secundarias de exploración (SIDE, todas a la vez, cada una con premio).
## Son datos puros: Game guarda el estado y llama a is_met / count_of.
##
## Condiciones (diccionario; "n" es la cantidad que se pide):
##   {"tutorial": n}        la guía del principio ha llegado al paso n
##   {"tool": "build"}      se tiene la herramienta de construcción
##   {"machine": id, "n"}   construcciones de ese tipo colocadas
##   {"plants": n}          árboles (también los modificados) plantados
##   {"modules": n}         módulos de la base
##   {"doors": n}           puertas colocadas
##   {"site": {"type", "kind"}, "n"}  sitios visitados de ese tipo (y clase)
##   {"flag": nombre}       una variable booleana de Game
##   {"refuge": true}       se ha visitado el refugio de la tripulación
##   {"logs": n}            grabaciones de los restos oídas
##   {"stage": n}           etapa de terraformación alcanzada
##   {"vehicle": id}        se tiene ese vehículo
##   {"crates": n} {"salvaged": n} {"rover_m": n} {"found": id}
##   {"zone": [formas]}     el jugador está en alguna de las zonas
##   {"all": [condiciones]} todas a la vez

const WorldLayout := preload("res://scripts/world_layout.gd")

## Cuántas grabadoras hay (una por resto de la estela).
const LOG_COUNT := 6

## Mensajes de las grabadoras, de la más cercana a la nave (1) al salar (6).
const LOGS := [
	{"who": "Capitana Inés Valdés", "text": "Salimos hacia el salar siguiendo la estela, con oxígeno para tres días. Vamos a recoger lo que se soltó de la nave. Si alguien oye esto: seguimos juntos y seguimos vivos."},
	{"who": "Ingeniero Tomás Okafor", "text": "Hemos rescatado piezas del motor. La radio sirve, pero no tenemos energía para emitir. Necesitamos paneles, y sacar algo de calor del suelo."},
	{"who": "Bióloga Lena Varga", "text": "Hay sal en el fondo de la cuenca. Mezclada con verduras conserva la comida mucho más tiempo. Si encuentras sal, aprovéchala."},
	{"who": "Doctor Rafael Ibarra", "text": "Uno de los nuestros está herido y la noche aquí es lo peor: el frío cala hasta el hueso. Hay que dormir bajo techo y no alejarse sin calor."},
	{"who": "Capitana Inés Valdés", "text": "Desde el salar se ve humo al este: el volcán. Si el suelo está caliente allí, quizá haya energía y abrigo. Mañana vamos a mirar."},
	{"who": "Ingeniero Tomás Okafor", "text": "Hemos encontrado un tubo de lava con una caverna sellable, a un kilómetro del salar. Queda marcado en el enlace de la nave. Nos refugiamos allí."},
]

## Cadena de la historia. "target" dice a qué sitio apunta la marca en pantalla.
const MAIN := [
	{"id": "1.1", "act": "Aterrizaje", "title": "Coge tus provisiones del almacén de pared",
		"text": "La cápsula trae raciones y botellas de oxígeno en el almacén de la pared. Pulsa E sobre él.",
		"cond": {"tutorial": 2}},
	{"id": "1.2", "act": "Aterrizaje", "title": "Fabrica la herramienta de construcción",
		"text": "El fabricador de la pared (E) hace herramientas con hierro y silicio. Recoge los depósitos de alrededor con el clic.",
		"cond": {"tool": "build"}},
	{"id": "1.3", "act": "Aterrizaje", "title": "Construye un panel solar",
		"text": "Todo lo que levantes necesita energía. Pulsa 2 para construir; el menú de Tecnología tiene los paneles.",
		"cond": {"machine": "panel", "n": 1}},
	{"id": "1.4", "act": "Aterrizaje", "title": "Construye un generador de oxígeno",
		"text": "Empieza por el aire: cada generador sube el oxígeno del planeta (menú Terraformación).",
		"cond": {"machine": "generador", "n": 1}},
	{"id": "1.5", "act": "Aterrizaje", "title": "Construye un módulo de hábitat con puerta",
		"text": "Un módulo cerrado te protege del frío y de la intemperie. Colócalo y ponle una puerta en una pared.",
		"cond": {"all": [{"modules": 1}, {"doors": 1}]}},
	{"id": "2.1", "act": "La estela", "title": "Ve a la nave principal",
		"text": "La cápsula capta una señal débil al suroeste, a unos 250 m: es la nave colonial Alba, que cayó meses antes que tú.",
		"cond": {"site": {"type": "nave", "kind": "principal"}, "n": 1}, "target": "ship"},
	{"id": "2.2", "act": "La estela", "title": "Lee la bitácora del puente",
		"text": "En el puente de la nave hay una consola con la bitácora. Dice qué le pasó a la tripulación y dónde buscarla.",
		"cond": {"flag": "ship_log_read"}},
	{"id": "2.3", "act": "La estela", "title": "Reúne 3 fragmentos y construye el enlace satelital",
		"text": "Los fragmentos del plano están en las cajas de suministros de los restos y las cuevas. El enlace da acceso al mapa por satélite (M).",
		"cond": {"machine": "antena", "n": 1}},
	{"id": "2.4", "act": "La estela", "title": "Escucha las grabaciones de los restos",
		"text": "La tripulación dejó una grabadora en cada resto de la estela, desde la nave hasta el salar. Con E se oyen; la última marca el refugio en el mapa por satélite.",
		"cond": {"logs": LOG_COUNT}, "target": "log"},
	{"id": "3.1", "act": "El refugio", "title": "Fabrica un róver",
		"text": "El refugio queda lejos de la base, hacia el volcán. Un róver ahorra mucho camino (hace falta la Primera neblina).",
		"cond": {"vehicle": "rover"}},
	{"id": "3.2", "act": "El refugio", "title": "Llega al refugio del tubo de lava",
		"text": "La grabación 6 marcó en el mapa por satélite (M) el tubo de lava donde se refugiaron, en las faldas del volcán. La entrada mira cuesta abajo: hay que rodear la loma.",
		"cond": {"refuge": true}, "target": "refuge"},
	{"id": "3.3", "act": "El refugio", "title": "Repara la escotilla (1 circuito y 1 placa)",
		"text": "Al fondo de las galerías, la caverna está cerrada con una escotilla hecha de chapa de la nave. Llévale un circuito y una placa de aleación y pulsa E.",
		"cond": {"flag": "hatch_open"}},
	{"id": "3.4", "act": "El refugio", "title": "Escucha el último mensaje de la tripulación",
		"text": "Dentro de la caverna hay cuatro cápsulas de hibernación y una consola con un mensaje grabado.",
		"cond": {"flag": "final_heard"}},
	{"id": "4.1", "act": "Terminar su misión", "title": "Llega al Deshielo (50 %)",
		"text": "La misión de la Alba era hacer habitable el planeta. Sube el índice de terraformación hasta el Deshielo.",
		"cond": {"stage": 2}},
	{"id": "4.2", "act": "Terminar su misión", "title": "Planta musgo y construye un bancal",
		"text": "Con el hielo derretido hay agua: el musgo sube la biomasa y el bancal da verduras.",
		"cond": {"all": [{"machine": "musgo", "n": 1}, {"machine": "cultivo", "n": 1}]}},
	{"id": "4.3", "act": "Terminar su misión", "title": "Construye un compresor atmosférico",
		"text": "Sin presión el agua se evapora. El compresor atmosférico espesa la atmósfera.",
		"cond": {"machine": "compresor", "n": 1}},
	{"id": "4.4", "act": "Terminar su misión", "title": "Llega a las Lluvias (75 %)",
		"text": "Cuando el aire y el calor lleguen a su punto, empezará a llover.",
		"cond": {"stage": 3}},
	{"id": "4.5", "act": "Terminar su misión", "title": "Planta 5 árboles",
		"text": "Los árboles son el último empujón de la biomasa. Necesitan semillas y agua.",
		"cond": {"plants": 5}},
	{"id": "4.6", "act": "Terminar su misión", "title": "Construye la torre atmosférica",
		"text": "La torre atmosférica es lo más potente que se puede construir para la presión. Su plano está a trozos en cajas y cuevas.",
		"cond": {"machine": "torre", "n": 1}},
	{"id": "4.7", "act": "Terminar su misión", "title": "Llega a Habitable (100 %)",
		"text": "Un último esfuerzo y el planeta será habitable.",
		"cond": {"stage": 4}},
	{"id": "4.8", "act": "Terminar su misión", "title": "Vuelve al refugio y deja una placa con sus nombres",
		"text": "El planeta ya es habitable: la misión de la Alba está cumplida. Deja junto a la escotilla una placa con sus nombres, como pidió la capitana.",
		"cond": {"flag": "plaque_placed"}, "target": "refuge"},
]

## Secundarias de exploración: visibles desde el principio y en cualquier orden.
## "where" es hacia dónde queda desde la cápsula (el norte es -Z); "reward" lo
## que da al cumplirse ("fragmento" es un fragmento de plano; si ya no queda
## ninguno, un chip); "note" sale al cumplirla, como una nota de la tripulación.
const SIDE := [
	{"id": "lago", "title": "Llega a la orilla del lago", "where": "Norte, ~220 m",
		"cond": {"zone": [{"circle": WorldLayout.LAKE, "r": 65.0}]},
		"reward": {"cobre": 2, "silicio": 2}, "note": "Agua líquida bajo una costra de hielo: aquí se puede empezar de verdad."},
	{"id": "polo_rios", "title": "Encuentra dónde nacen los ríos del polo", "where": "Norte, ~600 m",
		"cond": {"zone": [{"circle": WorldLayout.RIVERS[0]["pts"][0], "r": 25.0}, {"circle": WorldLayout.RIVERS[1]["pts"][0], "r": 25.0}]},
		"reward": {"cuarzo": 2}, "note": "El hielo del polo se derrite despacio y baja hasta el lago. Todo el agua del planeta viene de aquí."},
	{"id": "polo", "title": "Pisa el hielo del polo", "where": "Norte, ~520 m",
		"cond": {"zone": [{"north": WorldLayout.POLE_Z}]},
		"reward": {"titanio": 1, "hielo": 2}, "note": "Hielo hasta el horizonte. Cuesta imaginar que algún día esto sea un mar."},
	{"id": "salar", "title": "Cruza el salar", "where": "Suroeste, ~640 m",
		"cond": {"zone": [{"circle": WorldLayout.SALT, "r": 60.0}]},
		"reward": {"sal": 3}, "note": "Una llanura blanca y plana, el fondo de un mar que ya no está. La tripulación pasó por aquí."},
	{"id": "oxido", "title": "Adéntrate en el desierto de óxido", "where": "Suroeste, ~550 m",
		"cond": {"zone": [{"rust": 100.0}]},
		"reward": {"hierro": 3, "placa": 1}, "note": "Tanto hierro oxidado que el suelo parece sangre seca. Y de día, un horno."},
	{"id": "rio_salar", "title": "Sigue el río del lago hasta el salar", "where": "Suroeste, ~650 m",
		"cond": {"zone": [{"circle": WorldLayout.RIVERS[2]["pts"][4], "r": 25.0}]},
		"reward": {"circuito": 1}, "note": "El río muere en la sal. Al llegar aquí el agua se evapora sin dejar rastro."},
	{"id": "basalto", "title": "Pisa el basalto del volcán", "where": "Este, ~400 m",
		"cond": {"zone": [{"circle": WorldLayout.VOLCANO, "r": WorldLayout.VOLCANO_BASALT}]},
		"reward": {"cobre": 2, "titanio": 1}, "note": "Roca negra y caliente bajo las botas: el planeta aún está vivo por dentro."},
	{"id": "crater_volcan", "title": "Asómate al cráter del volcán", "where": "Este, ~570 m",
		"cond": {"zone": [{"circle": WorldLayout.VOLCANO, "r": 35.0}]},
		"reward": {"iridio": 1}, "note": "Hay un resplandor al fondo del cráter. Si esto despierta, no habrá refugio que valga."},
	{"id": "muro", "title": "Llega al muro del fin del mundo", "where": "Cualquier dirección, ~950 m",
		"cond": {"zone": [{"wall": 950.0}]},
		"reward": {"chip": 1}, "note": "Una pared de roca imposible de escalar. Más allá no hay nada que alcanzar a pie."},
	{"id": "crateres3", "title": "Visita 3 cráteres", "where": "Noreste, ~1 km",
		"cond": {"site": {"type": "crater"}, "n": 3},
		"reward": {"fragmento": 1}, "note": "Meteoritos caídos hace siglos. Algunos todavía guardan metal que no es de aquí."},
	{"id": "crateres10", "title": "Visita todos los cráteres", "where": "Noreste, ~1 km",
		"cond": {"site": {"type": "crater"}, "n": 0},
		"reward": {"iridio": 1, "chip": 1}, "note": "Un campo entero de impactos. Quien lo mapeó se dejó una baliza en cada uno."},
	{"id": "cuevas_clases", "title": "Entra en una cueva de cada clase", "where": "Volcán, polo y cordilleras",
		"cond": {"all": [{"site": {"type": "cueva", "kind": "lava"}, "n": 1}, {"site": {"type": "cueva", "kind": "hielo"}, "n": 1}, {"site": {"type": "cueva", "kind": "falda"}, "n": 1}]},
		"reward": {"circuito": 1, "cuarzo": 1}, "note": "Tubos de lava, grutas de hielo y cuevas de roca: tres formas de esconderse del frío."},
	{"id": "cuevas_hielo", "title": "Visita 3 cuevas de hielo", "where": "Norte, ~480 m",
		"cond": {"site": {"type": "cueva", "kind": "hielo"}, "n": 3},
		"reward": {"cuarzo": 2}, "note": "El hielo azul de dentro es más antiguo que la propia atmósfera."},
	{"id": "cuevas5", "title": "Baja a 5 cavernas", "where": "Cualquier cueva",
		"cond": {"site": {"type": "cueva"}, "n": 5},
		"reward": {"chip": 1}, "note": "Cuanto más se baja, más silencio. Es fácil perder la cuenta del tiempo."},
	{"id": "cuevas12", "title": "Visita 12 cuevas", "where": "Cualquier cueva",
		"cond": {"site": {"type": "cueva"}, "n": 12},
		"reward": {"fragmento": 1}, "note": "Ya conoces el subsuelo mejor que nadie en la Alba."},
	{"id": "cajas", "title": "Abre 10 cajas de suministros", "where": "Restos, nave y cuevas",
		"cond": {"crates": 10}, "reward": {"placa": 2}, "note": "Lo que la Alba traía para una colonia entera, repartido por todo el mapa."},
	{"id": "chatarra", "title": "Desmonta 5 chatarras de los restos", "where": "Restos de la estela",
		"cond": {"salvaged": 5}, "reward": {"hierro": 2, "circuito": 1}, "note": "Lo que sirvió para volar ahora sirve para construir."},
	{"id": "rover2km", "title": "Recorre 2 km en róver", "where": "Donde quieras",
		"cond": {"rover_m": 2000}, "reward": {"titanio": 2}, "note": "Dos kilómetros de polvo detrás de ti y la batería todavía aguanta."},
	{"id": "iridio", "title": "Consigue tu primer iridio", "where": "Cuevas y cráteres",
		"cond": {"found": "iridio"}, "reward": {"chip": 1}, "note": "El metal más raro del planeta. Con él se hacen los aparatos de verdad."},
]


static func main_index(id: String) -> int:
	for i in MAIN.size():
		if MAIN[i]["id"] == id:
			return i
	return -1


static func side_mission(id: String) -> Dictionary:
	for s in SIDE:
		if s["id"] == id:
			return s
	return {}


## Cuántas hay y cuántas pide una condición que se puede contar: Vector2i(tiene,
## pide), o Vector2i(-1, 0) si no es de las que se cuentan.
static func count_of(cond: Dictionary) -> Vector2i:
	var need := int(cond.get("n", 1))
	if cond.has("machine"):
		return Vector2i(int(Game.machine_counts.get(cond["machine"], 0)), need)
	if cond.has("plants"):
		return Vector2i(int(Game.machine_counts.get("arbol", 0)) + int(Game.machine_counts.get("arbol_modificado", 0)), int(cond["plants"]))
	if cond.has("modules"):
		var modules := 0
		for m in Game.modules:
			if String(m.get("kind", "modulo")) == "modulo":
				modules += 1
		return Vector2i(modules, int(cond["modules"]))
	if cond.has("doors"):
		var doors := 0
		for m in Game.modules:
			for side in m.get("sides", []):
				if side == "puerta":
					doors += 1
		return Vector2i(doors, int(cond["doors"]))
	if cond.has("site"):
		# "n": 0 pide todos los de ese tipo que haya en el mapa (si alguno no encontró sitio, son menos de 10).
		var type: String = cond["site"].get("type", "")
		var kind: String = cond["site"].get("kind", "")
		if need <= 0:
			need = maxi(1, Game.site_total(type, kind))
		return Vector2i(Game.visited_count(type, kind), need)
	if cond.has("logs"):
		return Vector2i(Game.logs_heard.size(), int(cond["logs"]))
	if cond.has("crates"):
		return Vector2i(Game.opened_crates.size(), int(cond["crates"]))
	if cond.has("salvaged"):
		return Vector2i(Game.salvaged.size(), int(cond["salvaged"]))
	if cond.has("rover_m"):
		return Vector2i(int(Game.rover_m), int(cond["rover_m"]))
	return Vector2i(-1, 0)


static func is_met(cond: Dictionary) -> bool:
	if cond.has("all"):
		for part in cond["all"]:
			if not is_met(part):
				return false
		return true
	var count := count_of(cond)
	if count.x >= 0:
		return count.x >= count.y
	if cond.has("tutorial"):
		return Game.tutorial >= int(cond["tutorial"])
	if cond.has("tool"):
		return Game.has_build_tool
	if cond.has("flag"):
		return bool(Game.get(cond["flag"]))
	if cond.has("stage"):
		return Game.stage >= int(cond["stage"])
	if cond.has("refuge"):
		return Game.refuge_visited()
	if cond.has("vehicle"):
		for v in Game.vehicles:
			if v.get("kind", "") == cond["vehicle"]:
				return true
		return false
	if cond.has("found"):
		return String(cond["found"]) in Game.found
	if cond.has("zone"):
		for shape in cond["zone"]:
			if in_zone(shape, Game.player_pos):
				return true
	return false


## true si el punto cae en la forma: círculo, norte de una línea z, muro del borde
## o desierto de óxido (dentro de su región y a más de "rust" metros del salar).
static func in_zone(shape: Dictionary, pos: Vector3) -> bool:
	if shape.has("circle"):
		var c: Vector2 = shape["circle"]
		return Vector2(pos.x - c.x, pos.z - c.y).length() < float(shape["r"])
	if shape.has("north"):
		return pos.z < float(shape["north"])
	if shape.has("wall"):
		return absf(pos.x) > float(shape["wall"]) or absf(pos.z) > float(shape["wall"])
	if shape.has("rust"):
		return Game.biome == "oxido" and Vector2(pos.x - WorldLayout.SALT.x, pos.z - WorldLayout.SALT.y).length() > float(shape["rust"])
	return false


## "2 cobre + 2 silicio", con el fragmento de plano por su nombre.
static func reward_text(reward: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in reward:
		if id == "fragmento":
			parts.append("%d fragmento de plano" % int(reward[id]))
		else:
			parts.append("%d %s" % [int(reward[id]), String(Game.RESOURCE_NAMES[id]).to_lower()])
	return " + ".join(parts)
