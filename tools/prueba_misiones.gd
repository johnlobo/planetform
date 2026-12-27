extends SceneTree
## Prueba de las misiones: recorre la cadena de la historia, comprueba las zonas
## de las secundarias y cobra sus premios. No toca la partida guardada.
##   xvfb-run -a godot --path . -s tools/prueba_misiones.gd
var main
var frames := 0
func _initialize():
	var G = root.get_node("Game")
	G.skip_title = true
	G.no_save = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(delta):
	frames += 1
	if frames < 200:
		return false
	var G = root.get_node("Game")
	var M = load("res://scripts/missions.gd")
	print("site_info ", G.site_info.size())
	var logs := []
	var kinds := {}
	for id in G.site_info:
		var i = G.site_info[id]
		kinds[i["type"] + ":" + i["kind"]] = kinds.get(i["type"] + ":" + i["kind"], 0) + 1
		if i.has("log"):
			logs.append([i["log"], id, i["pos"]])
	logs.sort()
	print("kinds ", kinds)
	print("logs ", logs)
	print("start mission='", G.mission, "' cur=", G.current_mission()["id"])
	G.player_pos = Vector3(0, 0, 0)
	G.tutorial = 2; G.check_missions(); print("after tutorial2 -> ", G.mission)
	G.has_build_tool = true; G.check_missions(); print("after tool -> ", G.mission)
	G.machine_counts["panel"] = 1; G.check_missions(); print("panel -> ", G.mission)
	G.machine_counts["generador"] = 1; G.check_missions(); print("gen -> ", G.mission)
	G.modules.append({"kind": "modulo", "sides": ["puerta", "pared", "pared", "pared"]}); G.check_missions(); print("modulo -> ", G.mission)
	print("target ship: ", G.mission_target())
	for id in G.site_info:
		if G.site_info[id]["kind"] == "principal":
			G.visit_site(id)
	G.check_missions(); print("visit ship -> ", G.mission)
	G.ship_log_read = true; G.check_missions(); print("log read -> ", G.mission)
	G.machine_counts["antena"] = 1; G.check_missions(); print("antena -> ", G.mission)
	print("target log: ", G.mission_target())
	for n in range(1, 7):
		G.hear_log(n)
	print("logs -> ", G.mission)
	G.vehicles.append({"kind": "rover"}); G.check_missions(); print("rover -> ", G.mission)
	print("target refuge: ", G.mission_target())
	for id in G.site_info:
		if G.site_info[id].get("refuge", false):
			G.visit_site(id)
	G.check_missions(); print("refugio visitado -> ", G.mission)
	G.inventory["circuito"] = 1; G.inventory["placa"] = 1
	print("reparar: ", G.repair_hatch(), " -> ", G.mission)
	G.read_final_message(); print("mensaje -> ", G.mission)
	G.stage = 2; G.check_missions(); print("stage2 -> ", G.mission)
	G.machine_counts["musgo"] = 1; G.machine_counts["cultivo"] = 1; G.machine_counts["compresor"] = 1
	G.stage = 3; G.machine_counts["arbol"] = 5; G.machine_counts["torre"] = 1; G.check_missions(); print("... -> ", G.mission)
	G.stage = 4; G.check_missions(); print("habitable -> ", G.mission)
	G.place_plaque(); print("placa -> ", G.mission, " cur empty ", G.current_mission().is_empty())
	# secundarias
	print("side done before zones: ", G.side_done)
	var WL = load("res://scripts/world_layout.gd")
	for pt in [Vector3(-60, 0, -215), Vector3(-265, 0, -570), Vector3(-430, 0, 470), WL.RIVERS[2]["pts"][4], Vector3(560, 0, 120), Vector3(0, 0, 960)]:
		if pt is Vector2:
			pt = Vector3(pt.x, 0, pt.y)
		G.player_pos = pt
		G.biome = main.land.biome_at(pt.x, pt.z)
		G.check_missions()
	print("side done: ", G.side_done)
	G.player_pos = Vector3(-430 + 150, 0, 470)
	G.biome = main.land.biome_at(G.player_pos.x, G.player_pos.z)
	print("biome at salar+150: ", G.biome)
	G.check_missions()
	print("pending: ", G.rewards_pending)
	G.backpack_level = 3
	G.inventory["iridio"] = 0
	var before = G.inventory.duplicate()
	for id in G.rewards_pending.duplicate():
		print("claim ", id, " -> ", G.claim_reward(id))
	print("inv: ", G.inventory, " frags ", G.fragments)
	quit()
	return false
