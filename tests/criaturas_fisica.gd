extends SceneTree

var comprobaciones: int = 0
var fallos: int = 0


func _initialize() -> void:
	_ejecutar.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func _ejecutar() -> void:
	var mundo := load("res://Mapa/main.tscn").instantiate() as Node3D
	root.add_child(mundo)
	current_scene = mundo
	var jugador = mundo.get_node("Player")
	var venado = mundo.get_node("Venado")
	var triceratops = mundo.get_node("Triceratops")
	var rex = mundo.get_node("Rex")
	jugador.set_physics_process(false)
	mundo.get_node("Arana").set_physics_process(false)
	jugador.global_position = Vector3(400, 0, 400)
	await create_timer(4.0).timeout

	for criatura in [venado, triceratops, rex]:
		comprobar(criatura.is_on_floor() and absf(criatura.global_position.y) < 0.25, "%s debe caminar apoyado en el suelo." % criatura.name)
		comprobar(criatura.animador.is_playing(), "%s debe continuar animado tras varios segundos." % criatura.name)
		comprobar(criatura.get_node_or_null("ColisionSuelo") != null, "%s necesita un apoyo físico a la altura de las patas." % criatura.name)
		var mapa: RID = criatura.agente_navegacion.get_navigation_map()
		var navegable := NavigationServer3D.map_get_closest_point(mapa, criatura.punto_origen)
		comprobar(criatura.punto_origen.distance_to(navegable) < 1.0, "%s debe aparecer dentro de la navegación." % criatura.name)
	for nombre in ["Armature|Triceratops_Idle", "Armature|Triceratops_Walk", "Armature|Triceratops_Run"]:
		comprobar(triceratops.animador.get_animation(nombre).loop_mode == Animation.LOOP_LINEAR, "%s debe repetirse mientras corresponda." % nombre)

	var distancia_anterior := 2.0
	jugador.global_position = venado.global_position + Vector3(distancia_anterior, 0, 0)
	jugador.velocity = Vector3(4, 0, 0)
	jugador._emitir_ruido_movimiento(false)
	jugador.velocity = Vector3.ZERO
	comprobar(venado.get("_amenaza") == jugador, "El venado debe reaccionar al ruido del jugador.")
	await create_timer(1.5).timeout
	comprobar(venado.global_position.distance_to(jugador.global_position) > distancia_anterior + 2.0, "El venado debe alejarse físicamente del ruido.")
	comprobar(venado.animador.is_playing(), "La animación de huida del venado debe mantenerse activa.")

	comprobar(triceratops.objetivo == null, "El Triceratops debe ignorar al jugador que no lo atacó.")
	jugador.global_position = triceratops.global_position + Vector3(12, 0, 0)
	triceratops.recibir_danio_desde(1.0, jugador)
	comprobar(triceratops.objetivo == jugador, "El Triceratops debe defenderse tras recibir daño.")
	await create_timer(5.0).timeout
	comprobar(jugador.estadisticas.vida_actual < jugador.estadisticas.vida_maxima, "El Triceratops debe alcanzar y dañar al jugador.")
	comprobar(triceratops.is_on_floor() and absf(triceratops.global_position.y) < 0.1, "El Triceratops debe mantenerse sobre el suelo durante la persecución.")

	triceratops.set_physics_process(false)
	triceratops.objetivo = null
	jugador.global_position = Vector3(400, 0, 400)
	venado.set_physics_process(false)
	venado.global_position = rex.global_position + Vector3(23, 0, 0)
	var vida_venado: float = venado.vida_actual
	await create_timer(7.0).timeout
	comprobar(venado.vida_actual < vida_venado, "El Rex debe alcanzar y atacar a una presa pasiva.")
	comprobar(rex.is_on_floor() and absf(rex.global_position.y) < 0.25, "El Rex debe mantenerse sobre el suelo durante la caza.")
	venado.global_position = Vector3(400, 0, 400)
	triceratops.global_position = rex.global_position + Vector3(20, 0, 0)
	triceratops.punto_origen = triceratops.global_position
	var vida_triceratops: float = triceratops.vida_actual
	await create_timer(5.0).timeout
	comprobar(triceratops.vida_actual < vida_triceratops, "El Rex debe cazar también al herbívoro neutral.")
	comprobar(triceratops.objetivo == rex, "El Triceratops atacado por el Rex debe defenderse de él.")
	triceratops.set_physics_process(true)
	await create_timer(1.0).timeout
	comprobar(triceratops.is_on_floor() and absf(triceratops.global_position.y) < 0.2, "El Triceratops debe mantenerse sobre el suelo al responder al Rex.")

	mundo.queue_free()
	await process_frame
	print("Física de criaturas: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)
