extends StaticBody3D
## Construcción colocada por el jugador (panel, generador, calentador,
## taquilla, musgo, bomba de agua, pantallas, punto de recarga, estación de
## drones, colector de lluvia, árbol, criadero de insectos...).

const JankLog := preload("res://scripts/jank_log.gd")
const Drone := preload("res://scripts/drone.gd")
const MeshMerge := preload("res://scripts/mesh_merge.gd")
const DRONE_COUNT := 2
## Máquinas con modelo en models/<modelo>.glb (ver tools/modelos). "shape" es la caja
## de colisión, "hang" lo que sube del suelo una pieza colgada de la pared y
## "center" la altura del centro de la pantalla.
const MODELS := {
	"panel": {"model": "panel", "shape": Vector3(2.0, 1.8, 1.4)},
	"generador": {"model": "generador", "shape": Vector3(1.4, 2.0, 1.4)},
	"geotermico": {"model": "geotermico", "shape": Vector3(2.4, 3.2, 2.4)},
	"liberador": {"model": "liberador", "shape": Vector3(2.4, 3.6, 1.6)},
	"torre": {"model": "torre", "shape": Vector3(1.8, 5.6, 1.8)},
	"antena": {"model": "antena", "shape": Vector3(1.6, 3.4, 1.6)},
	"telepuerto": {"model": "telepuerto", "shape": Vector3(2.4, 0.3, 2.4)},
	"terminal": {"model": "terminal", "shape": Vector3(1.2, 1.7, 0.7)},
	"fabricador": {"model": "fabricador", "shape": Vector3(1.1, 0.9, 0.45), "hang": 1.0},
	"almacen": {"model": "almacen", "shape": Vector3(1.1, 0.8, 0.3), "hang": 0.95},
	"taquilla": {"model": "taquilla", "shape": Vector3(0.8, 1.9, 0.6)},
	"cama": {"model": "cama", "shape": Vector3(1.0, 0.6, 2.0)},
	"farola": {"model": "farola", "shape": Vector3(0.4, 3.2, 0.4)},
	"pantalla": {"model": "pantalla", "shape": Vector3(1.9, 2.4, 0.4), "center": 1.7},
	"monitor_oxigeno": {"model": "monitor", "shape": Vector3(1.1, 1.9, 0.4), "center": 1.45},
	"monitor_calor": {"model": "monitor", "shape": Vector3(1.1, 1.9, 0.4), "center": 1.45},
	"monitor_presion": {"model": "monitor", "shape": Vector3(1.1, 1.9, 0.4), "center": 1.45},
	"monitor_biomasa": {"model": "monitor", "shape": Vector3(1.1, 1.9, 0.4), "center": 1.45},
	"bateria": {"model": "bateria", "shape": Vector3(1.4, 1.3, 0.8)},
	"calentador": {"model": "calentador", "shape": Vector3(1.2, 1.6, 1.2)},
	"calentador_avanzado": {"model": "calentador_avanzado", "shape": Vector3(2.0, 2.4, 2.0)},
	"turbina": {"model": "turbina", "shape": Vector3(0.8, 4.0, 0.8)},
	"generador_avanzado": {"model": "generador_avanzado", "shape": Vector3(2.0, 3.0, 2.0)},
	"compresor": {"model": "compresor", "shape": Vector3(2.2, 2.4, 1.8)},
	"cargador": {"model": "cargador", "shape": Vector3(0.7, 1.8, 0.7)},
	"bomba": {"model": "bomba", "shape": Vector3(1.4, 2.2, 1.4)},
	"extractor": {"model": "extractor", "shape": Vector3(1.8, 2.3, 1.8)},
	"extractor_titanio": {"model": "extractor_titanio", "shape": Vector3(1.8, 2.3, 1.8)},
	"colector": {"model": "colector", "shape": Vector3(1.6, 1.9, 1.6)},
	"cultivo": {"model": "cultivo", "shape": Vector3(1.8, 0.8, 0.9)},
	"drones": {"model": "drones", "shape": Vector3(2.8, 1.4, 1.4)},
	"insectos": {"model": "insectos", "shape": Vector3(1.8, 1.4, 1.8)},
	"musgo": {"model": "musgo", "shape": Vector3(1.4, 0.3, 1.4)},
	"arbol": {"model": "arbol", "shape": Vector3(0.5, 3.6, 0.5)},
	"arbol_modificado": {"model": "arbol_modificado", "shape": Vector3(0.5, 3.6, 0.5)},
}
## Un material por acabado, compartido por todos los modelos: el color sale de
## la paleta (models/paleta.png) según las coordenadas UV de cada cara.
static var _palette_materials := {}

var kind := "panel"
## Entrada de Game.machines que se guarda con la partida. En las taquillas
## lleva también "items": lo que hay guardado.
var data := {}
## Caja que ocupa en el suelo (ancho, alto, fondo), para comprobar dónde cabe.
var footprint := Vector3.ONE
var _spinner: Node3D
# Pieza que gira sobre el eje vertical (broca de la perforadora, ventilador
# del compresor).
var _rotor: Node3D
# Pieza "Luz" del modelo: su brillo cambia (energía, fabricación, noche).
var _model_light: StandardMaterial3D
## false dibuja las máquinas con primitivas aunque tengan modelo (para comparar).
static var use_models := true
# La bomba de agua: cabezal que sube y baja.
var _piston: Node3D
# Segundos acumulados de producción (agua de la bomba, verduras del bancal).
var _produce_time := 0.0
# Drones de la estación (solo cuando está colocada, no en la silueta).
var _drones: Array[Node3D] = []
# Luz del punto de recarga: se enciende con energía.
var _charge_light: StandardMaterial3D
# Frutos del bancal: se ve uno por cada verdura lista para recoger.
var _fruits: Array[Node3D] = []
# Las plantas nacen pequeñas y crecen hasta su tamaño en su "grow_time".
var _growth := 1.0
# Tamaño de la pieza ya crecida (el árbol modificado es más grande).
var _size := 1.0
# Insectos del criadero: revolotean alrededor de las flores.
var _insects: Array[Node3D] = []
# Lo que sube del suelo una pieza colgada de la pared (almacén, fabricador).
var _hang := 0.0
# Fabricador: el brazo de impresión que va y viene mientras se fabrica y la
# luz de la pantalla y de la bandeja.
var _arm: Node3D
var _fab_glow: StandardMaterial3D
var _arm_time := 0.0
# Batería: barra que marca la carga.
var _battery_bar: Node3D
var _battery_material: StandardMaterial3D
# Farola: la luz y la lámpara, encendidas solo de noche.
var _lamp: OmniLight3D
var _lamp_material: StandardMaterial3D
# Agua que se ve dentro del colector, más alta cuanto más lleno.
var _collected: Node3D
# Pantallas: barras que se rellenan, [{"metric", "fill", "left", "width"}]
# (con "value", el texto con la cifra), y textos que cambian.
var _bars: Array = []
var _screen_title: Label3D
var _screen_value: Label3D
var _screen_rate: Label3D
var _screen_time := 0.0
const SCREEN_REFRESH := 0.25 # segundos entre actualizaciones de la pantalla
const METRIC_COLORS := {
	"index": Color(1.0, 0.85, 0.4),
	"oxygen": Color(0.4, 0.85, 1.0),
	"temperature": Color(1.0, 0.55, 0.2),
	"pressure": Color(0.75, 0.6, 1.0),
	"biomass": Color(0.45, 0.9, 0.35),
}


func setup(machine_kind: String) -> void:
	kind = machine_kind
	if use_models and MODELS.has(kind) and _setup_from_model():
		return
	var mesh_instance := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	var shape := BoxShape3D.new()
	match kind:
		"panel":
			# Placa inclinada sobre un soporte: un poste con dos patas y una losa.
			var box := BoxMesh.new()
			box.size = Vector3(2.0, 0.08, 1.4)
			mesh_instance.mesh = box
			mesh_instance.position.y = 1.35
			mesh_instance.rotation_degrees.x = -25.0
			material.albedo_color = Color(0.15, 0.25, 0.6)
			material.metallic = 0.3
			material.roughness = 0.35
			shape.size = Vector3(2.0, 1.8, 1.4)
			var steel := StandardMaterial3D.new()
			steel.albedo_color = Color(0.6, 0.63, 0.66)
			steel.metallic = 0.5
			_detail(Vector3(0.9, 0.08, 0.6), Vector3(0, 0.04, 0), steel)
			_detail(Vector3(0.12, 1.3, 0.12), Vector3(0, 0.68, 0), steel)
			for sx in [-0.5, 0.5]:
				var strut := _detail(Vector3(0.06, 0.9, 0.06), Vector3(sx * 0.35, 0.5, 0), steel)
				strut.rotation_degrees.z = sx * 50.0
			# Marco bajo la placa, girado con ella.
			var frame := _detail(Vector3(2.04, 0.05, 1.44), Vector3(0, 1.3, 0.02), steel)
			frame.rotation_degrees.x = -25.0
			var lines := StandardMaterial3D.new()
			lines.albedo_color = Color(0.5, 0.6, 0.8)
			for k in [-0.5, 0.0, 0.5]:
				var line := _detail(Vector3(0.02, 0.09, 1.4), Vector3(k, 1.35, 0), lines)
				line.rotation_degrees.x = -25.0
		"generador":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.7
			cylinder.height = 2.0
			cylinder.radial_segments = 6
			mesh_instance.mesh = cylinder
			mesh_instance.position.y = 1.0
			material.albedo_color = Color(0.85, 0.9, 0.85)
			shape.size = Vector3(1.4, 2.0, 1.4)
		"calentador":
			var heater := BoxMesh.new()
			heater.size = Vector3(1.2, 1.6, 1.2)
			mesh_instance.mesh = heater
			mesh_instance.position.y = 0.8
			material.albedo_color = Color(0.9, 0.45, 0.15)
			material.emission_enabled = true
			material.emission = Color(0.6, 0.2, 0.05)
			shape.size = Vector3(1.2, 1.6, 1.2)
		"turbina":
			var mast := CylinderMesh.new()
			mast.top_radius = 0.12
			mast.bottom_radius = 0.25
			mast.height = 4.0
			mast.radial_segments = 6
			mesh_instance.mesh = mast
			mesh_instance.position.y = 2.0
			material.albedo_color = Color(0.9, 0.9, 0.9)
			shape.size = Vector3(0.8, 4.0, 0.8)
			var blades := MeshInstance3D.new()
			var blade_mesh := BoxMesh.new()
			blade_mesh.size = Vector3(3.0, 0.25, 0.08)
			blades.mesh = blade_mesh
			blades.position = Vector3(0, 4.0, 0.3)
			blades.material_override = material
			add_child(blades)
			_spinner = blades
		"generador_avanzado":
			var big := CylinderMesh.new()
			big.top_radius = 0.7
			big.bottom_radius = 1.0
			big.height = 3.0
			big.radial_segments = 6
			mesh_instance.mesh = big
			mesh_instance.position.y = 1.5
			material.albedo_color = Color(0.3, 0.75, 0.65)
			shape.size = Vector3(2.0, 3.0, 2.0)
		"calentador_avanzado":
			var furnace := BoxMesh.new()
			furnace.size = Vector3(2.0, 2.4, 2.0)
			mesh_instance.mesh = furnace
			mesh_instance.position.y = 1.2
			material.albedo_color = Color(0.85, 0.3, 0.1)
			material.emission_enabled = true
			material.emission = Color(0.8, 0.25, 0.05)
			shape.size = Vector3(2.0, 2.4, 2.0)
		"perforadora":
			shape.size = Vector3(1.6, 3.0, 1.6)
			if use_models and _load_model("perforadora"):
				pass
			else:
				_drill_rig_by_code(mesh_instance, material)
		"compresor":
			# Dos tanques tumbados y un ventilador grande encima.
			var plinth := BoxMesh.new()
			plinth.size = Vector3(2.2, 0.4, 1.8)
			mesh_instance.mesh = plinth
			mesh_instance.position.y = 0.2
			material.albedo_color = Color(0.4, 0.42, 0.48)
			shape.size = Vector3(2.2, 2.4, 1.8)
			var tank_material := StandardMaterial3D.new()
			tank_material.albedo_color = Color(0.6, 0.5, 0.85)
			tank_material.metallic = 0.4
			tank_material.roughness = 0.45
			for sz in [-0.45, 0.45]:
				var tank := CapsuleMesh.new()
				tank.radius = 0.38
				tank.height = 2.0
				tank.radial_segments = 8
				tank.rings = 2
				var part := _mesh(tank, Vector3(0, 0.8, sz), tank_material)
				part.rotation_degrees.z = 90.0
			var housing := CylinderMesh.new()
			housing.top_radius = 0.65
			housing.bottom_radius = 0.65
			housing.height = 0.5
			housing.radial_segments = 8
			_mesh(housing, Vector3(0, 1.6, 0), material)
			_rotor = Node3D.new()
			_rotor.position.y = 1.9
			add_child(_rotor)
			var light_metal := StandardMaterial3D.new()
			light_metal.albedo_color = Color(0.85, 0.87, 0.9)
			for i in 3:
				var blade := BoxMesh.new()
				blade.size = Vector3(1.1, 0.04, 0.22)
				var part := _mesh(blade, Vector3.ZERO, light_metal, _rotor)
				part.rotation_degrees = Vector3(12.0, i * 60.0, 0)
			var gas := StandardMaterial3D.new()
			gas.albedo_color = Color(0.75, 0.6, 1.0)
			gas.emission_enabled = true
			gas.emission = Color(0.45, 0.3, 0.8)
			_detail(Vector3(0.5, 0.12, 0.04), Vector3(0, 0.25, -0.91), gas)
		"pantalla":
			mesh_instance.mesh = _build_screen(Vector2(1.8, 1.2), 1.7, material)
			mesh_instance.position.y = mesh_instance.mesh.size.y / 2.0
			shape.size = Vector3(1.9, 2.4, 0.4)
			_add_screen_texts()
		"monitor_oxigeno", "monitor_calor", "monitor_presion", "monitor_biomasa":
			mesh_instance.mesh = _build_screen(Vector2(1.0, 0.75), 1.45, material)
			mesh_instance.position.y = mesh_instance.mesh.size.y / 2.0
			shape.size = Vector3(1.1, 1.9, 0.4)
			_add_screen_texts()
		"cargador":
			# Poste con un enchufe y una luz verde, sobre una losa donde aparcar.
			var slab := BoxMesh.new()
			slab.size = Vector3(1.0, 0.12, 1.0)
			mesh_instance.mesh = slab
			mesh_instance.position.y = 0.06
			material.albedo_color = Color(0.45, 0.47, 0.5)
			shape.size = Vector3(0.7, 1.8, 0.7)
			var post_material := StandardMaterial3D.new()
			post_material.albedo_color = Color(0.9, 0.9, 0.86)
			_detail(Vector3(0.4, 1.6, 0.4), Vector3(0, 0.9, 0), post_material)
			var stripe := StandardMaterial3D.new()
			stripe.albedo_color = Color(0.95, 0.55, 0.15)
			_detail(Vector3(0.42, 0.08, 0.42), Vector3(0, 1.45, 0), stripe)
			var dark := StandardMaterial3D.new()
			dark.albedo_color = Color(0.2, 0.22, 0.25)
			_detail(Vector3(0.2, 0.25, 0.08), Vector3(0, 1.05, -0.22), dark)
			_charge_light = StandardMaterial3D.new()
			_charge_light.albedo_color = Color(0.3, 1.0, 0.45)
			_charge_light.emission_enabled = true
			_charge_light.emission = Color(0.15, 0.8, 0.3)
			_detail(Vector3(0.25, 0.08, 0.05), Vector3(0, 1.3, -0.21), _charge_light)
			# Cable enrollado en un lado.
			var coil := TorusMesh.new()
			coil.inner_radius = 0.1
			coil.outer_radius = 0.16
			coil.rings = 8
			coil.ring_segments = 4
			var part := _mesh(coil, Vector3(0.24, 0.8, 0), dark)
			part.rotation_degrees.z = 90.0
		"drones":
			# Caseta con dos plataformas de aterrizaje y una antena.
			var hut := BoxMesh.new()
			hut.size = Vector3(1.6, 1.1, 1.2)
			mesh_instance.mesh = hut
			mesh_instance.position.y = 0.55
			material.albedo_color = Color(0.55, 0.6, 0.66)
			material.metallic = 0.3
			shape.size = Vector3(2.8, 1.4, 1.4)
			var pad_material := StandardMaterial3D.new()
			pad_material.albedo_color = Color(0.25, 0.27, 0.3)
			var mark := StandardMaterial3D.new()
			mark.albedo_color = Color(0.95, 0.55, 0.15)
			for sx in [-1.0, 1.0]:
				var pad := CylinderMesh.new()
				pad.top_radius = 0.6
				pad.bottom_radius = 0.6
				pad.height = 0.1
				pad.radial_segments = 8
				_mesh(pad, Vector3(sx * 0.95, 1.15, 0), pad_material)
				_detail(Vector3(0.5, 0.02, 0.08), Vector3(sx * 0.95, 1.21, 0), mark)
				_detail(Vector3(0.08, 0.02, 0.5), Vector3(sx * 0.95, 1.21, 0), mark)
				_detail(Vector3(0.1, 0.5, 0.1), Vector3(sx * 0.95, 0.85, 0), pad_material)
			var antenna := CylinderMesh.new()
			antenna.top_radius = 0.02
			antenna.bottom_radius = 0.04
			antenna.height = 1.0
			antenna.radial_segments = 4
			_mesh(antenna, Vector3(0, 1.6, 0.4), pad_material)
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(0.4, 1.0, 0.6)
			glow.emission_enabled = true
			glow.emission = Color(0.2, 0.9, 0.4)
			_detail(Vector3(0.6, 0.12, 0.02), Vector3(0, 0.8, -0.61), glow)
			# Drones de muestra posados, para la silueta y el icono; los de
			# verdad salen al colocarla.
			for sx in [-1.0, 1.0]:
				_detail(Vector3(0.5, 0.18, 0.5), Vector3(sx * 0.95, 1.32, 0), material).set_meta("sample_drone", true)
		"taquilla":
			var cabinet := BoxMesh.new()
			cabinet.size = Vector3(0.8, 1.9, 0.6)
			mesh_instance.mesh = cabinet
			mesh_instance.position.y = 0.95
			material.albedo_color = Color(0.55, 0.6, 0.66)
			material.metallic = 0.4
			material.roughness = 0.5
			shape.size = Vector3(0.8, 1.9, 0.6)
			_add_locker_details()
		"almacen":
			# Armarito colgado de la pared, a la altura de la cara, con cuatro cajones.
			_hang = 0.95
			var wall_cabinet := BoxMesh.new()
			wall_cabinet.size = Vector3(1.1, 0.8, 0.3)
			mesh_instance.mesh = wall_cabinet
			mesh_instance.position.y = _hang + 0.4
			material.albedo_color = Color(0.5, 0.55, 0.6)
			material.metallic = 0.4
			material.roughness = 0.5
			shape.size = Vector3(1.1, 0.8, 0.3)
			var drawer := StandardMaterial3D.new()
			drawer.albedo_color = Color(0.36, 0.4, 0.45)
			var handle := StandardMaterial3D.new()
			handle.albedo_color = Color(0.95, 0.55, 0.15)
			for column in [-1.0, 1.0]:
				for row in 2:
					var y := _hang + 0.2 + row * 0.4
					_detail(Vector3(0.48, 0.34, 0.03), Vector3(column * 0.26, y, -0.15), drawer)
					_detail(Vector3(0.2, 0.035, 0.04), Vector3(column * 0.26, y + 0.1, -0.17), handle)
			_detail(Vector3(1.14, 0.05, 0.34), Vector3(0, _hang + 0.82, 0), handle)
		"fabricador":
			# Herramienta fijada a la pared: una placa con pantalla, una repisa
			# con una bandeja luminosa y un brazo de impresión sobre un
			# raíl. Una escuadra baja hasta el suelo para que no flote.
			# La pared está detrás (+Z); el frente es -Z.
			_hang = 1.0
			var plate := BoxMesh.new()
			plate.size = Vector3(1.1, 0.9, 0.06)
			mesh_instance.mesh = plate
			mesh_instance.position = Vector3(0, _hang + 0.45, 0.2)
			material.albedo_color = Color(0.3, 0.33, 0.37)
			material.metallic = 0.4
			material.roughness = 0.5
			shape.size = Vector3(1.1, 0.9, 0.45)
			var steel := StandardMaterial3D.new()
			steel.albedo_color = Color(0.5, 0.54, 0.6)
			steel.metallic = 0.4
			var accent := StandardMaterial3D.new()
			accent.albedo_color = Color(0.95, 0.55, 0.15)
			_fab_glow = StandardMaterial3D.new()
			_fab_glow.albedo_color = Color(0.4, 0.85, 1.0)
			_fab_glow.emission_enabled = true
			_fab_glow.emission = Color(0.2, 0.7, 1.0)
			_fab_glow.emission_energy_multiplier = 0.6
			_detail(Vector3(0.9, 0.3, 0.02), Vector3(0, _hang + 0.68, 0.165), _fab_glow)
			_detail(Vector3(1.1, 0.06, 0.45), Vector3(0, _hang + 0.03, 0.0), steel)
			_detail(Vector3(1.14, 0.03, 0.04), Vector3(0, _hang + 0.06, -0.22), accent)
			_detail(Vector3(0.5, 0.02, 0.28), Vector3(0, _hang + 0.07, 0.0), _fab_glow)
			for sx in [-0.5, 0.5]:
				_detail(Vector3(0.04, 0.3, 0.04), Vector3(sx, _hang + 0.21, -0.1), steel)
			_detail(Vector3(1.04, 0.05, 0.05), Vector3(0, _hang + 0.38, -0.1), steel)
			# El de la cápsula va atornillado a su pared y no necesita escuadra.
			if not data.get("fixed", false):
				_detail(Vector3(0.08, _hang, 0.06), Vector3(0, _hang / 2.0, 0.2), steel)
			_arm = Node3D.new()
			_arm.position = Vector3(0, _hang + 0.33, -0.1)
			add_child(_arm)
			_detail_in(_arm, Vector3(0.12, 0.08, 0.12), Vector3(0, 0, 0), steel)
			_detail_in(_arm, Vector3(0.035, 0.2, 0.035), Vector3(0, -0.12, 0), accent)
		"musgo":
			mesh_instance.mesh = _moss_mesh()
			material.albedo_color = Color(0.3, 0.55, 0.22)
			material.vertex_color_use_as_albedo = true
			material.roughness = 1.0
			shape.size = Vector3(1.4, 0.3, 1.4)
			# En otra capa para que el jugador lo pise sin tropezar; el rayo de
			# la herramienta sí lo ve.
			collision_layer = 2
		"bomba":
			# Base de hormigón, cilindro con el agua y cabezal que bombea.
			var base := BoxMesh.new()
			base.size = Vector3(1.4, 0.3, 1.4)
			mesh_instance.mesh = base
			mesh_instance.position.y = 0.15
			material.albedo_color = Color(0.5, 0.52, 0.55)
			shape.size = Vector3(1.4, 2.2, 1.4)
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color(0.85, 0.55, 0.2)
			metal.metallic = 0.5
			var tank := CylinderMesh.new()
			tank.top_radius = 0.45
			tank.bottom_radius = 0.45
			tank.height = 1.2
			tank.radial_segments = 8
			_mesh(tank, Vector3(0, 0.9, 0), metal)
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.25, 0.55, 0.9, 0.7)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.emission_enabled = true
			glass.emission = Color(0.05, 0.2, 0.4)
			var window := BoxMesh.new()
			window.size = Vector3(0.3, 0.8, 0.1)
			_mesh(window, Vector3(0, 0.9, -0.43), glass)
			_piston = Node3D.new()
			_piston.position.y = 1.5
			add_child(_piston)
			var rod := CylinderMesh.new()
			rod.top_radius = 0.08
			rod.bottom_radius = 0.08
			rod.height = 0.6
			rod.radial_segments = 6
			_mesh(rod, Vector3(0, 0.3, 0), material, _piston)
			var cap := BoxMesh.new()
			cap.size = Vector3(0.6, 0.12, 0.25)
			_mesh(cap, Vector3(0, 0.62, 0), metal, _piston)
		"cultivo":
			# Jardinera de madera con tierra y brotes verdes.
			var planter := BoxMesh.new()
			planter.size = Vector3(1.8, 0.45, 0.9)
			mesh_instance.mesh = planter
			mesh_instance.position.y = 0.225
			material.albedo_color = Color(0.5, 0.35, 0.2)
			shape.size = Vector3(1.8, 0.8, 0.9)
			var soil := StandardMaterial3D.new()
			soil.albedo_color = Color(0.22, 0.15, 0.1)
			var dirt := BoxMesh.new()
			dirt.size = Vector3(1.65, 0.05, 0.75)
			_mesh(dirt, Vector3(0, 0.46, 0), soil)
			var light := StandardMaterial3D.new()
			light.albedo_color = Color(0.85, 0.5, 1.0)
			light.emission_enabled = true
			light.emission = Color(0.7, 0.3, 0.9)
			var lamp := BoxMesh.new()
			lamp.size = Vector3(1.6, 0.06, 0.2)
			_mesh(lamp, Vector3(0, 1.3, 0), light)
			for sx in [-0.85, 0.85]:
				var post := BoxMesh.new()
				post.size = Vector3(0.06, 0.9, 0.06)
				_mesh(post, Vector3(sx, 0.85, 0), material)
			var sprout := CylinderMesh.new()
			sprout.top_radius = 0.0
			sprout.bottom_radius = 0.09
			sprout.height = 0.3
			sprout.radial_segments = 4
			var green := StandardMaterial3D.new()
			green.albedo_color = Color(0.3, 0.7, 0.25)
			var fruit := SphereMesh.new()
			fruit.radius = 0.08
			fruit.height = 0.15
			fruit.radial_segments = 6
			fruit.rings = 3
			var red := StandardMaterial3D.new()
			red.albedo_color = Color(0.9, 0.25, 0.12)
			red.roughness = 0.6
			for i in 6:
				for j in 2:
					var spot := Vector3(-0.65 + i * 0.26, 0.62, -0.18 + j * 0.36)
					_mesh(sprout, spot, green)
					var ripe := _mesh(fruit, spot + Vector3(0, 0.14, 0), red)
					ripe.visible = false
					_fruits.append(ripe)
		"colector":
			# Embudo ancho sobre un depósito transparente con el agua dentro.
			var post := BoxMesh.new()
			post.size = Vector3(0.9, 0.2, 0.9)
			mesh_instance.mesh = post
			mesh_instance.position.y = 0.1
			material.albedo_color = Color(0.5, 0.52, 0.55)
			shape.size = Vector3(1.6, 1.9, 1.6)
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.8, 0.9, 1.0, 0.35)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var tank := CylinderMesh.new()
			tank.top_radius = 0.35
			tank.bottom_radius = 0.35
			tank.height = 0.9
			tank.radial_segments = 8
			_mesh(tank, Vector3(0, 0.65, 0), glass)
			var water := StandardMaterial3D.new()
			water.albedo_color = Color(0.2, 0.5, 0.9)
			var level := CylinderMesh.new()
			level.top_radius = 0.32
			level.bottom_radius = 0.32
			level.height = 0.85
			level.radial_segments = 8
			# Se escala en vertical desde abajo según lo que haya dentro.
			_collected = Node3D.new()
			_collected.position.y = 0.22
			add_child(_collected)
			_mesh(level, Vector3(0, 0.425, 0), water, _collected)
			_collected.scale.y = 0.05
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color(0.85, 0.55, 0.2)
			metal.metallic = 0.5
			var funnel := CylinderMesh.new()
			funnel.top_radius = 0.8
			funnel.bottom_radius = 0.12
			funnel.height = 0.6
			funnel.radial_segments = 8
			_mesh(funnel, Vector3(0, 1.45, 0), metal)
			for sx in [-0.45, 0.45]:
				var leg := BoxMesh.new()
				leg.size = Vector3(0.06, 1.3, 0.06)
				_mesh(leg, Vector3(sx, 0.85, 0.3), material)
				_mesh(leg, Vector3(sx, 0.85, -0.3), material)
		"arbol", "arbol_modificado":
			# Pino low poly: tronco y tres conos apilados. El modificado es más
			# grande, azulado y con frutos que brillan.
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.1
			trunk.bottom_radius = 0.16
			trunk.height = 1.2
			trunk.radial_segments = 6
			mesh_instance.mesh = trunk
			mesh_instance.position.y = 0.6
			material.albedo_color = Color(0.4, 0.28, 0.18)
			shape.size = Vector3(0.5, 3.6, 0.5)
			var leaves := StandardMaterial3D.new()
			leaves.albedo_color = Color(0.25, 0.55, 0.22)
			leaves.roughness = 1.0
			for k in 3:
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.95 - k * 0.22
				cone.height = 1.4
				cone.radial_segments = 7
				cone.rings = 1
				_mesh(cone, Vector3(0, 1.5 + k * 0.65, 0), leaves)
			if kind == "arbol_modificado":
				_size = 1.4
				scale = Vector3.ONE * _size
				leaves.albedo_color = Color(0.2, 0.55, 0.5)
				var fruit := StandardMaterial3D.new()
				fruit.albedo_color = Color(0.6, 0.9, 1.0)
				fruit.emission_enabled = true
				fruit.emission = Color(0.2, 0.6, 0.8)
				for k in 5:
					var angle := k * TAU / 5.0
					_detail(Vector3(0.14, 0.14, 0.14), Vector3(cos(angle) * 0.55, 1.7 + (k % 2) * 0.6, sin(angle) * 0.55), fruit)
		"insectos":
			# Colmena de madera sobre patas con flores alrededor.
			var hive := BoxMesh.new()
			hive.size = Vector3(0.8, 0.7, 0.6)
			mesh_instance.mesh = hive
			mesh_instance.position.y = 0.85
			material.albedo_color = Color(0.75, 0.55, 0.3)
			shape.size = Vector3(1.8, 1.4, 1.8)
			var dark := StandardMaterial3D.new()
			dark.albedo_color = Color(0.35, 0.25, 0.15)
			_detail(Vector3(0.9, 0.08, 0.7), Vector3(0, 1.24, 0), dark)
			_detail(Vector3(0.3, 0.06, 0.02), Vector3(0, 0.6, -0.31), dark)
			for sx in [-0.3, 0.3]:
				for sz in [-0.22, 0.22]:
					_detail(Vector3(0.06, 0.5, 0.06), Vector3(sx, 0.25, sz), dark)
			var stem := StandardMaterial3D.new()
			stem.albedo_color = Color(0.3, 0.6, 0.25)
			var petal_colors := [Color(0.95, 0.4, 0.6), Color(0.95, 0.85, 0.3), Color(0.7, 0.5, 0.95), Color(1.0, 0.95, 0.95)]
			for i in 8:
				var angle := TAU * i / 8.0 + 0.3
				var spot := Vector3(cos(angle), 0, sin(angle)) * (0.75 + 0.1 * (i % 2))
				_detail(Vector3(0.03, 0.35, 0.03), spot + Vector3(0, 0.17, 0), stem)
				var petals := StandardMaterial3D.new()
				petals.albedo_color = petal_colors[i % petal_colors.size()]
				_detail(Vector3(0.16, 0.05, 0.16), spot + Vector3(0, 0.36, 0), petals)
			var bug := StandardMaterial3D.new()
			bug.albedo_color = Color(1.0, 0.85, 0.2)
			bug.emission_enabled = true
			bug.emission = Color(0.4, 0.3, 0.0)
			for i in 6:
				var insect := _detail(Vector3(0.07, 0.05, 0.07), Vector3(0, 1.0, 0), bug)
				insect.set_meta("phase", i * 1.7)
				_insects.append(insect)
		"extractor", "extractor_titanio":
			# Torre de cuatro patas sobre el depósito con una broca que gira. La
			# de titanio, plateada con detalles azules.
			var housing := BoxMesh.new()
			housing.size = Vector3(1.2, 0.6, 1.2)
			mesh_instance.mesh = housing
			mesh_instance.position.y = 2.0
			material.albedo_color = Color(0.55, 0.6, 0.66)
			material.metallic = 0.3
			shape.size = Vector3(1.8, 2.3, 1.8)
			var frame := StandardMaterial3D.new()
			frame.albedo_color = Color(0.95, 0.55, 0.15) if kind == "extractor" else Color(0.3, 0.55, 0.95)
			if kind == "extractor_titanio":
				material.albedo_color = Color(0.8, 0.82, 0.88)
				material.metallic = 0.7
			for corner in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
				_detail(Vector3(0.12, 2.0, 0.12), Vector3(corner.x * 0.75, 1.0, corner.z * 0.75), frame)
				_detail(Vector3(0.3, 0.08, 0.3), Vector3(corner.x * 0.75, 0.04, corner.z * 0.75), frame)
			var dark := StandardMaterial3D.new()
			dark.albedo_color = Color(0.3, 0.33, 0.37)
			_detail(Vector3(1.6, 0.08, 0.08), Vector3(0, 1.65, -0.75), dark)
			_detail(Vector3(1.6, 0.08, 0.08), Vector3(0, 1.65, 0.75), dark)
			# Depósito pequeño de lo extraído en un lado.
			_detail(Vector3(0.5, 0.4, 0.5), Vector3(0.75, 2.5, 0), dark)
			_rotor = Node3D.new()
			_rotor.position.y = 1.7
			add_child(_rotor)
			var bit := CylinderMesh.new()
			bit.top_radius = 0.14
			bit.bottom_radius = 0.03
			bit.height = 1.0
			bit.radial_segments = 5
			var steel := StandardMaterial3D.new()
			steel.albedo_color = Color(0.7, 0.72, 0.75)
			steel.metallic = 0.6
			_mesh(bit, Vector3(0, -0.5, 0), steel, _rotor)
			_charge_light = StandardMaterial3D.new()
			_charge_light.albedo_color = Color(0.3, 1.0, 0.45)
			_charge_light.emission_enabled = true
			_charge_light.emission = Color(0.15, 0.8, 0.3)
			_detail(Vector3(0.3, 0.08, 0.02), Vector3(0, 2.1, -0.61), _charge_light)
		"bateria":
			# Armario bajo con celdas a la vista y una barra que marca la carga.
			var cabinet := BoxMesh.new()
			cabinet.size = Vector3(1.4, 1.2, 0.8)
			mesh_instance.mesh = cabinet
			mesh_instance.position.y = 0.6
			material.albedo_color = Color(0.3, 0.33, 0.37)
			material.metallic = 0.3
			shape.size = Vector3(1.4, 1.3, 0.8)
			var cell := StandardMaterial3D.new()
			cell.albedo_color = Color(0.85, 0.87, 0.9)
			for i in 3:
				var can := CylinderMesh.new()
				can.top_radius = 0.16
				can.bottom_radius = 0.16
				can.height = 0.25
				can.radial_segments = 8
				_mesh(can, Vector3(-0.4 + i * 0.4, 1.32, 0), cell)
			var accent := StandardMaterial3D.new()
			accent.albedo_color = Color(0.95, 0.55, 0.15)
			_detail(Vector3(1.42, 0.08, 0.82), Vector3(0, 0.1, 0), accent)
			_detail(Vector3(1.1, 0.2, 0.02), Vector3(0, 0.75, -0.41), cell)
			_battery_material = StandardMaterial3D.new()
			_battery_material.albedo_color = Color(0.3, 1.0, 0.45)
			_battery_material.emission_enabled = true
			_battery_material.emission = Color(0.15, 0.8, 0.3)
			_battery_bar = _detail(Vector3(1.0, 0.12, 0.02), Vector3(0, 0.75, -0.42), _battery_material)
		"cama":
			# Somier metálico, colchón, almohada y manta. La cabecera va detrás (+Z).
			var base := BoxMesh.new()
			base.size = Vector3(1.0, 0.35, 2.0)
			mesh_instance.mesh = base
			mesh_instance.position.y = 0.175
			material.albedo_color = Color(0.55, 0.6, 0.66)
			material.metallic = 0.3
			shape.size = Vector3(1.0, 0.6, 2.0)
			var mattress := StandardMaterial3D.new()
			mattress.albedo_color = Color(0.9, 0.9, 0.86)
			_detail(Vector3(0.94, 0.15, 1.94), Vector3(0, 0.42, 0), mattress)
			_detail(Vector3(0.6, 0.1, 0.35), Vector3(0, 0.55, 0.7), mattress)
			var blanket := StandardMaterial3D.new()
			blanket.albedo_color = Color(0.2, 0.4, 0.7)
			_detail(Vector3(0.98, 0.06, 1.2), Vector3(0, 0.51, -0.35), blanket)
			var accent := StandardMaterial3D.new()
			accent.albedo_color = Color(0.95, 0.55, 0.15)
			_detail(Vector3(1.0, 0.6, 0.08), Vector3(0, 0.5, 0.98), accent)
		"farola":
			# Poste con una lámpara arriba y una placa solar pequeña.
			var pole := CylinderMesh.new()
			pole.top_radius = 0.05
			pole.bottom_radius = 0.08
			pole.height = 3.0
			pole.radial_segments = 6
			mesh_instance.mesh = pole
			mesh_instance.position.y = 1.5
			material.albedo_color = Color(0.3, 0.33, 0.37)
			shape.size = Vector3(0.4, 3.2, 0.4)
			_detail(Vector3(0.35, 0.1, 0.35), Vector3(0, 0.05, 0), material)
			_detail(Vector3(0.7, 0.06, 0.08), Vector3(0, 3.0, -0.3), material)
			_lamp_material = StandardMaterial3D.new()
			_lamp_material.albedo_color = Color(1.0, 0.95, 0.8)
			_lamp_material.emission_enabled = true
			_lamp_material.emission = Color(1.0, 0.85, 0.55)
			_detail(Vector3(0.4, 0.12, 0.3), Vector3(0, 2.92, -0.6), _lamp_material)
			var solar := StandardMaterial3D.new()
			solar.albedo_color = Color(0.15, 0.25, 0.6)
			var panel := _detail(Vector3(0.5, 0.04, 0.4), Vector3(0, 3.25, 0.05), solar)
			panel.rotation_degrees.x = -20.0
			_lamp = OmniLight3D.new()
			_lamp.position = Vector3(0, 2.7, -0.6)
			_lamp.omni_range = 12.0
			_lamp.light_energy = 1.4
			_lamp.light_color = Color(1.0, 0.9, 0.7)
			add_child(_lamp)
		"terminal":
			# Consola con pantalla inclinada y una ranura para los chips.
			var desk := BoxMesh.new()
			desk.size = Vector3(1.2, 1.0, 0.7)
			mesh_instance.mesh = desk
			mesh_instance.position.y = 0.5
			material.albedo_color = Color(0.3, 0.33, 0.37)
			material.metallic = 0.3
			shape.size = Vector3(1.2, 1.7, 0.7)
			var screen := StandardMaterial3D.new()
			screen.albedo_color = Color(0.3, 0.9, 1.0)
			screen.emission_enabled = true
			screen.emission = Color(0.1, 0.6, 0.8)
			var frame := _detail(Vector3(1.1, 0.7, 0.08), Vector3(0, 1.35, 0.1), material)
			frame.rotation_degrees.x = 15.0
			var glass := _detail(Vector3(0.95, 0.55, 0.02), Vector3(0, 1.35, 0.05), screen)
			glass.rotation_degrees.x = 15.0
			var accent := StandardMaterial3D.new()
			accent.albedo_color = Color(0.95, 0.55, 0.15)
			_detail(Vector3(1.22, 0.08, 0.72), Vector3(0, 0.95, 0), accent)
			_detail(Vector3(0.3, 0.04, 0.12), Vector3(0.35, 1.0, -0.2), screen)
		"geotermico":
			# Torre ancha sobre una grieta roja, con tubos y una chimenea de vapor.
			var tower := CylinderMesh.new()
			tower.top_radius = 0.8
			tower.bottom_radius = 1.1
			tower.height = 2.4
			tower.radial_segments = 8
			mesh_instance.mesh = tower
			mesh_instance.position.y = 1.2
			material.albedo_color = Color(0.5, 0.52, 0.56)
			material.metallic = 0.4
			shape.size = Vector3(2.4, 3.2, 2.4)
			var lava := StandardMaterial3D.new()
			lava.albedo_color = Color(1.0, 0.35, 0.1)
			lava.emission_enabled = true
			lava.emission = Color(1.0, 0.3, 0.05)
			_detail(Vector3(2.4, 0.06, 0.25), Vector3(0, 0.03, 0), lava)
			_detail(Vector3(0.25, 0.06, 2.4), Vector3(0, 0.03, 0), lava)
			var band := StandardMaterial3D.new()
			band.albedo_color = Color(0.3, 0.55, 0.95)
			var ring := CylinderMesh.new()
			ring.top_radius = 0.95
			ring.bottom_radius = 0.95
			ring.height = 0.2
			ring.radial_segments = 8
			_mesh(ring, Vector3(0, 1.6, 0), band)
			var chimney := CylinderMesh.new()
			chimney.top_radius = 0.3
			chimney.bottom_radius = 0.4
			chimney.height = 0.8
			chimney.radial_segments = 6
			_mesh(chimney, Vector3(0, 2.8, 0), material)
			for sx in [-1.0, 1.0]:
				var pipe := CylinderMesh.new()
				pipe.top_radius = 0.12
				pipe.bottom_radius = 0.12
				pipe.height = 2.0
				pipe.radial_segments = 6
				_mesh(pipe, Vector3(sx * 1.05, 1.0, 0.0), band)
		"telepuerto":
			# Plataforma redonda con tres columnas y un anillo de luz encima.
			var pad := CylinderMesh.new()
			pad.top_radius = 1.2
			pad.bottom_radius = 1.35
			pad.height = 0.3
			pad.radial_segments = 10
			mesh_instance.mesh = pad
			mesh_instance.position.y = 0.15
			material.albedo_color = Color(0.35, 0.37, 0.42)
			material.metallic = 0.5
			shape.size = Vector3(2.4, 0.3, 2.4)
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(0.7, 0.5, 1.0)
			glow.emission_enabled = true
			glow.emission = Color(0.5, 0.3, 1.0)
			_charge_light = glow
			var disc := CylinderMesh.new()
			disc.top_radius = 0.9
			disc.bottom_radius = 0.9
			disc.height = 0.04
			disc.radial_segments = 10
			_mesh(disc, Vector3(0, 0.32, 0), glow)
			for k in 3:
				var angle := k * TAU / 3.0
				_detail(Vector3(0.18, 2.4, 0.18), Vector3(cos(angle) * 1.1, 1.4, sin(angle) * 1.1), material)
			var halo := TorusMesh.new()
			halo.inner_radius = 0.95
			halo.outer_radius = 1.15
			halo.rings = 12
			halo.ring_segments = 4
			_mesh(halo, Vector3(0, 2.6, 0), glow)
		"liberador":
			# Tanques verticales de gas naranja y una chimenea que lo suelta.
			var base := BoxMesh.new()
			base.size = Vector3(2.4, 0.4, 1.6)
			mesh_instance.mesh = base
			mesh_instance.position.y = 0.2
			material.albedo_color = Color(0.4, 0.42, 0.46)
			shape.size = Vector3(2.4, 3.6, 1.6)
			var gas := StandardMaterial3D.new()
			gas.albedo_color = Color(1.0, 0.6, 0.25)
			gas.metallic = 0.3
			gas.roughness = 0.4
			for sx in [-0.7, 0.0, 0.7]:
				var tank := CapsuleMesh.new()
				tank.radius = 0.32
				tank.height = 1.8
				tank.radial_segments = 8
				tank.rings = 2
				_mesh(tank, Vector3(sx, 1.3, -0.3), gas)
			var stack := CylinderMesh.new()
			stack.top_radius = 0.25
			stack.bottom_radius = 0.35
			stack.height = 3.2
			stack.radial_segments = 6
			_mesh(stack, Vector3(0.6, 1.9, 0.45), material)
			var hot := StandardMaterial3D.new()
			hot.albedo_color = Color(1.0, 0.45, 0.15)
			hot.emission_enabled = true
			hot.emission = Color(0.9, 0.35, 0.05)
			_charge_light = hot
			_detail(Vector3(0.4, 0.1, 0.4), Vector3(0.6, 3.5, 0.45), hot)
		"torre":
			# Torre alta con aletas que giran arriba y bocas de gas violeta.
			var column := CylinderMesh.new()
			column.top_radius = 0.35
			column.bottom_radius = 0.8
			column.height = 5.0
			column.radial_segments = 8
			mesh_instance.mesh = column
			mesh_instance.position.y = 2.5
			material.albedo_color = Color(0.82, 0.84, 0.88)
			material.metallic = 0.4
			shape.size = Vector3(1.8, 5.6, 1.8)
			var gas := StandardMaterial3D.new()
			gas.albedo_color = Color(0.75, 0.6, 1.0)
			gas.emission_enabled = true
			gas.emission = Color(0.45, 0.3, 0.8)
			_charge_light = gas
			for k in 4:
				var angle := k * TAU / 4.0
				var fin := _detail(Vector3(0.1, 1.6, 0.6), Vector3(cos(angle) * 0.75, 0.8, sin(angle) * 0.75), material)
				fin.rotation.y = -angle
				_detail(Vector3(0.2, 0.2, 0.2), Vector3(cos(angle) * 0.55, 2.0, sin(angle) * 0.55), gas)
			_rotor = Node3D.new()
			_rotor.position.y = 5.1
			add_child(_rotor)
			for k in 3:
				var blade := BoxMesh.new()
				blade.size = Vector3(1.6, 0.05, 0.25)
				var part := _mesh(blade, Vector3.ZERO, gas, _rotor)
				part.rotation_degrees = Vector3(10.0, k * 60.0, 0)
		"antena":
			# Mástil con una parabólica inclinada hacia el cielo y una luz roja.
			var mast := CylinderMesh.new()
			mast.top_radius = 0.12
			mast.bottom_radius = 0.2
			mast.height = 2.6
			mast.radial_segments = 6
			mesh_instance.mesh = mast
			mesh_instance.position.y = 1.3
			material.albedo_color = Color(0.8, 0.82, 0.86)
			material.metallic = 0.5
			shape.size = Vector3(1.6, 3.4, 1.6)
			_detail(Vector3(1.0, 0.25, 1.0), Vector3(0, 0.12, 0), material)
			var dish := CylinderMesh.new()
			dish.top_radius = 0.9
			dish.bottom_radius = 0.05
			dish.height = 0.35
			dish.radial_segments = 8
			var dish_part := _mesh(dish, Vector3(0, 2.9, 0), material)
			dish_part.rotation_degrees = Vector3(-50.0, 0, 0)
			var signal_light := StandardMaterial3D.new()
			signal_light.albedo_color = Color(1.0, 0.3, 0.25)
			signal_light.emission_enabled = true
			signal_light.emission = Color(1.0, 0.2, 0.15)
			_detail(Vector3(0.12, 0.12, 0.12), Vector3(0, 2.68, 0), signal_light)
	mesh_instance.material_override = material
	add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = _hang + shape.size.y / 2.0
	add_child(collision)
	footprint = shape.size + Vector3(0, _hang, 0)
	if Game.MACHINES[kind].has("display"):
		update_screen()
	_merge_static_parts()



## Textos y barras de la pantalla grande (índice y las cuatro métricas) o de
## un monitor (una métrica), según el tipo.
func _add_screen_texts() -> void:
	if kind == "pantalla":
		_screen_title = _screen_label("", Vector2(0, 0.48), 34, HORIZONTAL_ALIGNMENT_CENTER)
		_screen_value = _screen_label("", Vector2(-0.82, 0.3), 30, HORIZONTAL_ALIGNMENT_LEFT)
		_add_bar("index", Vector2(-0.82, 0.16), 1.64, 0.1)
		for i in Game.METRICS.size():
			var metric: String = Game.METRICS[i]
			var y := -0.03 - i * 0.15
			_screen_label(Game.METRIC_NAMES[metric], Vector2(-0.82, y), 24, HORIZONTAL_ALIGNMENT_LEFT, METRIC_COLORS[metric])
			_add_bar(metric, Vector2(-0.3, y), 0.82, 0.07)
			_bars[-1]["value"] = _screen_label("", Vector2(0.82, y), 24, HORIZONTAL_ALIGNMENT_RIGHT, METRIC_COLORS[metric])
	else:
		var metric := String(Game.MACHINES[kind]["display"])
		var color: Color = METRIC_COLORS[metric]
		_screen_title = _screen_label(String(Game.METRIC_NAMES[metric]).to_upper(), Vector2(0, 0.26), 30, HORIZONTAL_ALIGNMENT_CENTER, color)
		_screen_value = _screen_label("", Vector2(0, 0.07), 64, HORIZONTAL_ALIGNMENT_CENTER, color)
		_add_bar(metric, Vector2(-0.4, -0.13), 0.8, 0.08)
		_screen_rate = _screen_label("", Vector2(0, -0.27), 22, HORIZONTAL_ALIGNMENT_CENTER)


## Monta la máquina con su modelo (models/<modelo>.glb), la colisión de siempre
## y lo que el código anima. false si el modelo no existe: se usa la forma por código.
func _setup_from_model() -> bool:
	var info: Dictionary = MODELS[kind]
	if not _load_model(info["model"]):
		return false
	_hang = info.get("hang", 0.0)
	match kind:
		"liberador", "telepuerto", "torre", "cargador", "extractor", "extractor_titanio":
			_charge_light = _model_light
		"cultivo":
			_add_fruits_by_code()
		"insectos":
			_add_insects_by_code()
		"colector":
			_collected.scale.y = 0.05
		"musgo":
			# En otra capa para que el jugador lo pise sin tropezar; el rayo de
			# la herramienta sí lo ve.
			collision_layer = 2
		"arbol_modificado":
			_size = 1.4
			scale = Vector3.ONE * _size
		"fabricador":
			_fab_glow = _model_light
			_fab_glow.emission_energy_multiplier = 0.6
		"farola":
			_lamp_material = _model_light
			_lamp = OmniLight3D.new()
			_lamp.position = Vector3(0, 2.7, -0.6)
			_lamp.omni_range = 12.0
			_lamp.light_energy = 1.4
			_lamp.light_color = Color(1.0, 0.9, 0.7)
			add_child(_lamp)
		"pantalla", "monitor_oxigeno", "monitor_calor", "monitor_presion", "monitor_biomasa":
			_screen_center = info["center"]
			_add_screen_texts()
	var shape := BoxShape3D.new()
	shape.size = info["shape"]
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = _hang + shape.size.y / 2.0
	add_child(collision)
	footprint = shape.size + Vector3(0, _hang, 0)
	if Game.MACHINES[kind].has("display"):
		update_screen()
	_merge_static_parts()
	return true


## Carga models/<nombre>.glb: sus mallas pasan a ser hijas de la máquina. Las
## piezas con nombre se animan desde el código: "Rotor" gira, "Brazo" (el
## fabricador) y "Piston" (la bomba) se desplazan y "Luz" cambia de brillo
## (su material es propio). Cada una cuelga de un nodo en su punto de giro.
func _load_model(model: String) -> bool:
	var path := "res://models/%s.glb" % model
	if not ResourceLoader.exists(path):
		return false
	var scene: Node3D = (load(path) as PackedScene).instantiate()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var part := MeshInstance3D.new()
		part.mesh = node.mesh
		for surface in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(surface)
			var finish := source.resource_name if source else "mate"
			var material := _palette_material(finish)
			if node.name == "Luz":
				material = material.duplicate()
				_model_light = material
			part.set_surface_override_material(surface, material)
		if node.name in ["Rotor", "Brazo", "Piston", "Aspas", "Barra", "Agua"]:
			var pivot := Node3D.new()
			pivot.position = node.position
			add_child(pivot)
			pivot.add_child(part)
			match node.name:
				"Rotor":
					_rotor = pivot
				"Brazo":
					_arm = pivot
				"Piston":
					_piston = pivot
				"Aspas":
					_spinner = pivot
				"Barra":
					_battery_bar = pivot
				"Agua":
					_collected = pivot
		else:
			part.transform = node.transform
			add_child(part)
	scene.free()
	return true


## Los frutos del bancal: uno por verdura lista, en los sitios de los brotes
## del modelo; se esconden o se enseñan según lo que haya.
func _add_fruits_by_code() -> void:
	var fruit := SphereMesh.new()
	fruit.radius = 0.08
	fruit.height = 0.15
	fruit.radial_segments = 6
	fruit.rings = 3
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.9, 0.25, 0.12)
	red.roughness = 0.6
	for i in 6:
		for j in 2:
			var ripe := _mesh(fruit, Vector3(-0.65 + i * 0.26, 0.76, -0.18 + j * 0.36), red)
			ripe.visible = false
			_fruits.append(ripe)


## Los insectos del criadero: seis puntos amarillos que dan vueltas.
func _add_insects_by_code() -> void:
	var bug := StandardMaterial3D.new()
	bug.albedo_color = Color(1.0, 0.85, 0.2)
	bug.emission_enabled = true
	bug.emission = Color(0.4, 0.3, 0.0)
	for i in 6:
		var insect := _detail(Vector3(0.07, 0.05, 0.07), Vector3(0, 1.0, 0), bug)
		insect.set_meta("phase", i * 1.7)
		_insects.append(insect)


## Cuelga de "parent" las mallas de models/<modelo>.glb con los materiales de la
## paleta, sin piezas animadas (róver, dron, hélices). "flip" gira el modelo 180°
## sobre Y (la rueda izquierda). false si el modelo no existe.
static func attach_model(model: String, parent: Node3D, flip := false) -> bool:
	var path := "res://models/%s.glb" % model
	if not ResourceLoader.exists(path):
		return false
	var scene: Node3D = (load(path) as PackedScene).instantiate()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var part := MeshInstance3D.new()
		part.mesh = node.mesh
		for surface in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(surface)
			part.set_surface_override_material(surface, _palette_material(source.resource_name if source else "mate"))
		part.transform = node.transform
		if flip:
			part.rotate_y(PI)
		parent.add_child(part)
	scene.free()
	return true


## Material compartido de un acabado ("mate", "metal" o "brillo") que toma el
## color de la paleta.
static func _palette_material(finish: String) -> StandardMaterial3D:
	if _palette_materials.has(finish):
		return _palette_materials[finish]
	var palette := load("res://models/paleta.png") as Texture2D
	var material := StandardMaterial3D.new()
	material.albedo_texture = palette
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	match finish:
		"metal":
			material.metallic = 0.5
			material.roughness = 0.4
		"brillo":
			material.roughness = 0.4
			material.emission_enabled = true
			material.emission_texture = palette
			material.emission_energy_multiplier = 1.0
		_:
			material.roughness = 0.7
	_palette_materials[finish] = material
	return material


## Perforadora hecha con primitivas (la de antes del modelo glTF).
func _drill_rig_by_code(mesh_instance: MeshInstance3D, material: StandardMaterial3D) -> void:
	# Torre de perforación con la broca girando y un respiradero de gas.
	var base := BoxMesh.new()
	base.size = Vector3(1.6, 0.3, 1.6)
	mesh_instance.mesh = base
	mesh_instance.position.y = 0.15
	material.albedo_color = Color(0.45, 0.47, 0.5)
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.95, 0.7, 0.15)
	for corner in [Vector3(-0.6, 0, -0.6), Vector3(0.6, 0, -0.6), Vector3(-0.6, 0, 0.6), Vector3(0.6, 0, 0.6)]:
		var leg := BoxMesh.new()
		leg.size = Vector3(0.1, 2.7, 0.1)
		var part := _mesh(leg, Vector3(corner.x * 0.67, 1.6, corner.z * 0.67), frame)
		# Patas inclinadas hacia el centro: torre en forma de pirámide.
		part.rotation = Vector3(-corner.z * 0.25, 0, corner.x * 0.25)
	_detail(Vector3(0.5, 0.15, 0.5), Vector3(0, 2.95, 0), frame)
	_rotor = Node3D.new()
	_rotor.position.y = 0.3
	add_child(_rotor)
	var bit := CylinderMesh.new()
	bit.top_radius = 0.12
	bit.bottom_radius = 0.03
	bit.height = 2.4
	bit.radial_segments = 5
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.7, 0.72, 0.75)
	steel.metallic = 0.6
	_mesh(bit, Vector3(0, 1.1, 0), steel, _rotor)
	var arm := BoxMesh.new()
	arm.size = Vector3(0.5, 0.06, 0.06)
	_mesh(arm, Vector3(0, 2.2, 0), frame, _rotor)
	var gas := StandardMaterial3D.new()
	gas.albedo_color = Color(0.75, 0.6, 1.0)
	gas.emission_enabled = true
	gas.emission = Color(0.45, 0.3, 0.8)
	var vent := CylinderMesh.new()
	vent.top_radius = 0.12
	vent.bottom_radius = 0.16
	vent.height = 0.8
	vent.radial_segments = 6
	_mesh(vent, Vector3(0.6, 0.7, 0.6), material)
	var glow := CylinderMesh.new()
	glow.top_radius = 0.1
	glow.bottom_radius = 0.1
	glow.height = 0.05
	glow.radial_segments = 6
	_mesh(glow, Vector3(0.6, 1.11, 0.6), gas)

## Junta en pocas mallas las piezas que nunca se mueven ni cambian de brillo;
## las que se animan (giran, suben, se encienden, se esconden) se quedan sueltas.
func _merge_static_parts() -> void:
	var moving := [_spinner, _rotor, _piston, _battery_bar, _collected, _lamp, _arm]
	moving.append_array(_drones)
	moving.append_array(_fruits)
	moving.append_array(_insects)
	for bar in _bars:
		moving.append(bar["fill"])
	var changing := [_charge_light, _battery_material, _lamp_material, _fab_glow]
	var parts := []
	for child in get_children():
		if child is MeshInstance3D and not child in moving and MeshMerge.can_merge(child, changing):
			parts.append(child)
	if parts.size() > 1:
		MeshMerge.merge(self, parts)


func _ready() -> void:
	# Los drones solo salen de una estación colocada (con su entrada de partida).
	if Game.MACHINES[kind].get("gathers", false) and not data.is_empty() and _drones.is_empty():
		for child in get_children():
			if child.has_meta("sample_drone"):
				child.visible = false
		for i in DRONE_COUNT:
			var drone := Drone.new()
			drone.station = self
			drone.dock = Vector3((-1.0 if i == 0 else 1.0) * 0.95, 1.32, 0)
			add_child(drone)
			_drones.append(drone)


## Puertas, rendijas, tiradores y una franja naranja en el frente (-Z).
func _add_locker_details() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.3, 0.33, 0.37)
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color(0.95, 0.55, 0.15)
	var front := -0.3
	# Ranura entre las dos puertas.
	_detail(Vector3(0.02, 1.8, 0.02), Vector3(0, 0.95, front), dark)
	for sx in [-1.0, 1.0]:
		# Tirador junto a la ranura.
		_detail(Vector3(0.03, 0.22, 0.04), Vector3(sx * 0.06, 1.0, front - 0.01), accent)
		# Rendijas de ventilación arriba de cada puerta.
		for k in 3:
			_detail(Vector3(0.24, 0.025, 0.02), Vector3(sx * 0.2, 1.65 - k * 0.07, front), dark)
	_detail(Vector3(0.82, 0.08, 0.62), Vector3(0, 0.12, 0), accent)


func _detail_in(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, pos, material, parent)


func _detail(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, pos, material)


# Altura del centro de la pantalla que se está construyendo, para colocar
# textos y barras relativos a él.
var _screen_center := 0.0


## Marco, cristal oscuro y peana de una pantalla de tamaño "size" con el
## centro a la altura "center". La cara que se mira es la delantera (-Z).
## Devuelve el poste, que es la malla principal con el material dado.
func _build_screen(size: Vector2, center: float, material: StandardMaterial3D) -> BoxMesh:
	_screen_center = center
	material.albedo_color = Color(0.35, 0.38, 0.42)
	material.metallic = 0.3
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.22, 0.24, 0.27)
	_detail(Vector3(size.x + 0.1, size.y + 0.1, 0.12), Vector3(0, center, 0), frame)
	var foot := StandardMaterial3D.new()
	foot.albedo_color = Color(0.3, 0.32, 0.36)
	_detail(Vector3(0.6, 0.06, 0.4), Vector3(0, 0.03, 0), foot)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.03, 0.06, 0.09)
	glass.emission_enabled = true
	glass.emission = Color(0.02, 0.05, 0.08)
	glass.roughness = 0.2
	_detail(Vector3(size.x, size.y, 0.01), Vector3(0, center, -0.065), glass)
	var post := BoxMesh.new()
	post.size = Vector3(0.12, center - size.y / 2.0, 0.12)
	return post


## Texto en la cara de la pantalla. "pos" va relativa al centro de la pantalla.
func _screen_label(text: String, pos: Vector2, size: int, align: HorizontalAlignment,
		color := Color(0.85, 0.92, 1.0)) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.0025
	label.outline_size = 0
	label.modulate = color
	label.horizontal_alignment = align
	label.double_sided = false
	# Label3D mira hacia +Z; se gira para que se lea desde delante (-Z).
	label.rotation_degrees.y = 180.0
	# "pos" es como se ve de frente: con el giro, su x va al revés en el modelo.
	label.position = Vector3(-pos.x, _screen_center + pos.y, -0.075)
	add_child(label)
	return label


## Barra horizontal que empieza en "pos" (borde izquierdo, visto de frente).
func _add_bar(metric: String, pos: Vector2, width: float, height: float) -> void:
	var back := StandardMaterial3D.new()
	back.albedo_color = Color(0.12, 0.15, 0.2)
	back.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Vista de frente la x crece hacia la izquierda del modelo: se invierte.
	var left := -pos.x
	_detail(Vector3(width, height, 0.01), Vector3(left - width / 2.0, _screen_center + pos.y, -0.072), back)
	var color: Color = METRIC_COLORS[metric]
	var bright := StandardMaterial3D.new()
	bright.albedo_color = color
	bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fill := _detail(Vector3(width, height, 0.01), Vector3(left, _screen_center + pos.y, -0.078), bright)
	_bars.append({"metric": metric, "fill": fill, "left": left, "width": width})


## Pone al día textos y barras. "sample" (0 a 1) rellena todo a ese valor,
## para los iconos del menú.
func update_screen(sample := -1.0) -> void:
	for bar in _bars:
		var metric := String(bar["metric"])
		var value := sample * 100.0 if sample >= 0.0 else _metric_value(metric)
		var part := clampf(value / 100.0, 0.0, 1.0)
		var fill: MeshInstance3D = bar["fill"]
		fill.visible = part > 0.0
		fill.scale.x = maxf(part, 0.001)
		fill.position.x = float(bar["left"]) - float(bar["width"]) * part / 2.0
		if bar.has("value"):
			bar["value"].text = "%d %%" % floori(value)
	var display := String(Game.MACHINES[kind]["display"])
	var value := sample * 100.0 if sample >= 0.0 else _metric_value(display)
	if display == "index":
		var stage: int = Game.stage
		_screen_title.text = "TERRAFORMACIÓN · %s" % Game.STAGES[stage]["name"]
		if stage + 1 < Game.STAGES.size():
			_screen_value.text = "Índice %.1f %%  ·  %s al %d %%" % [value, Game.STAGES[stage + 1]["name"], int(Game.STAGES[stage + 1]["threshold"])]
		else:
			_screen_value.text = "Índice %.1f %%  ·  planeta habitable" % value
	else:
		_screen_value.text = "%.1f %%" % value
		var rate := 1.5 if sample >= 0.0 else Game.metric_rate(display) * 60.0
		_screen_rate.text = "+%.1f %% por minuto" % rate if rate > 0.0 else "sin máquinas en marcha"


func _metric_value(metric: String) -> float:
	return Game.terraform_index() if metric == "index" else float(Game.get(metric))


func _mesh(mesh: Mesh, pos: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.material_override = material
	(parent if parent else self).add_child(part)
	return part


## Mancha de musgo: un disco bajo y abultado de caras planas con tonos de
## verde distintos.
static func _moss_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	const SIDES := 9
	var center := Vector3(0, 0.22, 0)
	var ring := []
	for i in SIDES:
		var angle := TAU * i / SIDES
		var radius := rng.randf_range(0.55, 0.75)
		ring.append(Vector3(cos(angle) * radius, rng.randf_range(0.06, 0.14), sin(angle) * radius))
	for i in SIDES:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % SIDES]
		var shade := rng.randf_range(0.75, 1.15)
		st.set_color(Color(shade, shade, shade))
		# Cara de arriba y borde hasta el suelo.
		for v in [center, a, b, a, Vector3(b.x, 0, b.z), b, a, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Las plantas recién plantadas empiezan pequeñas y crecen.
func sprout() -> void:
	if Game.MACHINES[kind].has("grow_time"):
		_growth = 0.0
		scale = Vector3.ONE * 0.3 * _size


## Parte de la cápsula: no se puede desmontar.
func is_fixed() -> bool:
	return bool(data.get("fixed", false)) or bool(Game.MACHINES[kind].get("fixed", false))


func is_storage() -> bool:
	return Game.MACHINES[kind].has("storage")


## En la taquilla se guarda de todo; de la bomba, el bancal y la estación de
## drones solo se saca lo que traen.
func accepts_items() -> bool:
	return not Game.MACHINES[kind].has("produces") and not Game.MACHINES[kind].get("gathers", false)


func capacity() -> int:
	return int(Game.MACHINES[kind].get("storage", 0))


## Lo guardado en la taquilla: {recurso: cantidad}.
func items() -> Dictionary:
	if not data.has("items"):
		data["items"] = {}
	return data["items"]


func stored_total() -> int:
	var total := 0
	for id in items():
		total += int(items()[id])
	return total


## Convierte la construcción en una silueta sin colisión que se dibuja con
## el material dado (verde o rojo en el modo de colocación).
func make_ghost(material: Material) -> void:
	for child in get_children():
		if child is CollisionShape3D:
			remove_child(child)
			child.free()
		elif child is MeshInstance3D:
			child.material_override = material
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif child is Label3D:
			child.visible = false
	for pivot in [_rotor, _arm, _piston, _spinner, _battery_bar, _collected]:
		if pivot:
			for child in pivot.get_children():
				if child is MeshInstance3D:
					child.material_override = material
					child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bars.clear()


func _process(delta: float) -> void:
	var jank_t := Time.get_ticks_usec()
	_process_body(delta)
	JankLog.add("máquinas._process", jank_t)


func _process_body(delta: float) -> void:
	if _spinner:
		_spinner.rotate_z(delta * 2.0)
	if _rotor and Game.energy_ratio() > 0.0:
		_rotor.rotate_y(delta * 4.0 * Game.energy_ratio())
	if _charge_light:
		_charge_light.emission_energy_multiplier = 1.0 if Game.energy_ratio() > 0.0 else 0.1
	if _battery_bar:
		var charge := Game.battery_percent() / 100.0
		_battery_bar.scale.x = maxf(0.02, charge)
		_battery_bar.position.x = -0.5 * (1.0 - charge)
	if _arm:
		_animate_fabricator(delta)
	if _lamp:
		var on := Game.is_night() and not data.is_empty()
		_lamp.visible = on
		_lamp_material.emission_energy_multiplier = 2.0 if on else 0.1
	if _bars.size() > 0:
		_screen_time -= delta
		if _screen_time <= 0.0:
			_screen_time = SCREEN_REFRESH
			update_screen()
	if _growth < 1.0:
		_growth = minf(1.0, _growth + delta / float(Game.MACHINES[kind]["grow_time"]))
		scale = Vector3.ONE * lerpf(0.3, 1.0, _growth) * _size
	if Game.MACHINES[kind].has("produces"):
		_produce(delta)
	if not _insects.is_empty():
		_move_insects()


## Mientras se fabrica el brazo va de lado a lado y las luces pulsan.
func _animate_fabricator(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var busy := Game.fabricating != "" and camera != null and global_position.distance_to(camera.global_position) < 6.0
	if busy:
		_arm_time += delta
		_arm.position.x = sin(_arm_time * 5.0) * 0.4
		_fab_glow.emission_energy_multiplier = 1.4 + sin(_arm_time * 12.0) * 0.6
	else:
		_arm.position.x = move_toward(_arm.position.x, 0.0, delta * 1.5)
		_fab_glow.emission_energy_multiplier = 0.6


## Los insectos dan vueltas en órbitas distintas; sin energía se posan.
func _move_insects() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var active := Game.energy_ratio() > 0.0
	for insect in _insects:
		var phase := float(insect.get_meta("phase"))
		if active:
			var radius := 0.6 + 0.3 * sin(t * 0.7 + phase)
			insect.position = Vector3(cos(t * 1.8 + phase) * radius, 0.75 + 0.35 * sin(t * 2.3 + phase * 2.0), sin(t * 1.8 + phase) * radius)
		else:
			insect.position = Vector3(cos(phase) * 0.8, 0.4, sin(phase) * 0.8)


## La bomba y el bancal sacan una unidad cada "produce_time" segundos, más
## despacio si les falta energía, hasta llenarse.
func _produce(delta: float) -> void:
	var ratio := Game.production_ratio(kind, global_position) if is_inside_tree() else 0.0
	var total := stored_total()
	var full := total >= capacity()
	if _piston:
		_piston.position.y = 1.5 + (0.0 if full or ratio <= 0.0 else sin(Time.get_ticks_msec() * 0.006) * 0.12)
	for i in _fruits.size():
		_fruits[i].visible = i < total
	if _collected:
		_collected.scale.y = maxf(0.05, float(total) / capacity())
	if full or ratio <= 0.0 or data.is_empty():
		return
	_produce_time += delta * ratio
	var period := float(Game.MACHINES[kind]["produce_time"])
	if _produce_time >= period:
		_produce_time -= period
		var resource := produced_resource()
		items()[resource] = int(items().get(resource, 0)) + 1


## Lo que saca: el extractor, lo del depósito sobre el que está.
func produced_resource() -> String:
	var resource := String(Game.MACHINES[kind]["produces"])
	if resource == "deposit":
		return String(data.get("resource", "hierro"))
	return resource


## La cama, el terminal y el telepuerto se usan con E o con clic.
func is_usable() -> bool:
	var machine: Dictionary = Game.MACHINES[kind]
	return machine.get("bed", false) or machine.get("research", false) or machine.get("teleport", false) \
			or machine.get("fabricator", false)


func use() -> void:
	if Game.MACHINES[kind].get("fabricator", false):
		Game.fabricator_requested.emit()
	elif Game.MACHINES[kind].get("research", false):
		Game.research_requested.emit()
	elif Game.MACHINES[kind].get("teleport", false):
		_teleport()
	else:
		Game.sleep(data)


## Lleva al jugador al siguiente telepuerto de la lista, dando la vuelta.
func _teleport() -> void:
	var pads := []
	for m in Game.machines:
		if Game.MACHINES[String(m["kind"])].get("teleport", false):
			pads.append(m)
	if pads.size() < 2:
		Game.message.emit("Construye otro telepuerto para viajar entre los dos.")
		return
	if Game.energy_ratio() <= 0.0:
		Game.message.emit("El telepuerto no tiene energía.")
		return
	var index := 0
	for i in pads.size():
		if is_same(pads[i], data):
			index = i
	var target: Dictionary = pads[(index + 1) % pads.size()]
	var pos := Vector3(float(target["x"]), float(target["y"]), float(target["z"]))
	Sfx.play("etapa")
	get_tree().get_first_node_in_group("player").teleport_to(pos + Vector3(0, 0.4, 0))


func get_hint() -> String:
	var recipe_name: String = Game.RECIPES[kind]["name"]
	if kind == "extractor":
		recipe_name = "Extractor de %s" % String(Game.RESOURCE_NAMES[produced_resource()]).to_lower()
	if Game.MACHINES[kind].get("fabricator", false):
		return "%s · E o clic para fabricar" % recipe_name
	if Game.MACHINES[kind].get("research", false):
		return "%s · %d chips · E o clic para investigar" % [recipe_name, int(Game.inventory.get("chip", 0))]
	if Game.MACHINES[kind].get("satellite", false):
		return "%s · conectado con los satélites · M abre el mapa" % recipe_name
	if Game.MACHINES[kind].get("teleport", false):
		return "%s · E o clic para viajar al siguiente telepuerto" % recipe_name
	if is_usable():
		return "%s · E o clic para dormir%s" % [recipe_name, "" if Game.is_night() else " (solo de noche)"]
	if kind == "bateria":
		return "%s · carga %d %% · da hasta %d de energía" % [recipe_name, roundi(Game.battery_percent()), Game.BATTERY_POWER]
	if kind == "farola":
		return "%s · se enciende sola de noche" % recipe_name
	if is_storage():
		var state := ""
		if Game.MACHINES[kind].get("rain", false):
			state = " · llenándose con la lluvia" if Game.is_raining() else " · espera a que llueva"
		elif (Game.MACHINES[kind].has("produces") or not _drones.is_empty()) and Game.energy_ratio() <= 0.0:
			state = " · sin energía"
		elif not _drones.is_empty():
			var parts := PackedStringArray()
			for drone in _drones:
				parts.append(drone.status_text())
			state = " · drones: %s" % ", ".join(parts)
		return "%s · %d / %d%s · E o clic para abrir" % [recipe_name, stored_total(), capacity(), state]
	var display := String(Game.MACHINES[kind].get("display", ""))
	if display == "index":
		return "%s · índice %.1f %%" % [recipe_name, Game.terraform_index()]
	if display != "":
		return "%s · %.1f %%" % [recipe_name, float(Game.get(display))]
	var energy := int(Game.MACHINES[kind]["energy"])
	if energy == 0:
		return "%s · creciendo" % recipe_name if _growth < 1.0 else recipe_name
	if energy > 0:
		if Game.MACHINES[kind].get("solar", false) and Game.is_night():
			return "%s · de noche no da energía" % recipe_name
		return "%s · da %d de energía" % [recipe_name, energy]
	if Game.energy_ratio() <= 0.0:
		return "%s · sin energía" % recipe_name
	if kind == "cargador":
		return "%s · aparca el róver al lado para cargarlo" % recipe_name
	if kind == "insectos":
		return "%s · polinizan los bancales a menos de %d m" % [recipe_name, int(Game.POLLEN_RANGE)]
	return "%s · funcionando al %d %%" % [recipe_name, roundi(Game.energy_ratio() * 100.0)]
