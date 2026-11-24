class_name Enemigo
extends CharacterBody3D

const BARRA_VIDA_3D := preload("res://Enemigos/BarraVidaCriatura.gd")

## Base reutilizable para enemigos terrestres. Cada entidad configura sus
## animaciones y sus valores particulares en su escena o script derivado.
signal vida_cambiada(actual: float, maxima: float)
signal murio

enum Estado { INACTIVO, DEAMBULANDO, PERSIGUIENDO, ATACANDO, REGRESANDO, MUERTO }

@export_group("Rendimiento")
@export_range(0.02, 0.5, 0.01) var intervalo_percepcion: float = 0.12
@export_range(0.05, 1.0, 0.05) var intervalo_ruta: float = 0.25

@export_group("Vida")
@export_range(1.0, 100000.0, 1.0) var vida_maxima: float = 100.0
@export var posicion_barra_vida: Vector3 = Vector3(0.0, 2.0, 0.0)
@export var color_barra_vida: Color = Color(0.9, 0.15, 0.15, 1.0)

@export_group("Muerte y botín")
@export var tabla_botin: TablaBotin
@export_range(0.0, 60.0, 0.1) var duracion_cadaver: float = 10.0
@export_range(0.0, 20.0, 0.1) var radio_botin: float = 1.5
@export_range(0.1, 10.0, 0.1) var altura_botin: float = 0.8
@export_range(0.0, 10.0, 0.1) var impulso_botin: float = 1.6

@export_group("Percepcion")
@export_range(0.1, 100.0, 0.1) var distancia_vision: float = 12.0
@export_range(0.1, 100.0, 0.1) var distancia_oido: float = 7.0
@export_range(0.0, 100.0, 0.1) var velocidad_minima_escuchar: float = 0.1
@export_range(0.0, 30.0, 0.1) var memoria_persecucion: float = 2.0
@export_flags_3d_physics var mascara_vision: int = 1
@export_range(0.1, 20.0, 0.1) var altura_vision: float = 1.0

@export_group("Movimiento")
@export_range(0.0, 30.0, 0.1) var velocidad_caminar: float = 2.5
@export_range(10.0, 720.0, 5.0) var velocidad_giro_grados: float = 110.0
@export_range(0.1, 100.0, 0.1) var aceleracion_movimiento: float = 8.0
## Solo omite cuerpos de instancias pintadas; nunca terreno, edificios o criaturas.
@export var atraviesa_obstaculos_ambientales: bool = false:
	set(valor):
		atraviesa_obstaculos_ambientales = valor
		if is_node_ready():
			_configurar_paso_ambiental()

@export_group("Deambulación")
@export_range(0.1, 100.0, 0.1) var radio_deambulacion: float = 6.0
@export_range(0.1, 10.0, 0.1) var distancia_llegada: float = 0.6
@export_range(0.0, 30.0, 0.1) var espera_minima_deambulacion: float = 1.0
@export_range(0.0, 30.0, 0.1) var espera_maxima_deambulacion: float = 3.0
@export_range(0.1, 200.0, 0.5) var limite_persecucion: float = 18.0

@export_group("Ataque cuerpo a cuerpo")
@export_range(0.0, 10000.0, 1.0) var dano_ataque: float = 10.0
@export_range(0.1, 10.0, 0.1) var alcance_ataque: float = 1.8
@export_range(0.0, 10.0, 0.05) var espera_ataque: float = 1.0
@export_range(0.0, 1.0, 0.05) var fraccion_impacto_ataque: float = 0.5

@export_group("Animaciones")
@export var ruta_animador: NodePath
@export var animacion_quieto: StringName
@export var animacion_caminar: StringName
@export var animacion_correr: StringName
@export var animacion_atacar: StringName
@export var animacion_morir: StringName

@onready var animador: AnimationPlayer = get_node_or_null(ruta_animador) as AnimationPlayer
@onready var barra_vida: Node3D = get_node_or_null("BarraVida3D") as Node3D
@onready var agente_navegacion: NavigationAgent3D = get_node_or_null("NavigationAgent3D") as NavigationAgent3D

var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var vida_actual: float = 0.0
var estado: Estado = Estado.INACTIVO
var objetivo: Node3D = null
var punto_origen: Vector3
var _destino_deambulacion: Vector3
var _en_deambulacion: bool = false
var _espera_deambulacion_restante: float = 0.0
var _tiempo_ultimo_avistamiento: float = 0.0
var _espera_ataque_restante: float = 0.0
var _ataque_en_curso: bool = false
var _impacto_ataque_aplicado: bool = false
var _tiempo_ataque: float = 0.0
var _duracion_ataque: float = 0.0
var _animacion_actual: StringName
var _tiempo_cadaver: float = 0.0
var _botin_generado: bool = false
var _origen_apoyado: bool = false
var _regresando: bool = false
var congelada_por_distancia: bool = false
var _procesos_suspendidos: Array[Dictionary] = []
var consultas_percepcion: int = 0
var consultas_vision: int = 0
var actualizaciones_ruta: int = 0
var _espera_percepcion: float = 0.0
var _delta_percepcion: float = 0.0
var _percepcion_escalonada: bool = false
var _espera_ruta: float = 0.0
var _ruta_valida: bool = false
var _vision_frame: int = -1
var _vision_objetivo: int = 0
var _vision_origen: Vector3
var _vision_destino: Vector3
var _vision_resultado: bool = false
var _clips_locales: Dictionary[StringName, bool] = {}


func _ready() -> void:
	_configurar_paso_ambiental()
	_preparar_animaciones()
	if agente_navegacion != null:
		# El terreno completo supera el límite predeterminado de búsqueda (4096).
		agente_navegacion.path_search_max_polygons = 65536
	vida_actual = vida_maxima
	punto_origen = global_position
	_preparar_barra_vida()
	_reproducir_animacion(animacion_quieto)


func _physics_process(delta: float) -> void:
	if estado == Estado.MUERTO:
		_tiempo_cadaver -= delta
		if _tiempo_cadaver <= 0.0:
			queue_free()
		return
	if congelada_por_distancia:
		return
	_actualizar_altura(delta)

	_espera_ataque_restante = maxf(_espera_ataque_restante - delta, 0.0)
	_delta_percepcion += delta
	_espera_percepcion -= delta
	if _espera_percepcion <= 0.0:
		consultas_percepcion += 1
		_actualizar_objetivo(_delta_percepcion)
		_delta_percepcion = 0.0
		_espera_percepcion = intervalo_percepcion
		if not _percepcion_escalonada:
			# Distribuir las consultas tras la primera reacción inmediata.
			_espera_percepcion *= randf()
			_percepcion_escalonada = true
	if (_ataque_en_curso and objetivo == null) or (objetivo != null and _protegido_por_pueblo(objetivo)) or ZonaSegura.protegida(get_tree(), global_position):
		objetivo = null
		_ataque_en_curso = false
		if estado == Estado.ATACANDO:
			estado = Estado.INACTIVO
		_iniciar_regreso()
	_actualizar_ataque(delta)
	if estado != Estado.ATACANDO:
		_actualizar_comportamiento(delta)
	move_and_slide()
	if estado == Estado.DEAMBULANDO and is_on_wall():
		_invertir_deambulacion()


## Punto de extensión para colocar voladores sin consultar nombres de especies.
func altura_generacion() -> float:
	return 0.0


## Suspende todo el subárbol, incluidos procesos nativos y modos ALWAYS.
## KEEP_ACTIVE evita que PROCESS_MODE_DISABLED retire los cuerpos de la física.
func interaccion_activa() -> bool:
	return _ataque_en_curso or is_instance_valid(objetivo) or estado in [Estado.ATACANDO, Estado.PERSIGUIENDO]


func establecer_actividad(activa: bool) -> void:
	if activa == (not congelada_por_distancia):
		return
	if not activa and estado == Estado.MUERTO:
		return
	congelada_por_distancia = not activa
	if not activa:
		var nodos: Array[Node] = [self]
		nodos.append_array(find_children("*", "", true, false))
		for nodo in nodos:
			var datos := {"nodo": nodo, "modo": nodo.process_mode}
			if nodo is CollisionObject3D:
				datos["fisica"] = nodo.disable_mode
				nodo.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
			if nodo is AnimationMixer:
				datos["animacion_activa"] = nodo.active
				nodo.active = false
			if nodo is AnimationPlayer:
				datos["reproduciendo"] = nodo.is_playing()
				nodo.pause()
			if nodo is NavigationAgent3D:
				datos["evasión"] = nodo.avoidance_enabled
				nodo.avoidance_enabled = false
			_procesos_suspendidos.append(datos)
			nodo.process_mode = Node.PROCESS_MODE_DISABLED
		_al_cambiar_actividad(false)
		return
	for datos in _procesos_suspendidos:
		var nodo: Node = datos.nodo
		if not is_instance_valid(nodo):
			continue
		nodo.process_mode = datos.modo
		if datos.has("fisica"):
			nodo.set("disable_mode", datos.fisica)
		if datos.has("animacion_activa"):
			nodo.set("active", datos.animacion_activa)
		if datos.get("reproduciendo", false):
			(nodo as AnimationPlayer).play()
		if datos.has("evasión"):
			nodo.set("avoidance_enabled", datos["evasión"])
	_procesos_suspendidos.clear()
	if _ataque_en_curso:
		# El impacto pendiente no debe saltar al volver a procesar el mundo.
		_ataque_en_curso = false
		_impacto_ataque_aplicado = true
		_espera_ataque_restante = maxf(_espera_ataque_restante, espera_ataque)
		if estado == Estado.ATACANDO:
			estado = Estado.INACTIVO
			_reproducir_animacion(animacion_quieto)
	_espera_percepcion = 0.0
	_delta_percepcion = 0.0
	_percepcion_escalonada = false
	_ruta_valida = false
	_al_cambiar_actividad(true)


func _al_cambiar_actividad(_activa: bool) -> void:
	pass


func _actualizar_altura(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta
	else:
		velocity.y = 0.0
		if not _origen_apoyado:
			punto_origen.y = global_position.y
			_origen_apoyado = true


func _configurar_paso_ambiental() -> void:
	_ruta_valida = false
	if atraviesa_obstaculos_ambientales:
		add_to_group("PasoAmbiental")
	else:
		remove_from_group("PasoAmbiental")
	if agente_navegacion != null:
		agente_navegacion.navigation_layers = 2 if atraviesa_obstaculos_ambientales else 1
		agente_navegacion.set_navigation_map(get_world_3d().navigation_map)
		if atraviesa_obstaculos_ambientales:
			for region in get_tree().get_nodes_in_group("NavegacionGigantes"):
				agente_navegacion.set_navigation_map(region.get_navigation_map())
				break
	for generador in get_tree().get_nodes_in_group("ColisionesTerrain3D"):
		generador.configurar_excepciones(self, atraviesa_obstaculos_ambientales)


func _preparar_animaciones() -> void:
	if animador == null:
		return
	# Aislar las bibliotecas, copiando profundamente solo los clips que se usan.
	# Clonar todo el catálogo importado en cada aparición provocaba asignaciones
	# y copias de pistas que esta criatura nunca reproduce ni modifica.
	_clips_locales.clear()
	for biblioteca in animador.get_animation_library_list():
		var copia := animador.get_animation_library(biblioteca).duplicate(false) as AnimationLibrary
		animador.remove_animation_library(biblioteca)
		animador.add_animation_library(biblioteca, copia)
	for nombre in [animacion_quieto, animacion_caminar, animacion_correr]:
		_configurar_bucle(nombre, Animation.LOOP_LINEAR)
	for nombre in [animacion_atacar, animacion_morir]:
		_configurar_bucle(nombre, Animation.LOOP_NONE)


func _configurar_bucle(nombre: StringName, modo: Animation.LoopMode) -> void:
	if not nombre.is_empty() and animador.has_animation(nombre):
		if not _clips_locales.has(nombre):
			var texto := String(nombre)
			var biblioteca: StringName = texto.get_slice("/", 0) if texto.contains("/") else &""
			var clip: StringName = texto.get_slice("/", 1) if texto.contains("/") else nombre
			var copia := animador.get_animation(nombre).duplicate(true) as Animation
			var destino := animador.get_animation_library(biblioteca)
			destino.remove_animation(clip)
			destino.add_animation(clip, copia)
			_clips_locales[nombre] = true
		animador.get_animation(nombre).loop_mode = modo


func recibir_danio(cantidad: float) -> float:
	return _aplicar_danio(cantidad, null)


func recibir_danio_desde(cantidad: float, atacante: Node3D) -> float:
	return _aplicar_danio(cantidad, atacante)


func _aplicar_danio(cantidad: float, atacante: Node3D) -> float:
	if estado == Estado.MUERTO or cantidad <= 0.0:
		return 0.0
	var vida_anterior := vida_actual
	vida_actual = clampf(vida_actual - cantidad, 0.0, vida_maxima)
	var dano_realizado := vida_anterior - vida_actual
	if dano_realizado <= 0.0:
		return 0.0
	vida_cambiada.emit(vida_actual, vida_maxima)
	if barra_vida != null:
		barra_vida.actualizar(vida_actual / vida_maxima)
	if vida_actual <= 0.0:
		_morir(atacante)
	return dano_realizado


func _preparar_barra_vida() -> void:
	if barra_vida == null:
		barra_vida = BARRA_VIDA_3D.new()
		barra_vida.name = "BarraVida3D"
		add_child(barra_vida)
	barra_vida.position = posicion_barra_vida
	if barra_vida.has_method("establecer_color"):
		barra_vida.call("establecer_color", color_barra_vida)
	barra_vida.actualizar(vida_actual / vida_maxima)


func _actualizar_objetivo(delta: float) -> void:
	var jugador := _obtener_jugador()
	if jugador != null and _puede_perseguir(jugador) and _puede_detectar(jugador):
		objetivo = jugador
		_regresando = false
		_tiempo_ultimo_avistamiento = memoria_persecucion
	elif objetivo != null and (not _objetivo_vivo(objetivo) or not _puede_perseguir(objetivo)):
		objetivo = null
		_iniciar_regreso()
		_tiempo_ultimo_avistamiento = 0.0
	elif _tiempo_ultimo_avistamiento > 0.0:
		_tiempo_ultimo_avistamiento = maxf(_tiempo_ultimo_avistamiento - delta, 0.0)
	else:
		if objetivo != null:
			objetivo = null
			_iniciar_regreso()


func _obtener_jugador() -> Node3D:
	var jugadores := get_tree().get_nodes_in_group("Jugador")
	for jugador in jugadores:
		if jugador is Node3D and is_instance_valid(jugador) and not bool(jugador.get("esta_muerto")):
			return jugador as Node3D
	return null


func _objetivo_vivo(candidato: Node3D) -> bool:
	if candidato == null or not is_instance_valid(candidato) or candidato.is_queued_for_deletion():
		return false
	if candidato is Enemigo:
		return (candidato as Enemigo).estado != Estado.MUERTO
	return not (candidato.is_in_group("Jugador") and candidato.get("esta_muerto") == true)


func _puede_detectar(jugador: Node3D) -> bool:
	var desplazamiento := jugador.global_position - global_position
	var distancia := desplazamiento.length()
	if distancia <= distancia_vision and _tiene_linea_de_vision(jugador):
		return true
	var cuerpo_jugador := jugador as CharacterBody3D
	return cuerpo_jugador != null and distancia <= distancia_oido and cuerpo_jugador.velocity.length() >= velocidad_minima_escuchar


func _tiene_linea_de_vision(jugador: Node3D) -> bool:
	var altura_objetivo: float = jugador.altura_vision if jugador is Enemigo else 1.0
	var origen := global_position + Vector3.UP * altura_vision
	var destino := jugador.global_position + Vector3.UP * altura_objetivo
	var fotograma := Engine.get_physics_frames()
	var id := jugador.get_instance_id()
	if _vision_frame == fotograma and _vision_objetivo == id and _vision_origen == origen and _vision_destino == destino:
		return _vision_resultado
	var consulta := PhysicsRayQueryParameters3D.create(origen, destino, mascara_vision)
	consulta.exclude = [get_rid()]
	var impacto := get_world_3d().direct_space_state.intersect_ray(consulta)
	consultas_vision += 1
	_vision_frame = fotograma
	_vision_objetivo = id
	_vision_origen = origen
	_vision_destino = destino
	_vision_resultado = impacto.is_empty() or impacto.collider == jugador
	return _vision_resultado


func _puede_perseguir(destino: Node3D) -> bool:
	if not is_instance_valid(destino) or _protegido_por_pueblo(destino):
		return false
	var desplazamiento := destino.global_position - punto_origen
	desplazamiento.y = 0.0
	return desplazamiento.length() <= limite_persecucion


func _protegido_por_pueblo(destino: Node3D) -> bool:
	return ZonaSegura.protegida(get_tree(), global_position) or (is_instance_valid(destino) and ZonaSegura.protegida(get_tree(), destino.global_position))


func _actualizar_comportamiento(delta: float = 0.016) -> void:
	if objetivo == null or not is_instance_valid(objetivo):
		if _regresando and _distancia_plana(global_position, punto_origen) > distancia_llegada:
			estado = Estado.REGRESANDO
			_mover_hacia(punto_origen, delta)
			return
		_regresando = false
		_actualizar_deambulacion(delta)
		return
	var direccion := objetivo.global_position - global_position
	direccion.y = 0.0
	# En pendientes el alcance horizontal no garantiza un impacto posible.
	# Continuar acercándose si el desnivel o un obstáculo impedirían el daño.
	if global_position.distance_to(objetivo.global_position) <= alcance_ataque and _tiene_linea_de_vision(objetivo):
		velocity.x = 0.0
		velocity.z = 0.0
		_girar_hacia(direccion, delta)
		if _espera_ataque_restante <= 0.0:
			_iniciar_ataque()
		else:
			estado = Estado.INACTIVO
			_reproducir_animacion(animacion_quieto)
		return
	estado = Estado.PERSIGUIENDO
	_mover_hacia(objetivo.global_position, delta)


func _iniciar_regreso() -> void:
	if _regresando:
		return
	_regresando = true
	_en_deambulacion = false
	_espera_deambulacion_restante = 0.0


func _actualizar_deambulacion(delta: float) -> void:
	if _en_deambulacion:
		if _distancia_plana(global_position, _destino_deambulacion) <= distancia_llegada:
			_en_deambulacion = false
			_espera_deambulacion_restante = randf_range(espera_minima_deambulacion, maxf(espera_minima_deambulacion, espera_maxima_deambulacion))
		else:
			estado = Estado.DEAMBULANDO
			_mover_hacia(_destino_deambulacion, delta)
			return
	_espera_deambulacion_restante = maxf(_espera_deambulacion_restante - delta, 0.0)
	if _espera_deambulacion_restante <= 0.0:
		_destino_deambulacion = _obtener_destino_deambulacion()
		_en_deambulacion = true
		estado = Estado.DEAMBULANDO
		_mover_hacia(_destino_deambulacion, delta)
		return
	estado = Estado.INACTIVO
	_detener_movimiento()
	_reproducir_animacion(animacion_quieto)


func _obtener_destino_deambulacion() -> Vector3:
	var angulo := randf_range(0.0, TAU)
	var distancia := sqrt(randf()) * radio_deambulacion
	var destino := punto_origen + Vector3(cos(angulo), 0.0, sin(angulo)) * distancia
	if agente_navegacion != null and NavigationServer3D.map_get_iteration_id(agente_navegacion.get_navigation_map()) > 0:
		destino = _punto_navegable(destino)
	return destino


func _invertir_deambulacion() -> void:
	var direccion_inversa := global_position - _destino_deambulacion
	direccion_inversa.y = 0.0
	if direccion_inversa.length_squared() <= 0.001:
		direccion_inversa = -Vector3(velocity.x, 0.0, velocity.z)
	if direccion_inversa.length_squared() <= 0.001:
		direccion_inversa = Vector3.FORWARD
	var distancia_retroceso := maxf(radio_deambulacion * 0.5, distancia_llegada * 2.0)
	_destino_deambulacion = global_position + direccion_inversa.normalized() * distancia_retroceso
	if agente_navegacion != null and NavigationServer3D.map_get_iteration_id(agente_navegacion.get_navigation_map()) > 0:
		_destino_deambulacion = _punto_navegable(_destino_deambulacion)
	_en_deambulacion = true


func _mover_hacia(destino: Vector3, delta: float = 0.016) -> void:
	var siguiente_punto := destino
	if agente_navegacion != null and NavigationServer3D.map_get_iteration_id(agente_navegacion.get_navigation_map()) > 0:
		_espera_ruta = maxf(_espera_ruta - delta, 0.0)
		var cambio := agente_navegacion.target_position.distance_squared_to(destino)
		# Un destino fijo no necesita otra búsqueda cada fotograma. Los objetivos
		# móviles se actualizan a 4 Hz; un cambio grande/teletransporte es inmediato.
		if not _ruta_valida or cambio >= 9.0 or (_espera_ruta <= 0.0 and cambio >= 0.25):
			agente_navegacion.target_position = destino
			actualizaciones_ruta += 1
			_ruta_valida = true
			_espera_ruta = intervalo_ruta
		if not agente_navegacion.is_navigation_finished():
			siguiente_punto = agente_navegacion.get_next_path_position()
	var direccion := siguiente_punto - global_position
	direccion.y = 0.0
	if direccion.length_squared() <= 0.001:
		_detener_movimiento()
		return
	_girar_hacia(direccion, delta)
	var movimiento_deseado := direccion.normalized() * _velocidad_al_mover()
	var movimiento_actual := Vector3(velocity.x, 0.0, velocity.z)
	var movimiento := movimiento_actual.move_toward(movimiento_deseado, aceleracion_movimiento * delta)
	if not ZonaSegura.protegida(get_tree(), global_position) and ZonaSegura.bloquea_trayecto(get_tree(), global_position, global_position + movimiento * delta):
		_detener_movimiento()
		_en_deambulacion = false
		_reproducir_animacion(animacion_quieto)
		return
	velocity.x = movimiento.x
	velocity.z = movimiento.z
	_reproducir_animacion(_animacion_al_mover())


func _velocidad_al_mover() -> float:
	return velocidad_caminar


func _animacion_al_mover() -> StringName:
	return animacion_correr if objetivo != null and not animacion_correr.is_empty() else animacion_caminar


func _punto_navegable(destino: Vector3) -> Vector3:
	# map_get_closest_point no filtra capas y podría elegir la malla de otra categoría.
	var mapa := agente_navegacion.get_navigation_map()
	var mejor := destino
	var distancia := INF
	for region in NavigationServer3D.map_get_regions(mapa):
		if not NavigationServer3D.region_get_enabled(region) or NavigationServer3D.region_get_navigation_layers(region) & agente_navegacion.navigation_layers == 0:
			continue
		var punto := NavigationServer3D.region_get_closest_point(region, destino)
		var actual := punto.distance_squared_to(destino)
		if actual < distancia:
			distancia = actual
			mejor = punto
	return mejor


func _detener_movimiento() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _distancia_plana(origen: Vector3, destino: Vector3) -> float:
	var diferencia := destino - origen
	diferencia.y = 0.0
	return diferencia.length()


func _girar_hacia(direccion: Vector3, delta: float) -> void:
	direccion.y = 0.0
	if direccion.length_squared() > 0.001:
		var transform_objetivo := global_transform.looking_at(global_position + direccion, Vector3.UP, true)
		var rotacion_objetivo := transform_objetivo.basis.get_euler().y
		var giro_maximo := deg_to_rad(velocidad_giro_grados) * delta
		rotation.y += clampf(angle_difference(rotation.y, rotacion_objetivo), -giro_maximo, giro_maximo)


func _iniciar_ataque() -> void:
	if congelada_por_distancia or estado == Estado.MUERTO:
		return
	if objetivo != null and _protegido_por_pueblo(objetivo):
		return
	estado = Estado.ATACANDO
	_ataque_en_curso = true
	_impacto_ataque_aplicado = false
	_tiempo_ataque = 0.0
	_duracion_ataque = _duracion_animacion(animacion_atacar)
	_espera_ataque_restante = maxf(espera_ataque, _duracion_ataque)
	_reproducir_animacion(animacion_atacar, true)


func _actualizar_ataque(delta: float) -> void:
	if congelada_por_distancia:
		return
	if not _ataque_en_curso:
		return
	_tiempo_ataque += delta
	if not _impacto_ataque_aplicado and _tiempo_ataque >= _duracion_ataque * fraccion_impacto_ataque:
		_impacto_ataque_aplicado = true
		_aplicar_ataque()
	if _tiempo_ataque >= _duracion_ataque:
		_ataque_en_curso = false
		if estado != Estado.MUERTO:
			estado = Estado.INACTIVO


func _aplicar_ataque() -> void:
	if congelada_por_distancia or estado == Estado.MUERTO:
		return
	if objetivo == null or not is_instance_valid(objetivo) or not objetivo.has_method("recibir_danio"):
		return
	if _protegido_por_pueblo(objetivo):
		return
	var distancia := global_position.distance_to(objetivo.global_position)
	if distancia <= alcance_ataque and _tiene_linea_de_vision(objetivo):
		if objetivo.has_method("recibir_danio_desde"):
			objetivo.recibir_danio_desde(dano_ataque, self)
		else:
			objetivo.recibir_danio(dano_ataque)


func _morir(atacante: Node3D = null) -> void:
	if estado == Estado.MUERTO:
		return
	if congelada_por_distancia:
		establecer_actividad(true)
	estado = Estado.MUERTO
	if is_instance_valid(atacante) and atacante.is_in_group("Jugador"):
		var dias := get_tree().get_first_node_in_group("SistemaDias")
		if dias != null:
			dias.registrar_baja()
	objetivo = null
	velocity = Vector3.ZERO
	_ataque_en_curso = false
	_tiempo_cadaver = duracion_cadaver
	_reproducir_animacion(animacion_morir, true)
	_generar_botin()
	murio.emit()


func _generar_botin() -> void:
	if _botin_generado or tabla_botin == null:
		return
	_botin_generado = true
	var contenedor: Node = get_tree().current_scene
	if contenedor == null:
		contenedor = get_parent()
	for indice in range(tabla_botin.cantidad_total):
		var tipo := tabla_botin.elegir_tipo()
		if tipo < 0:
			push_warning("La tabla de botín de %s no tiene opciones con peso positivo." % name)
			break
		GeneradorObjetos.dispersar(CatalogoRecursos.escena(tipo), contenedor, global_position, radio_botin, altura_botin, impulso_botin, indice, tabla_botin.cantidad_total)


func _duracion_animacion(animacion: StringName) -> float:
	if animador != null and animador.has_animation(animacion):
		return maxf(animador.get_animation(animacion).length, 0.01)
	return 0.01


func _reproducir_animacion(animacion: StringName, reiniciar: bool = false) -> void:
	if animador == null or animacion.is_empty() or not animador.has_animation(animacion):
		return
	if reiniciar or _animacion_actual != animacion or not animador.is_playing():
		_animacion_actual = animacion
		animador.play(animacion)


func configurar_distancia_visual(distancia: float) -> void:
	# Culling nativo del renderizador: nunca desactiva cuerpos ni combate.
	for geometria in find_children("*", "GeometryInstance3D", true, false):
		if geometria.visibility_range_end == 0.0 or geometria.visibility_range_end > distancia:
			geometria.visibility_range_end = distancia
