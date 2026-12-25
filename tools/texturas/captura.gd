extends SceneTree
## Capturas del suelo en varios biomas, con y sin texturas (F4 en el juego).
## Uso: xvfb-run -a godot --path . -s tools/texturas/captura.gd -- <carpeta>
## No toca la partida guardada.

# nombre, posición (x, z), giro en grados, inclinación de la cámara en grados
const SPOTS := [
	["inicio", Vector2(30, 30), 200.0, -12.0],
	["oxido", Vector2(-330, 420), 30.0, -14.0],
	["salar", Vector2(-430, 470), 60.0, -16.0],
	["hielo", Vector2(0, -620), 150.0, -12.0],
	["basalto", Vector2(300, 120), 100.0, -12.0],
	["ladera", Vector2(450, 120), 90.0, -8.0],
]


func _initialize() -> void:
	var out := "/tmp/capturas"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run(out)


func _run(out: String) -> void:
	var game = root.get_node("Game")
	game.no_save = true
	game.skip_title = true
	var main: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	while game.skip_title:
		await process_frame
	for i in 10:
		await process_frame
	var player = main.player
	for s in SPOTS:
		var pos := Vector3(s[1].x, 0.0, s[1].y)
		pos.y = main.surface_height(pos.x, pos.z) + 2.0
		player.teleport_to(pos)
		player.rotation.y = deg_to_rad(s[2])
		player.camera.rotation.x = deg_to_rad(s[3])
		for textured in [true, false]:
			main.land.material.set_shader_parameter("textured", textured)
			for i in 30:
				await process_frame
			var img := root.get_viewport().get_texture().get_image()
			img.save_png("%s/%s-%s.png" % [out, s[0], "despues" if textured else "antes"])
	quit()
