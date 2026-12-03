extends SceneTree

const POBLACION_OBJETIVO: int = 60

class Contador extends Node:
	var ticks: int = 0
	func _physics_process(_delta: float) -> void:
		ticks += 1

var comprobaciones: int = 0
var fallos: int = 0
var mundo: Node3D
var gestor: CreatureSpawnManager
var activacion: CreatureActivationManager
var terreno: Terrain3D
var jugador: Node3D
var regiones: Dictionary = {}
var generadas: int = 0

func _initialize() -> void:
	_ejecutar.call_deferred()

func comprobar(valor: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not valor:
		fallos += 1
		push_error(descripcion)

func pasos(cantidad: int) -> void:
	for i in range(cantidad):
		await physics_frame
		if gestor.cantidad_actual() > gestor.max_creatures:
			comprobar(false, "La población supera el máximo.")

func esperar_poblacion(cantidad: int) -> void:
	# Diez veces el mínimo de generación; escalar con su intervalo configurable.
	# Con 60 y 0.2 s se conserva el margen de búsquedas del antiguo 120 / 0.1 s.
	var plazo := maxi(2400, ceili(cantidad * gestor.spawn_interval * Engine.physics_ticks_per_second * 10.0))
	for i in range(plazo):
		if gestor.cantidad_actual() == cantidad:
			return
		await pasos(1)
	comprobar(false, "Población incompleta: %s/%s, fallos de búsqueda=%s." % [gestor.cantidad_actual(), cantidad, gestor.failed_spawn_batches])

func _ejecutar() -> void:
	mundo = (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	gestor = mundo.get_node("SpawnCriaturas")
	activacion = gestor.get_node("CreatureActivationManager")
	comprobar(gestor.max_creatures == POBLACION_OBJETIVO and gestor.respawn_delay == 2.0, "Objetivo y respawn iniciales.")
	comprobar(activacion.activation_distance == 100.0 and activacion.deactivation_distance == 110.0 and activacion.activation_check_interval == 0.5, "Histéresis e intervalo iniciales.")
	comprobar(gestor.species.size() == 14, "Catálogo de catorce especies.")
	for nombre in ["Rex", "Triceratops", "Arana", "Venado"]:
		comprobar(mundo.get_node_or_null(nombre) == null, "Main ya no depende de la instancia manual " + nombre)
	# Congelar al nacer durante la prueba de colocación evita combates aleatorios.
	activacion.activation_distance = 0.0
	activacion.deactivation_distance = 0.0
	gestor.random_seed = 20261114
	gestor.criatura_generada.connect(_al_generar)
	root.add_child(mundo)
	current_scene = mundo
	terreno = gestor.terrain
	jugador = gestor.player
	jugador.set_physics_process(false)
	probar_probabilidades()
	await esperar_poblacion(POBLACION_OBJETIVO)
	if gestor.cantidad_actual() != POBLACION_OBJETIVO:
		print("Cupos tras agotar la espera: ", gestor.estado_poblacion())
		mundo.free()
		quit(1)
		return
	comprobar(gestor.cantidad_actual() == POBLACION_OBJETIVO and activacion.cantidad_registrada() == POBLACION_OBJETIVO, "Población objetivo registrada, incluidas las congeladas.")
	print("POBLACION inicial=", gestor.cantidad_actual(), " regiones=", regiones.size(), " lotes fallidos=", gestor.failed_spawn_batches)
	comprobar(regiones.size() >= 8, "Distribución en al menos ocho regiones reales.")
	var ocupadas := 0
	for cantidad in gestor._ocupacion:
		if cantidad > 0: ocupadas += 1
	comprobar(ocupadas >= 25, "La población se reparte en al menos 25 zonas.")
	for especie in gestor.species:
		var posicion := {}
		for intento in range(240):
			posicion = gestor.buscar_posicion(especie, gestor.obtener_perfil(especie))
			if not posicion.is_empty(): break
			await pasos(10)
		comprobar(not posicion.is_empty(), "La especie registrada tiene una ubicación válida: " + str(especie.id_especie))
	var fotos: Array[Transform3D] = []
	for criatura in gestor.criaturas_registradas():
		comprobar(criatura.congelada_por_distancia, "Criatura lejana congelada desde su registro.")
		fotos.append(criatura.global_transform)
	await pasos(60)
	var indice := 0
	for criatura in gestor.criaturas_registradas():
		comprobar(criatura.global_transform == fotos[indice], "Transformación exacta conservada durante la congelación.")
		indice += 1
	gestor.enabled = false
	activacion.get_node("ComprobarDistancias").stop()
	activacion.activation_distance = 100.0
	activacion.deactivation_distance = 110.0
	await probar_activacion()
	comprobar(gestor.estado_poblacion().temporales == 18 and gestor.estado_poblacion().persistentes == 42, "Cupos independientes.")
	await probar_respawn()
	await probar_reintentos()
	comprobar(gestor.cantidad_actual() == POBLACION_OBJETIVO, "Población final completa.")
	var fijas := []
	for criatura in gestor.criaturas_registradas():
		if not gestor._temporales.has(criatura.get_instance_id()):
			fijas.append(criatura.get_instance_id())
	var antiguos := gestor._temporales.keys()
	jugador.position = Vector3(0, terreno.data.get_height(Vector3.ZERO), 0)
	jugador._sincronizar_soporte_camara()
	jugador.camera_3d.look_at(jugador.position + Vector3(0, 1, -20))
	gestor.enabled = true
	await pasos(1800)
	await esperar_poblacion(60)
	verificar_redistribucion(fijas, antiguos)
	mundo.free()
	await process_frame
	print("Spawn y activación: %s comprobaciones, %s fallos; %s generaciones válidas." % [comprobaciones, fallos, generadas])
	quit(0 if fallos == 0 else 1)

func probar_probabilidades() -> void:
	var cantidades := [0, 0, 0]
	var vistas := {}
	for i in range(30000):
		var especie := gestor.seleccionar_especie()
		cantidades[especie.tamano] += 1
		vistas[especie.id_especie] = true
	for i in range(3):
		comprobar(absf(float(cantidades[i]) / 30000.0 - [0.5, 0.3, 0.2][i]) < 0.02, "Peso del tamaño %s respeta su probabilidad." % i)
	comprobar(vistas.size() == 14, "Todas las especies participan en el sorteo.")
	gestor.small_spawn_weight = 0.0
	gestor.medium_spawn_weight = 0.0
	gestor.large_spawn_weight = 0.0
	comprobar(gestor.seleccionar_especie() == null, "Pesos nulos no generan una selección inválida.")
	gestor.small_spawn_weight = 50.0
	gestor.medium_spawn_weight = 30.0
	gestor.large_spawn_weight = 20.0
	var especie := gestor.species[0]
	especie.spawn_enabled = false
	var elegida_deshabilitada := false
	for i in range(1000):
		if gestor.seleccionar_especie() == especie: elegida_deshabilitada = true
	comprobar(not elegida_deshabilitada, "Una especie deshabilitada no se selecciona.")
	especie.spawn_enabled = true
	gestor.rng.seed = gestor.random_seed

func _al_generar(criatura: Enemigo, especie: EspecieCriatura) -> void:
	generadas += 1
	var perfil := gestor.obtener_perfil(especie)
	var suelo := gestor.terrain.data.get_height(criatura.global_position)
	comprobar(is_finite(suelo), "Generación dentro del terreno real: " + criatura.name)
	if perfil.vuelo > 0.0:
		comprobar(absf(criatura.global_position.y - suelo - perfil.vuelo) < 0.01, "Altura inicial del volador correcta.")
	else:
		# La huella puede estar desplazada del origen (por ejemplo, las patas
		# del Rex): medir allí evita falsos fallos en pendientes.
		var centro_apoyo: Vector3 = criatura.global_position + criatura.global_basis.orthonormalized() * perfil.apoyo.get_center()
		var suelo_apoyo := gestor.terrain.data.get_height(centro_apoyo)
		comprobar(criatura.global_position.y + float(perfil.apoyo.position.y) >= suelo_apoyo - 0.05, "Criatura terrestre sin enterrar en su apoyo real.")
	regiones[gestor.terrain.data.get_region_location(criatura.global_position)] = true
	var raiz := Transform3D(criatura.global_basis.orthonormalized(), criatura.global_position)
	var espacio_libre := true
	for forma in perfil.formas:
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = raiz * forma.transform
		consulta.exclude = [criatura.get_rid()]
		consulta.collision_mask = gestor.spawn_collision_mask
		if not criatura.get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty(): espacio_libre = false
	comprobar(espacio_libre, "Espacio físico libre para todas las formas: " + criatura.name)
	var distancia := Vector2(criatura.global_position.x - gestor.player.global_position.x, criatura.global_position.z - gestor.player.global_position.z).length()
	if gestor._temporales.has(criatura.get_instance_id()):
		comprobar(distancia >= gestor.radio_minimo_temporal and distancia <= gestor.radio_maximo_temporal, "La criatura temporal nace en el anillo cercano.")
		var camara := get_root().get_camera_3d()
		var margen := (perfil.limites as AABB).size.length()
		var punto := criatura.global_position
		comprobar(gestor._fuera_de_vista(camara, punto, margen) or gestor._oculta_por_terreno(camara, punto, margen), "Una aparición cercana queda fuera de cámara u oculta por el terreno.")
	else:
		comprobar(distancia >= gestor.min_player_distance, "Distancia mínima de la criatura persistente respecto al jugador.")
	var separado := true
	var separacion := gestor.separacion_temporal if gestor._temporales.has(criatura.get_instance_id()) else gestor.min_creature_distance
	for otra in gestor.criaturas_registradas():
		if otra != criatura and Vector2(otra.global_position.x - criatura.global_position.x, otra.global_position.z - criatura.global_position.z).length() < separacion - 0.01: separado = false
	comprobar(separado, "Distancia mínima entre criaturas.")

func probar_activacion() -> void:
	var referencia := Node3D.new()
	mundo.add_child(referencia)
	var administrador := CreatureActivationManager.new()
	administrador.player = referencia
	mundo.add_child(administrador)
	administrador.get_node("ComprobarDistancias").stop()
	for ruta in ["res://Dinosaurios/Carnivoros/Rex/Rex.tscn", "res://Enemigos/Avispa/Avispa.tscn"]:
		var criatura := (load(ruta) as PackedScene).instantiate() as Enemigo
		mundo.add_child(criatura)
		criatura.position = Vector3(-160, terreno.data.get_height(Vector3(-160, 0, 300)) + criatura.altura_generacion() + 0.05, 300)
		criatura.punto_origen = criatura.position
		criatura.vida_actual = criatura.vida_maxima * 0.4
		criatura.estado = Enemigo.Estado.PERSIGUIENDO
		criatura.objetivo = referencia
		criatura.velocity = Vector3(2, -1, 0)
		var contador := Contador.new()
		contador.process_mode = Node.PROCESS_MODE_ALWAYS
		criatura.add_child(contador)
		var temporizador := Timer.new()
		temporizador.wait_time = 10.0
		temporizador.process_mode = Node.PROCESS_MODE_ALWAYS
		criatura.add_child(temporizador)
		temporizador.start()
		referencia.position = criatura.position + Vector3(111, 500, 0)
		administrador.registrar(criatura)
		var transformacion := criatura.global_transform
		var animacion := criatura.animador.current_animation_position
		var tiempo := temporizador.time_left
		var capa := criatura.collision_layer
		var mascara := criatura.collision_mask
		var mapa := criatura.agente_navegacion.get_navigation_map()
		comprobar(criatura.congelada_por_distancia and not criatura.can_process(), "Fuera de 110 m se suspende el árbol.")
		comprobar(not criatura.animador.is_playing() and not criatura.animador.active, "Animación realmente suspendida.")
		await pasos(45)
		comprobar(criatura.global_transform == transformacion and criatura.velocity == Vector3(2, -1, 0), "Posición, rotación y velocidad conservadas sin movimiento.")
		comprobar(criatura.vida_actual == criatura.vida_maxima * 0.4 and criatura.estado == Enemigo.Estado.PERSIGUIENDO and criatura.objetivo == referencia, "Vida, estado y objetivo conservados.")
		comprobar(contador.ticks == 0 and is_equal_approx(temporizador.time_left, tiempo), "Procesos ALWAYS y temporizadores hijos suspendidos.")
		comprobar(is_equal_approx(criatura.animador.current_animation_position, animacion), "El clip no avanza.")
		var forma := criatura.get_node("CollisionShape3D") as CollisionShape3D
		var esfera := SphereShape3D.new()
		esfera.radius = 0.1
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = esfera
		consulta.transform.origin = forma.global_position
		var impactos := criatura.get_world_3d().direct_space_state.intersect_shape(consulta)
		comprobar(impactos.any(func(impacto: Dictionary) -> bool: return impacto.collider == criatura), "El cuerpo congelado sigue en la física.")
		referencia.position = criatura.position + Vector3(105, 0, 0)
		administrador.comprobar_actividad()
		comprobar(criatura.congelada_por_distancia, "A 105 m la congelada sigue congelada.")
		referencia.position = criatura.position + Vector3(100, 500, 0)
		administrador.comprobar_actividad()
		comprobar(not criatura.congelada_por_distancia and criatura.can_process() and criatura.animador.active, "A 100 m se reactiva ignorando Y.")
		comprobar(criatura.global_transform == transformacion and criatura.vida_actual == criatura.vida_maxima * 0.4, "Reactivar no teletransporta ni cura.")
		comprobar(criatura.collision_layer == capa and criatura.collision_mask == mascara and criatura.agente_navegacion.get_navigation_map() == mapa, "Filtros y navegación especial conservados.")
		referencia.position = criatura.position + Vector3(105, 0, 0)
		administrador.comprobar_actividad()
		comprobar(not criatura.congelada_por_distancia, "A 105 m la activa sigue activa.")
		criatura._iniciar_ataque()
		referencia.position = criatura.position + Vector3(111, 0, 0)
		administrador.comprobar_actividad()
		var proyectiles := get_nodes_in_group("ProyectilesEnemigos").size()
		criatura._actualizar_ataque(100.0)
		criatura._aplicar_ataque()
		comprobar(get_nodes_in_group("ProyectilesEnemigos").size() == proyectiles, "No dispara estando congelada.")
		referencia.position = criatura.position + Vector3(100, 0, 0)
		administrador.comprobar_actividad()
		comprobar(not criatura._ataque_en_curso and criatura._espera_ataque_restante >= criatura.espera_ataque, "Se cancela el impacto pendiente al reactivar.")
		await pasos(2)
		comprobar(contador.ticks > 0 and temporizador.time_left < tiempo, "Procesos y temporizadores se recuperan.")
		if criatura.altura_generacion() > 0.0: comprobar(absf(criatura.position.y - terreno.data.get_height(criatura.position) - 3.0) < 0.5, "Avispa conserva su altura al reactivar.")
		referencia.position = criatura.position + Vector3(111, 0, 0)
		administrador.comprobar_actividad()
		referencia.position = criatura.position + Vector3(100, 0, 0)
		var verificaciones := administrador.comprobaciones_distancia
		administrador.get_node("ComprobarDistancias").start(0.5)
		await pasos(10)
		comprobar(criatura.congelada_por_distancia and administrador.comprobaciones_distancia == verificaciones, "No hay sondeo individual por fotograma antes del intervalo.")
		await pasos(25)
		comprobar(not criatura.congelada_por_distancia and administrador.comprobaciones_distancia == verificaciones + 1, "El temporizador central reactiva automáticamente al cumplir el intervalo.")
		administrador.get_node("ComprobarDistancias").stop()
		if criatura.atraviesa_obstaculos_ambientales:
			await probar_paso_gigante(criatura)
		criatura.free()
	var pasivo := (load("res://Animales/Venado/Venado.tscn") as PackedScene).instantiate() as Enemigo
	mundo.add_child(pasivo)
	pasivo.position = Vector3(-160, 0.05, 300)
	referencia.position = pasivo.position + Vector3(111, 0, 0)
	administrador.registrar(pasivo)
	var ruido := root.get_node("SistemaRuido")
	var escucha := Callable(pasivo, "_al_escuchar_ruido")
	comprobar(not ruido.ruido_emitido.is_connected(escucha), "El pasivo congelado deja de recibir callbacks globales de ruido.")
	ruido.emitir(referencia, 1000.0)
	comprobar(pasivo.get("_amenaza") == null, "El ruido no altera el estado del animal congelado.")
	referencia.position = pasivo.position + Vector3(100, 0, 0)
	administrador.comprobar_actividad()
	comprobar(ruido.ruido_emitido.is_connected(escucha), "El animal vuelve a escuchar al reactivarse.")
	ruido.emitir(referencia, 1000.0)
	comprobar(pasivo.get("_amenaza") == referencia, "El animal reactivado vuelve a reaccionar al ruido.")
	pasivo.free()
	administrador.free()
	referencia.free()

func probar_paso_gigante(criatura: Enemigo) -> void:
	var generador: Terrain3DInstanceColliders = mundo.get_node("Mapa/ColisionesVegetacion")
	var plantillas := generador.extract_collider_shapes()
	var cuerpo := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(cuerpo, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(cuerpo, 1)
	PhysicsServer3D.body_set_state(cuerpo, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, Vector3(2200, 1000, 0)))
	for plantilla in plantillas[0]:
		PhysicsServer3D.body_add_shape(cuerpo, plantilla.shape.get_rid(), plantilla.transform)
	PhysicsServer3D.body_set_space(cuerpo, mundo.get_world_3d().space)
	generador.bodies.append(cuerpo)
	generador.configurar_excepciones(criatura, true)
	var eje: Vector3 = plantillas[0][0].transform.origin
	criatura.set_physics_process(false)
	criatura.position = Vector3(2200 + eje.x, 1000.1, eje.z - 45)
	criatura.establecer_actividad(false)
	await pasos(2)
	criatura.establecer_actividad(true)
	comprobar(criatura.move_and_collide(Vector3(0, 0, 90), true) == null, "El gigante conserva físicamente el paso ambiental tras congelarse y reactivarse.")
	criatura.atraviesa_obstaculos_ambientales = false
	comprobar(criatura.move_and_collide(Vector3(0, 0, 90), true) != null, "La misma forma sigue activa al deshabilitar el paso especial.")
	criatura.atraviesa_obstaculos_ambientales = true
	PhysicsServer3D.body_remove_collision_exception(criatura.get_rid(), cuerpo)
	generador.bodies.erase(cuerpo)
	PhysicsServer3D.free_rid(cuerpo)

func contar_botin() -> int:
	var cantidad := 0
	for nodo in mundo.get_children():
		if nodo is RecursoMundo: cantidad += 1
	return cantidad

func probar_respawn() -> void:
	var anteriores := gestor.criaturas_registradas()
	var botin_antes := contar_botin()
	var esperado := 0
	gestor.enabled = true
	var generaciones_antes := gestor.generated_count
	for i in range(2):
		var criatura := anteriores[i]
		criatura.duracion_cadaver = 0.6
		esperado += criatura.tabla_botin.cantidad_total
		criatura.recibir_danio(criatura.vida_maxima)
		criatura.recibir_danio(criatura.vida_maxima)
		comprobar(criatura.estado == Enemigo.Estado.MUERTO and not criatura.congelada_por_distancia and criatura.animador.active, "Muerte lejana descongela el flujo de cadáver.")
		comprobar(criatura.animador.current_animation == criatura.animacion_morir, "Animación de muerte original.")
	comprobar(contar_botin() - botin_antes == esperado, "Botín único por cada muerte simultánea.")
	comprobar(gestor.cantidad_actual() == POBLACION_OBJETIVO, "Los cadáveres siguen contando.")
	await pasos(20)
	comprobar(gestor.generated_count == generaciones_antes and gestor.cantidad_actual() == POBLACION_OBJETIVO, "No reemplazar mientras existe el cadáver.")
	await pasos(25)
	comprobar(gestor.cantidad_actual() == POBLACION_OBJETIVO - 2, "Solo se liberan las dos plazas cuyos cuerpos desaparecen.")
	await pasos(70)
	comprobar(gestor.generated_count == generaciones_antes, "Dos segundos de retraso después de desaparecer.")
	await esperar_poblacion(POBLACION_OBJETIVO)
	comprobar(gestor.generated_count == generaciones_antes + 2, "Un reemplazo por desaparición.")
	await pasos(20)
	comprobar(gestor.generated_count == generaciones_antes + 2, "No se duplican respawns posteriores.")

func probar_reintentos() -> void:
	var criatura := gestor.criaturas_registradas()[0]
	gestor.min_player_distance = 5000.0
	var radio_temporal_anterior := gestor.radio_minimo_temporal
	gestor.radio_minimo_temporal = gestor.radio_maximo_temporal
	gestor.max_spawn_attempts = 2
	var fallos_antes := gestor.failed_spawn_batches
	criatura.free()
	await pasos(170)
	comprobar(gestor.cantidad_actual() == POBLACION_OBJETIVO - 1 and gestor.failed_spawn_batches > fallos_antes, "Intentos limitados y plaza pendiente si no hay ubicación.")
	gestor.min_player_distance = 40.0
	gestor.radio_minimo_temporal = radio_temporal_anterior
	gestor.max_spawn_attempts = 32
	await esperar_poblacion(POBLACION_OBJETIVO)
	comprobar(gestor.cantidad_actual() == POBLACION_OBJETIVO, "La generación fallida se reintenta posteriormente.")

func verificar_redistribucion(fijas: Array, anteriores: Array) -> void:
	for id in fijas:
		comprobar(gestor._registro.has(id), "El desplazamiento conserva la criatura persistente.")
	comprobar(anteriores.any(func(id): return not gestor._temporales.has(id)), "Redistribución de temporales fuera de vista.")
