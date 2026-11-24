extends SceneTree

var comprobaciones: int = 0
var fallos: int = 0
var terreno: Terrain3D

func apoyado(criatura: CharacterBody3D) -> bool:
	return criatura.is_on_floor() and absf(criatura.position.y - terreno.data.get_height(criatura.position)) < 2.0

func colocar(criatura: CharacterBody3D, punto: Vector3) -> void:
	punto.y = terreno.data.get_height(punto) + 0.1
	criatura.position = punto
	criatura.velocity = Vector3.ZERO
	criatura.punto_origen = punto
	criatura._origen_apoyado = false


func colocar_presa_visible(cazador: Enemigo, presa: Enemigo, distancia: float) -> void:
	# Conservar la distancia del encuentro sin depender de que una dirección
	# arbitraria esté libre de árboles, edificios o desniveles del mapa actual.
	for direccion in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3(1, 0, 1).normalized(), Vector3(-1, 0, -1).normalized()]:
		colocar(presa, cazador.position + direccion * distancia)
		await physics_frame
		var mapa := cazador.agente_navegacion.get_navigation_map()
		var ruta := NavigationServer3D.map_get_path(mapa, cazador.position, presa.position, true, cazador.agente_navegacion.navigation_layers)
		if cazador._tiene_linea_de_vision(presa) and ruta.size() > 1 and ruta[-1].distance_to(presa.position) < 1.0:
			return
	comprobar(false, "Debe existir un encuentro visible y navegable a la distancia original de la prueba.")


func _initialize() -> void:
	seed(20261114)
	_ejecutar.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func _ejecutar() -> void:
	var mundo := preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	terreno = mundo.get_node("Mapa/Terrain3D")
	var jugador = mundo.get_node("Player")
	var venado = mundo.get_node("Venado")
	var triceratops = mundo.get_node("Triceratops")
	var rex = mundo.get_node("Rex")
	# Encuentros controlados sobre terreno real; no exigir una carrera recta
	# de cinco segundos entre árboles/rocas colocados por el propietario.
	colocar(venado,Vector3(-160,0,300))
	colocar(triceratops,Vector3(-160,0,330))
	jugador.set_physics_process(false)
	mundo.get_node("Arana").set_physics_process(false)
	jugador.global_position = Vector3(400, 0, 400)
	await create_timer(4.0, true, true).timeout

	for criatura in [venado, triceratops, rex]:
		comprobar(apoyado(criatura), "%s debe caminar apoyado sobre el relieve." % criatura.name)
		comprobar(criatura.animador.is_playing(), "%s debe continuar animado tras varios segundos." % criatura.name)
		comprobar(criatura.get_node_or_null("ColisionSuelo") != null, "%s necesita un apoyo físico a la altura de las patas." % criatura.name)
		var mapa: RID = criatura.agente_navegacion.get_navigation_map()
		var navegable := NavigationServer3D.map_get_closest_point(mapa, criatura.punto_origen)
		comprobar(criatura.punto_origen.distance_to(navegable) < 1.0, "%s debe aparecer dentro de la navegación." % criatura.name)
	for nombre in ["Armature|Triceratops_Idle", "Armature|Triceratops_Walk", "Armature|Triceratops_Run"]:
		comprobar(triceratops.animador.get_animation(nombre).loop_mode == Animation.LOOP_LINEAR, "%s debe repetirse mientras corresponda." % nombre)
	rex.set_physics_process(false)

	var distancia_anterior := 2.0
	jugador.global_position = venado.global_position + Vector3(distancia_anterior, 0, 0)
	jugador.velocity = Vector3(4, 0, 0)
	jugador._emitir_ruido_movimiento(false)
	jugador.velocity = Vector3.ZERO
	comprobar(venado.get("_amenaza") == jugador, "El venado debe reaccionar al ruido del jugador.")
	await create_timer(1.5, true, true).timeout
	comprobar(venado.global_position.distance_to(jugador.global_position) > distancia_anterior + 2.0, "El venado debe alejarse físicamente del ruido.")
	comprobar(venado.animador.is_playing(), "La animación de huida del venado debe mantenerse activa.")

	comprobar(triceratops.objetivo == null, "El Triceratops debe ignorar al jugador que no lo atacó.")
	# Restablecer un encuentro en campo abierto: la deambulación aleatoria
	# previa puede dejar al objetivo de prueba dentro de la muralla del pueblo.
	colocar(triceratops, Vector3(-160, 0, 300))
	jugador.global_position = triceratops.global_position + Vector3(12, 0, 0)
	jugador.position.y = terreno.data.get_height(jugador.position)
	triceratops.recibir_danio_desde(1.0, jugador)
	comprobar(triceratops.objetivo == jugador, "El Triceratops debe defenderse tras recibir daño.")
	await create_timer(5.0, true, true).timeout
	comprobar(jugador.estadisticas.vida_actual < jugador.estadisticas.vida_maxima, "El Triceratops debe alcanzar y dañar al jugador.")
	comprobar(apoyado(triceratops), "El Triceratops debe mantenerse sobre el relieve durante la persecución.")

	triceratops.set_physics_process(false)
	triceratops.objetivo = null
	triceratops.global_position = Vector3(400, 0, 400)
	jugador.global_position = Vector3(400, 0, 400)
	venado.set_physics_process(false)
	colocar(rex,Vector3(-160,0,300))
	rex.set_physics_process(true)
	await colocar_presa_visible(rex, venado, 23.0)
	var vida_venado: float = venado.vida_actual
	await create_timer(7.0, true, true).timeout
	if venado.vida_actual == vida_venado:
		print("CAZA PASIVA rex=", rex.position, " presa=", venado.position, " objetivo=", rex.objetivo, " estado=", rex.estado, " origen=", rex.punto_origen, " ruta=", rex.agente_navegacion.get_current_navigation_path(), " visible=", rex._tiene_linea_de_vision(venado))
	comprobar(venado.vida_actual < vida_venado, "El Rex debe alcanzar y atacar a una presa pasiva.")
	comprobar(apoyado(rex), "El Rex debe mantenerse sobre el relieve durante la caza.")
	venado.global_position = Vector3(400, 0, 400)
	await colocar_presa_visible(rex, triceratops, 20.0)
	var vida_triceratops: float = triceratops.vida_actual
	await create_timer(5.0, true, true).timeout
	comprobar(triceratops.vida_actual < vida_triceratops, "El Rex debe cazar también al herbívoro neutral.")
	if triceratops.vida_actual == vida_triceratops:
		print("CAZA NEUTRAL rex=", rex.position, " presa=", triceratops.position, " objetivo=", rex.objetivo, " estado=", rex.estado, " ruta=", rex.agente_navegacion.get_current_navigation_path(), " visible=", rex._tiene_linea_de_vision(triceratops))
	comprobar(triceratops.objetivo == rex, "El Triceratops atacado por el Rex debe defenderse de él.")
	triceratops.set_physics_process(true)
	await create_timer(1.0, true, true).timeout
	comprobar(apoyado(triceratops), "El Triceratops debe mantenerse sobre el relieve al responder al Rex.")

	mundo.queue_free()
	await process_frame
	print("Física de criaturas: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)
