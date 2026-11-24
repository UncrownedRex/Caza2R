extends SceneTree

var comprobaciones := 0
var fallos := 0
var mundo: Node3D
var jugador: CharacterBody3D
var audio: Node


func _initialize() -> void:
	probar.call_deferred()


func comprobar(condicion: bool, texto: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(texto)


func pasos(cantidad: int) -> void:
	for i in range(cantidad):
		await physics_frame
		await process_frame


func comprobar_audio() -> void:
	var musicas := 0
	var ambientes := 0
	for nodo in root.find_children("*", "AudioStreamPlayer", true, false):
		if nodo.playing and nodo.bus == &"Music":
			musicas += 1
		if nodo.playing and nodo.bus == &"Ambient":
			ambientes += 1
	comprobar(musicas <= 1 and ambientes == 1, "Como máximo una pista musical y exactamente un ambiente.")
	comprobar(audio.musica.max_polyphony == 1 and audio.ambiente.max_polyphony == 1, "Cada reproductor de fondo solo admite una voz.")


func probar() -> void:
	audio = root.get_node("AudioMundo")
	mundo = (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	var gestor: CreatureSpawnManager = mundo.get_node("SpawnCriaturas")
	comprobar(gestor.max_creatures == 60, "Objetivo de población reducido a 60.")
	comprobar(gestor.spawn_interval == 0.2 and gestor.spawn_time_budget_ms == 1.5, "Generación repartida con menor presupuesto por lote.")
	gestor.enabled = false
	root.add_child(mundo)
	current_scene = mundo
	jugador = mundo.get_node("Player")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	await pasos(100)
	comprobar_audio()
	var copia: Node = load("res://Sonidos/AudioMundo.gd").new()
	root.add_child(copia)
	await pasos(2)
	comprobar(not is_instance_valid(copia) and get_nodes_in_group("AudioMundo").size() == 1, "Se elimina un administrador de audio duplicado.")
	for i in range(16):
		jugador.global_position = Vector3(-160, 0.1, 340 if i % 2 == 0 else 300)
		audio.actualizar_zona(jugador)
		await pasos(2)
		comprobar_audio()
	jugador.global_position = Vector3(-160, 0.1, 300)
	audio.actualizar_zona(jugador)
	await create_timer(1.4).timeout
	comprobar(audio.PISTAS.has(audio._ruta_actual) and audio.musica.playing, "Transiciones rápidas terminan con una canción exterior.")
	comprobar_audio()
	comprobar(audio._efecto_ruta(&"prueba", audio.CASTILLO) == null and audio._efecto_ruta(&"prueba", audio.BOSQUE) == null, "SFX rechaza pistas musicales y ambiente.")
	for voz in audio._efectos:
		comprobar(not voz.playing, "No hay música escondida entre los efectos.")
	jugador.global_position = Vector3(400, 100, 400)
	var criatura := (load("res://Enemigos/Arana/Arana.tscn") as PackedScene).instantiate() as Enemigo
	criatura.position = Vector3(-160, 0.1, 300)
	mundo.add_child(criatura)
	criatura.set_physics_process(false)
	await pasos(10)
	criatura._espera_deambulacion_restante = 1000
	var antes := criatura.consultas_percepcion
	for i in range(120):
		criatura._physics_process(1.0 / 60.0)
	comprobar(criatura.consultas_percepcion - antes <= 20 and criatura.consultas_percepcion - antes >= 15, "Percepción de 120 pasos de física requiere unas 17 consultas, no 120.")
	var nav := criatura.agente_navegacion
	var limite := Time.get_ticks_msec() + 15000
	while NavigationServer3D.map_get_iteration_id(nav.get_navigation_map()) < 2 and Time.get_ticks_msec() < limite:
		await pasos(6)
	var destino := criatura.global_position + Vector3(4, 0, 0)
	criatura._ruta_valida = false
	antes = criatura.actualizaciones_ruta
	for i in range(120):
		criatura._mover_hacia(destino, 1.0 / 60.0)
	comprobar(criatura.actualizaciones_ruta - antes == 1, "Un destino fijo conserva su ruta en 120 pasos.")
	antes = criatura.actualizaciones_ruta
	for i in range(120):
		criatura._mover_hacia(destino + Vector3(i * 0.02, 0, 0), 1.0 / 60.0)
	comprobar(criatura.actualizaciones_ruta - antes <= 8, "Un objetivo móvil no provoca búsquedas a 60 Hz.")
	antes = criatura.actualizaciones_ruta
	criatura._mover_hacia(destino + Vector3(10, 0, 0), 1.0 / 60.0)
	comprobar(criatura.actualizaciones_ruta == antes + 1, "Un destino nuevo lejano actualiza la ruta inmediatamente.")
	jugador.global_position = criatura.global_position + Vector3(0, 0, 4)
	antes = criatura.consultas_vision
	criatura._tiene_linea_de_vision(jugador)
	criatura._tiene_linea_de_vision(jugador)
	comprobar(criatura.consultas_vision == antes + 1, "La misma visión no repite el rayo dentro de un paso físico.")
	jugador.global_position.x += 0.2
	criatura._tiene_linea_de_vision(jugador)
	comprobar(criatura.consultas_vision == antes + 2, "Mover el objetivo invalida la visión cacheada.")
	gestor.activation_manager.registrar(criatura)
	var geometria := criatura.find_children("*", "GeometryInstance3D", true, false)
	comprobar(not geometria.is_empty(), "Criatura con geometría real para comprobar culling.")
	for malla in geometria:
		comprobar(malla.visibility_range_end > 0 and malla.visibility_range_end <= 180, "Geometría distante limitada por el renderizador.")
	for malla in criatura.barra_vida.get_children():
		if malla is GeometryInstance3D:
			comprobar(malla.visibility_range_end == 45 and malla.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Barras lejanas sin dibujo ni sombras.")
	comprobar(criatura.collision_layer != 0 and criatura.visible, "Optimización visual conserva cuerpo y visibilidad del nodo.")
	var otra := (load("res://Enemigos/Arana/Arana.tscn") as PackedScene).instantiate() as Enemigo
	otra.position = Vector3(100, 0.1, 100)
	mundo.add_child(otra)
	otra.set_physics_process(false)
	var animacion := criatura.animacion_caminar
	var bucle_anterior := otra.animador.get_animation(animacion).loop_mode
	criatura._configurar_bucle(animacion, Animation.LOOP_NONE)
	comprobar(otra.animador.get_animation(animacion).loop_mode == bucle_anterior, "Modificar un clip de una criatura no cambia el de otra.")
	comprobar(criatura.animador.get_animation(animacion) != otra.animador.get_animation(animacion), "Los clips configurados conservan aislamiento por ejemplar.")
	mundo.free()
	await pasos(2)
	print("Optimización: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)
