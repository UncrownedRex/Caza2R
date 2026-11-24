extends SceneTree

var mundo: Node3D
var jugador: CharacterBody3D
var gestor: CreatureSpawnManager
var inicio: int
var arranque: Array[float] = []


func _initialize() -> void:
	medir.call_deferred()


func argumento(nombre: String, defecto: String) -> String:
	for valor in OS.get_cmdline_user_args():
		if valor.begins_with(nombre + "="):
			return valor.substr(nombre.length() + 1)
	return defecto


func estadistica(datos: Array[float]) -> Dictionary:
	if datos.is_empty():
		return {}
	var ordenados := datos.duplicate()
	ordenados.sort()
	var total := 0.0
	var tirones := 0
	for valor in datos:
		total += valor
		if valor > 50:
			tirones += 1
	return {"media_ms": total / datos.size(), "p95_ms": ordenados[mini(int(datos.size() * 0.95), datos.size() - 1)], "max_ms": ordenados[-1], "fotogramas_mayores_50ms": tirones}


func medir() -> void:
	seed(20261121)
	Engine.max_fps = 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	root.title = "Caza2R — medición automática; la ventana se cierra sola"
	inicio = Time.get_ticks_usec()
	mundo = (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	gestor = mundo.get_node("SpawnCriaturas")
	gestor.max_creatures = int(argumento("--poblacion", str(gestor.max_creatures)))
	gestor.random_seed = 20261121
	root.add_child(mundo)
	current_scene = mundo
	jugador = mundo.get_node("Player")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	jugador.set_process_input(false)
	jugador.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var anterior := Time.get_ticks_usec()
	var limite := anterior + 120000000
	while gestor.cantidad_actual() < gestor.max_creatures and Time.get_ticks_usec() < limite:
		await process_frame
		var ahora := Time.get_ticks_usec()
		arranque.append(float(ahora - anterior) / 1000.0)
		anterior = ahora
	var segundos_llenado := float(Time.get_ticks_usec() - inicio) / 1000000.0
	gestor.enabled = false
	var muestras: Array[Dictionary] = []
	for vista in [Vector3(-160, 0, 340), Vector3(-160, 0, 300), Vector3(0, 0, 0)]:
		vista.y = gestor.terrain.data.get_height(vista) + 0.1
		jugador.global_position = vista
		jugador.camera_3d.global_position = vista + Vector3(0, 2, 0)
		jugador.camera_3d.look_at(vista + Vector3(0, 1.7, -20))
		gestor.activation_manager.comprobar_actividad()
		for i in range(150):
			await process_frame
		var fotogramas: Array[float] = []
		var fisica: Array[float] = []
		var proceso: Array[float] = []
		anterior = Time.get_ticks_usec()
		for i in range(300):
			await process_frame
			var ahora := Time.get_ticks_usec()
			fotogramas.append(float(ahora - anterior) / 1000.0)
			fisica.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			proceso.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			anterior = ahora
		var activas := 0
		for criatura in gestor.criaturas_registradas():
			if not criatura.congelada_por_distancia:
				activas += 1
		muestras.append({"posicion": str(vista), "fotograma": estadistica(fotogramas), "fisica": estadistica(fisica), "proceso": estadistica(proceso), "activas": activas, "draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "primitivas": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
	# Recorrido de cámara continuo: incluye cambios de terreno, visibilidad y
	# activación de criaturas. No acredita un recorrido físico/manual del jugador.
	var recorrido: Array[float] = []
	var origen := Vector3(-160, 0, 340)
	var destino := Vector3(-100, 0, 240)
	var comienzo_recorrido := Time.get_ticks_usec()
	anterior = comienzo_recorrido
	while Time.get_ticks_usec() - comienzo_recorrido < 20000000:
		var progreso := clampf(float(Time.get_ticks_usec() - comienzo_recorrido) / 20000000.0, 0, 1)
		var punto := origen.lerp(destino, progreso)
		punto.y = gestor.terrain.data.get_height(punto) + 0.1
		jugador.global_position = punto
		jugador.camera_3d.global_position = punto + Vector3.UP * 2
		jugador.camera_3d.look_at(punto + Vector3(6, 1.7, -10))
		await process_frame
		var ahora := Time.get_ticks_usec()
		recorrido.append(float(ahora - anterior) / 1000.0)
		anterior = ahora
	var audio: Node = root.get_node("AudioMundo")
	var voces: Array[Dictionary] = []
	for nodo in root.find_children("*", "AudioStreamPlayer", true, false):
		if nodo.playing:
			voces.append({"nodo": str(nodo.get_path()), "bus": str(nodo.bus), "polifonia": nodo.max_polyphony})
	var informe := {"cpu": OS.get_processor_name(), "gpu": RenderingServer.get_video_adapter_name(), "render": RenderingServer.get_current_rendering_method(), "resolucion": str(root.size), "poblacion_objetivo": gestor.max_creatures, "poblacion": gestor.cantidad_actual(), "llenado_s": segundos_llenado, "arranque": estadistica(arranque), "vistas": muestras, "recorrido_20s": estadistica(recorrido), "audio_activo": voces, "musica": audio._ruta_actual, "memoria_mib": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0}
	informe["headless"] = DisplayServer.get_name() == "headless"
	informe["estado_poblacion"] = gestor.estado_poblacion()
	informe["nodos"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	informe["nodos_huerfanos"] = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	informe["balas_visuales"] = get_nodes_in_group("BalasVisuales").size()
	informe["proyectiles_enemigos"] = get_nodes_in_group("ProyectilesEnemigos").size()
	var ruta := argumento("--salida", "res://.godot/rendimiento.json")
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(informe, "\t"))
	archivo.close()
	print("RENDIMIENTO ", JSON.stringify(informe))
	mundo.free()
	await process_frame
	quit(0 if informe.poblacion == informe.poblacion_objetivo else 1)
