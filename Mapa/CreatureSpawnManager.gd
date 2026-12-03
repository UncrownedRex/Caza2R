class_name CreatureSpawnManager
extends Node3D

signal criatura_generada(criatura: Enemigo, especie: EspecieCriatura)
signal poblacion_cambiada(cantidad: int)

const LOTES_MAXIMOS_TEMPORAL := 6
const LOTES_MAXIMOS_PERSISTENTE := 24

@export_group("Mundo y catálogo")
@export var enabled: bool = true
@export var terrain: Terrain3D
@export var player: Node3D
@export var navigation_region: NavigationRegion3D
@export var giant_navigation_region: NavigationRegion3D
@export var species: Array[EspecieCriatura] = []
@export var zonas: Array[ZonaPeligro] = []
@export_range(0, 500, 1) var max_creatures: int = 60
@export_range(0, 60) var persistentes: int = 42
@export_range(0, 60) var temporales: int = 18
@export_range(1, 200) var radio_minimo_temporal: float = 28
@export_range(1, 200) var radio_maximo_temporal: float = 88
@export_range(0.0, 200.0, 1.0) var separacion_temporal: float = 10.0
@export_range(1, 500) var distancia_retirada: float = 98
@export_range(0.2, 10) var intervalo_revision: float = 0.5
var _revision: float = 0
var _temporales: Dictionary[int, bool] = {}
@export var random_seed: int = 0

@export_group("Probabilidad por tamaño")
@export_range(0.0, 1000.0, 1.0) var small_spawn_weight: float = 50.0
@export_range(0.0, 1000.0, 1.0) var medium_spawn_weight: float = 30.0
@export_range(0.0, 1000.0, 1.0) var large_spawn_weight: float = 20.0

@export_group("Colocación")
@export_range(0.0, 200.0, 1.0) var min_creature_distance: float = 12.0
@export_range(0.0, 500.0, 1.0) var min_player_distance: float = 40.0
@export_range(0.0, 45.0, 1.0) var max_slope_degrees: float = 30.0
@export_range(0.05, 2.0, 0.05) var max_ground_variation: float = 0.35
@export_range(0.01, 0.2, 0.01) var ground_clearance: float = 0.04
@export_range(16.0, 512.0, 16.0) var distribution_cell_size: float = 128.0
@export_range(0.1, 3.0, 0.1) var navigation_tolerance: float = 0.8
@export_range(0.1, 3.0, 0.1) var navigation_height_tolerance: float = 1.5
@export_flags_3d_physics var spawn_collision_mask: int = 1
@export_range(1, 256, 1) var max_spawn_attempts: int = 32

@export_group("Ritmo y reposición")
@export_range(0.0, 60.0, 0.1) var respawn_delay: float = 2.0
@export_range(0.02, 2.0, 0.02) var spawn_interval: float = 0.2
@export_range(0.1, 30.0, 0.1) var retry_delay: float = 0.5
@export_range(0.5, 20.0, 0.5) var spawn_time_budget_ms: float = 1.5

@onready var activation_manager: CreatureActivationManager = $CreatureActivationManager

var rng := RandomNumberGenerator.new()
var failed_spawn_batches: int = 0
var generated_count: int = 0
var _registro: Dictionary[int, Dictionary] = {}
var _perfiles: Dictionary[EspecieCriatura, Dictionary] = {}
var _celdas: Array[Rect2] = []
var _ocupacion: Array[int] = []
var _reintentar_celda: Array[float] = []
var _vacantes: Array[Dictionary] = []
var _reloj: float = 0.0
var _acumulado: float = 0.0
var _saliendo: bool = false
var _dia_encuentros: int = 1
var _espera_zona: float = 0.0
var _zona_mostrada: String = ""


func _ready() -> void:
	if random_seed == 0:
		rng.randomize()
	else:
		rng.seed = random_seed
	activation_manager.player = player


func _exit_tree() -> void:
	_saliendo = true


func cantidad_actual() -> int:
	# Incluye vivas, congeladas y cadáveres hasta tree_exited.
	return _registro.size()


func criaturas_registradas() -> Array[Enemigo]:
	var resultado: Array[Enemigo] = []
	for entrada in _registro.values():
		if is_instance_valid(entrada.criatura):
			resultado.append(entrada.criatura)
	return resultado


func estado_poblacion() -> Dictionary:
	var estado := {"registradas": cantidad_actual(), "vivas": 0, "activas": 0, "inactivas": 0, "cadaveres": 0, "pendientes_renovacion": 0, "vacantes": _vacantes.size()}
	for entrada in _registro.values():
		var criatura: Enemigo = entrada.criatura
		if criatura.estado == Enemigo.Estado.MUERTO:
			estado.cadaveres += 1
		else:
			estado.vivas += 1
			estado.inactivas += int(criatura.congelada_por_distancia)
			estado.activas += int(not criatura.congelada_por_distancia)
	estado.temporales = _temporales.size()
	estado.persistentes = cantidad_actual() - _temporales.size()
	return estado


func renovar_encuentros(nuevo_dia: int) -> void:
	_dia_encuentros = maxi(_dia_encuentros, nuevo_dia)


func _revisar_temporales() -> void:
	if _reloj < _revision or not is_instance_valid(player):
		return
	_revision = _reloj + intervalo_revision
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var retirada: Enemigo
	var mayor_distancia := 0.0
	for id in _temporales:
		var entrada := _registro[id]
		var criatura: Enemigo = entrada.criatura
		if criatura.estado == Enemigo.Estado.MUERTO or criatura.interaccion_activa():
			continue
		var diferencia := criatura.global_position - player.global_position
		var distancia := Vector2(diferencia.x, diferencia.z).length()
		if distancia <= maxf(mayor_distancia, distancia_retirada + float(entrada.radio)):
			continue
		var punto := criatura.global_position
		var margen: float = entrada.margen_visual
		if (camara.global_position.distance_to(punto) > activation_manager.visibility_distance + margen
				or _fuera_de_vista(camara, punto, margen) or _oculta_por_terreno(camara, punto, margen)):
			retirada = criatura
			mayor_distancia = distancia
	if retirada != null:
		retirada.queue_free()


func _fuera_de_vista(camara: Camera3D, punto: Vector3, margen: float) -> bool:
	if camara.global_basis.z.dot(punto - camara.global_position) > margen + camara.near:
		return true
	for plano in camara.get_frustum():
		if plano.distance_to(punto) > margen:
			return true
	return false


func _oculta_por_terreno(camara: Camera3D, punto: Vector3, margen: float) -> bool:
	# Solo el suelo puede ocultar la aparición en cuadro. Muestrear también
	# por encima y a los costados evita usar una cresta que solo tape las patas.
	if not is_instance_valid(terrain) or not terrain.collision.get_rid().is_valid():
		return false
	var espacio := get_world_3d().direct_space_state
	var suelo := terrain.collision.get_rid()
	var alto := punto + Vector3.UP * margen
	var lado := camara.global_basis.x * margen
	var consulta := PhysicsRayQueryParameters3D.create(camara.global_position, alto, terrain.collision_layer)
	for muestra in [punto, alto, alto - lado, alto + lado]:
		consulta.to = muestra
		if espacio.intersect_ray(consulta).get("rid") != suelo:
			return false
	return true


func zona_en(punto: Vector3, margen: float = 0.0) -> ZonaPeligro:
	for zona in zonas:
		if zona != null and zona.contiene(punto, margen):
			return zona
	return null


func _actualizar_aviso_zona(delta: float) -> void:
	_espera_zona -= delta
	if _espera_zona > 0.0 or not is_instance_valid(player):
		return
	_espera_zona = 0.5
	var zona := zona_en(player.global_position)
	var texto := ""
	if ZonaSegura.protegida(get_tree(), player.global_position):
		texto = "Pueblo — zona segura"
	elif zona != null:
		texto = "%s — peligro %s" % [zona.nombre, ["bajo", "medio", "alto"][zona.dificultad - 1]]
	if texto == _zona_mostrada:
		return
	_zona_mostrada = texto
	player.ocultar_mensaje(&"zona_peligro")
	if not texto.is_empty():
		player.mostrar_mensaje(texto, &"zona_peligro", true)


func _physics_process(delta: float) -> void:
	_actualizar_aviso_zona(delta)
	if not enabled:
		return
	_reloj += delta
	_acumulado += delta
	if _acumulado < maxf(spawn_interval, 0.02):
		return
	_acumulado = 0.0
	_revisar_temporales()
	# Nunca recuperar varios intervalos perdidos creando una ráfaga de instancias.
	_procesar_generacion()


func _mundo_preparado() -> bool:
	if not is_instance_valid(terrain) or terrain.data == null or terrain.data.get_region_count() == 0:
		return false
	for region in [navigation_region, giant_navigation_region]:
		if not is_instance_valid(region) or not region.enabled or NavigationServer3D.map_get_iteration_id(region.get_navigation_map()) == 0:
			return false
	if not terrain.collision.get_rid().is_valid():
		return false
	if not is_instance_valid(player) or not player.is_inside_tree():
		player = get_tree().get_first_node_in_group("Jugador") as Node3D
	activation_manager.player = player
	return is_instance_valid(player)


func _procesar_generacion() -> void:
	if not _mundo_preparado():
		return
	if _celdas.is_empty():
		_preparar_celdas()
	var limite := mini(mini(max_creatures, 60), persistentes + temporales)
	var libres := maxi(limite - cantidad_actual(), 0)
	if _vacantes.size() > libres:
		_vacantes.resize(libres)
	var cupo_temporal := maxi(limite - persistentes, 0)
	var plazas_temporales := _temporales.size()
	for pendiente in _vacantes:
		plazas_temporales += int(pendiente.temporal)
	while _vacantes.size() < libres:
		var temporal := plazas_temporales < cupo_temporal
		_vacantes.append({"tiempo": _reloj, "especie": null, "zona": null, "temporal": temporal})
		plazas_temporales += int(temporal)
	if _vacantes.is_empty():
		return
	_vacantes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.tiempo < b.tiempo if a.tiempo != b.tiempo else a.temporal and not b.temporal
	)
	var vacante := _vacantes[0]
	if vacante.tiempo > _reloj:
		return
	var zona := vacante.get("zona") as ZonaPeligro
	var temporal: bool = vacante.temporal
	if temporal:
		var actual := zona_en(player.global_position)
		if actual == null and not zonas.is_empty():
			vacante.tiempo = _reloj + retry_delay
			return
		if actual != zona:
			vacante.especie = null
			vacante.lotes_fallidos = 0
		zona = actual
		vacante.zona = zona
	if zona == null and not zonas.is_empty():
		zona = _elegir_zona()
		vacante["zona"] = zona
		if zona == null:
			vacante.tiempo = _reloj + maxf(retry_delay, 0.1)
			return
	var especie := vacante.especie as EspecieCriatura
	if especie == null or not especie.spawn_enabled or especie.escena == null or not species.has(especie):
		especie = seleccionar_especie(zona)
		vacante.especie = especie
	if especie == null:
		vacante.tiempo = _reloj + maxf(retry_delay, 0.1)
		return
	var perfil := obtener_perfil(especie)
	var colocacion := buscar_posicion(especie, perfil, zona, temporal)
	if colocacion.is_empty():
		failed_spawn_batches += 1
		vacante.tiempo = _reloj + maxf(retry_delay, 0.1)
		# Conservar el sorteo durante varios lotes, con más margen para buscar
		# por toda la zona que para una plaza que debe seguir al jugador.
		vacante.lotes_fallidos = int(vacante.get("lotes_fallidos", 0)) + 1
		var limite_lotes := LOTES_MAXIMOS_TEMPORAL if temporal else LOTES_MAXIMOS_PERSISTENTE
		if perfil.is_empty() or perfil.formas.is_empty() or vacante.lotes_fallidos >= limite_lotes:
			vacante.especie = null
			vacante.lotes_fallidos = 0
		return
	var criatura := especie.escena.instantiate() as Enemigo
	criatura.name = "%s_%s" % [especie.id_especie, generated_count + 1]
	criatura.top_level = true
	criatura.transform = colocacion.transform
	add_child(criatura)
	# _ready ya vio la posición definitiva: origen, vuelo y reaparición no usan y=0.
	var id := criatura.get_instance_id()
	var celda: int = colocacion.celda
	_registro[id] = {"criatura": criatura, "especie": especie, "celda": celda, "radio": perfil.radio, "margen_visual": (perfil.limites as AABB).size.length(), "zona": zona, "dia": _dia_encuentros}
	if temporal:
		_temporales[id] = true
	_ocupacion[celda] += 1
	_vacantes.remove_at(0)
	criatura.tree_exited.connect(_al_desaparecer.bind(id), CONNECT_ONE_SHOT)
	activation_manager.registrar(criatura, temporal)
	generated_count += 1
	criatura_generada.emit(criatura, especie)
	poblacion_cambiada.emit(cantidad_actual())


func _al_desaparecer(id: int) -> void:
	if _saliendo or is_queued_for_deletion() or not is_inside_tree() or not _registro.has(id):
		return
	var entrada := _registro[id]
	_ocupacion[entrada.celda] = maxi(_ocupacion[entrada.celda] - 1, 0)
	_registro.erase(id)
	# No se libera el espacio al emitir murio: el cuerpo ya terminó de salir.
	_vacantes.append({"tiempo": _reloj + maxf(respawn_delay, 0.0), "especie": null, "zona": entrada.zona, "temporal": _temporales.has(id)})
	_temporales.erase(id)
	poblacion_cambiada.emit(cantidad_actual())


func _elegir_zona() -> ZonaPeligro:
	var elegida: ZonaPeligro
	var menor := INF
	for zona in zonas:
		if zona == null or zona.peso_poblacion <= 0.0:
			continue
		var ocupadas := 0
		for id in _registro:
			ocupadas += int(not _temporales.has(id) and _registro[id].zona == zona)
		for vacante in _vacantes:
			ocupadas += int(not vacante.temporal and vacante.zona == zona)
		var carga := float(ocupadas) / zona.peso_poblacion
		if carga < menor:
			menor = carga
			elegida = zona
	return elegida


func seleccionar_especie(zona: ZonaPeligro = null) -> EspecieCriatura:
	var grupos: Array[Array] = [[], [], []]
	for especie in species:
		if especie != null and especie.spawn_enabled and especie.escena != null and especie.tamano >= 0 and especie.tamano < grupos.size() and (zona == null or zona.peso(especie) > 0.0):
			if not grupos[especie.tamano].has(especie):
				grupos[especie.tamano].append(especie)
	var pesos := [maxf(small_spawn_weight, 0.0), maxf(medium_spawn_weight, 0.0), maxf(large_spawn_weight, 0.0)]
	if zona != null:
		for i in range(pesos.size()):
			pesos[i] *= maxf(zona.multiplicadores_tamano[i], 0.0)
	var total := 0.0
	for i in range(3):
		if grupos[i].is_empty():
			pesos[i] = 0.0
		total += pesos[i]
	if total <= 0.0:
		return null
	var sorteo := rng.randf() * total
	for i in range(3):
		sorteo -= pesos[i]
		if pesos[i] > 0.0 and sorteo < 0.0:
			var suma := 0.0
			for candidata in grupos[i]:
				suma += zona.peso(candidata) if zona != null else 1.0
			var seleccion := rng.randf() * suma
			for candidata in grupos[i]:
				seleccion -= zona.peso(candidata) if zona != null else 1.0
				if seleccion < 0.0:
					return candidata
	return null


func _preparar_celdas() -> void:
	_celdas.clear()
	_ocupacion.clear()
	_reintentar_celda.clear()
	var lado := float(terrain.region_size) * terrain.vertex_spacing
	var paso := maxf(distribution_cell_size, 16.0)
	for region in terrain.data.get_regions_active():
		var origen := Vector2(region.location) * lado
		var x := 0.0
		while x < lado:
			var z := 0.0
			while z < lado:
				_celdas.append(Rect2(origen + Vector2(x, z), Vector2(minf(paso, lado - x), minf(paso, lado - z))))
				_ocupacion.append(0)
				_reintentar_celda.append(0.0)
				z += paso
			x += paso


func _elegir_celda(zona: ZonaPeligro = null) -> int:
	var candidatas: Array[int] = []
	var pesos: Array[float] = []
	var total := 0.0
	for i in range(_celdas.size()):
		if zona != null and not zona.limites.intersects(_celdas[i]):
			continue
		if _reintentar_celda[i] > _reloj:
			continue
		# Preferir zonas poco pobladas sin excluir otras válidas cuando las
		# menos ocupadas contienen pendientes u obstáculos difíciles.
		var peso := 1.0 / (1.0 + _ocupacion[i])
		candidatas.append(i)
		pesos.append(peso)
		total += peso
	if candidatas.is_empty():
		return -1
	var sorteo := rng.randf() * total
	for i in range(candidatas.size()):
		sorteo -= pesos[i]
		if sorteo < 0.0:
			return candidatas[i]
	return candidatas[-1]


func obtener_perfil(especie: EspecieCriatura) -> Dictionary:
	if _perfiles.has(especie):
		var previo: Dictionary = _perfiles[especie]
		if previo.escena == especie.escena and previo.escala == especie.escala:
			return previo
	var instancia_raiz := especie.escena.instantiate()
	var plantilla := instancia_raiz as Enemigo
	if plantilla == null:
		instancia_raiz.free()
		return {}
	var formas: Array[Dictionary] = []
	var limites := AABB()
	var primero := true
	var escala := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * especie.escala), Vector3.ZERO)
	for nodo in plantilla.find_children("*", "CollisionShape3D", true, false):
		if nodo.get_parent() != plantilla or nodo.disabled or nodo.shape == null:
			continue
		var xf: Transform3D = escala * nodo.transform
		var caja: AABB = xf * nodo.shape.get_debug_mesh().get_aabb()
		formas.append({"shape": nodo.shape, "transform": xf, "caja": caja})
		limites = caja if primero else limites.merge(caja)
		primero = false
	var apoyo := AABB()
	primero = true
	for forma in formas:
		if forma.caja.position.y <= limites.position.y + 0.25:
			apoyo = forma.caja if primero else apoyo.merge(forma.caja)
			primero = false
	var radio := Vector2(maxf(absf(limites.position.x), absf(limites.end.x)), maxf(absf(limites.position.z), absf(limites.end.z))).length()
	var perfil := {"formas": formas, "limites": limites, "apoyo": apoyo, "radio": radio, "vuelo": plantilla.altura_generacion(), "gigante": plantilla.atraviesa_obstaculos_ambientales, "escena": especie.escena, "escala": especie.escala}
	plantilla.free()
	_perfiles[especie] = perfil
	return perfil


func buscar_posicion(especie: EspecieCriatura, perfil: Dictionary, zona: ZonaPeligro = null, temporal: bool = false) -> Dictionary:
	if perfil.is_empty() or perfil.formas.is_empty():
		return {}
	var camara := get_viewport().get_camera_3d() if temporal else null
	var distancia_minima := radio_minimo_temporal + float(perfil.radio)
	if temporal and (camara == null or distancia_minima > radio_maximo_temporal):
		return {}
	var rumbo := 0.0
	if temporal:
		var frente := -camara.global_basis.z
		rumbo = Vector2(frente.x, frente.z).angle()
	var inicio := Time.get_ticks_usec()
	for intento in range(max_spawn_attempts):
		if intento > 0 and Time.get_ticks_usec() - inicio >= spawn_time_budget_ms * 1000.0:
			break
		var indice := -1
		var punto := Vector3.ZERO
		if temporal:
			# Probar primero a los lados del rumbo, sin perder el resto del anillo.
			var apertura := PI if intento % 3 == 1 else deg_to_rad(100.0)
			var angulo := rumbo + rng.randf_range(-apertura, apertura)
			var distancia := lerpf(distancia_minima, radio_maximo_temporal, pow(rng.randf(), 1.4))
			var offset := Vector2.from_angle(angulo) * distancia
			punto = player.global_position + Vector3(offset.x, 0, offset.y)
			if zona != null and not zona.contiene(punto, perfil.radio):
				continue
			for i in _celdas.size():
				if _celdas[i].has_point(Vector2(punto.x, punto.z)):
					indice = i
					break
			if indice < 0:
				continue
		else:
			indice = _elegir_celda(zona)
			if indice < 0:
				break
			var celda := _celdas[indice]
			if zona != null:
				celda = celda.intersection(zona.limites)
			punto = Vector3(rng.randf_range(celda.position.x, celda.end.x), 0.0, rng.randf_range(celda.position.y, celda.end.y))
		var giro := Basis(Vector3.UP, rng.randf_range(-PI, PI))
		var transformacion := validar_posicion(especie, perfil, punto, giro, temporal)
		if not transformacion.is_empty():
			if temporal:
				var origen: Vector3 = transformacion.transform.origin
				var margen := (perfil.limites as AABB).size.length()
				if not _fuera_de_vista(camara, origen, margen) and not _oculta_por_terreno(camara, origen, margen):
					continue
			return {"transform": transformacion.transform, "celda": indice}
		# Una región inaccesible no debe acaparar todos los intentos futuros.
		if not temporal:
			_reintentar_celda[indice] = _reloj + maxf(retry_delay, 0.1)
	return {}


func validar_posicion(especie: EspecieCriatura, perfil: Dictionary, punto: Vector3, giro: Basis, temporal: bool = false) -> Dictionary:
	var altura := terrain.data.get_height(punto)
	if not is_finite(altura):
		return {}
	punto.y = altura
	var radio: float = perfil.radio
	if not zonas.is_empty():
		var zona := zona_en(punto, radio)
		if zona == null or zona.peso(especie) <= 0.0:
			return {}
	if not _separado(punto, radio, temporal):
		return {}
	var region := giant_navigation_region if perfil.gigante else navigation_region
	var navegable := NavigationServer3D.region_get_closest_point(region.get_rid(), punto)
	if Vector2(navegable.x - punto.x, navegable.z - punto.z).length_squared() > navigation_tolerance * navigation_tolerance or absf(navegable.y - altura) > navigation_height_tolerance:
		return {}
	# Comprobar la huella completa para evitar bordes, huecos y partes enterradas.
	var limites: AABB = perfil.limites
	for x in [limites.position.x, limites.end.x]:
		for z in [limites.position.z, limites.end.z]:
			if not is_finite(terrain.data.get_height(punto + giro * Vector3(x, 0, z))):
				return {}
	var apoyo: AABB = perfil.apoyo
	var menor := INF
	var mayor := -INF
	var pendiente_minima := cos(deg_to_rad(max_slope_degrees))
	for x in [apoyo.position.x, apoyo.get_center().x, apoyo.end.x]:
		for z in [apoyo.position.z, apoyo.get_center().z, apoyo.end.z]:
			var muestra := punto + giro * Vector3(x, 0, z)
			var suelo := terrain.data.get_height(muestra)
			var normal := terrain.data.get_normal(muestra)
			if not is_finite(suelo) or not normal.is_finite() or normal.y < pendiente_minima:
				return {}
			menor = minf(menor, suelo)
			mayor = maxf(mayor, suelo)
	if perfil.vuelo > 0.0:
		punto.y = altura + perfil.vuelo
	else:
		if mayor - menor > max_ground_variation:
			return {}
		punto.y = mayor - limites.position.y + ground_clearance
	var raiz := Transform3D(giro, punto)
	for forma in perfil.formas:
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = raiz * forma.transform
		consulta.collision_mask = spawn_collision_mask
		consulta.margin = 0.01
		if not get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty():
			return {}
	raiz.basis = giro.scaled(Vector3.ONE * especie.escala)
	return {"transform": raiz}


func _separado(punto: Vector3, radio: float, temporal: bool) -> bool:
	if ZonaSegura.protegida(get_tree(), punto, radio):
		return false
	if not is_instance_valid(player):
		return false
	var distancia_minima := radio_minimo_temporal if temporal else min_player_distance
	var distancia_jugador := maxf(distancia_minima, 0.0) + radio
	if Vector2(punto.x - player.global_position.x, punto.z - player.global_position.z).length_squared() < distancia_jugador * distancia_jugador:
		return false
	var separacion := separacion_temporal if temporal else min_creature_distance
	for entrada in _registro.values():
		var criatura: Enemigo = entrada.criatura
		if not is_instance_valid(criatura):
			continue
		var distancia := maxf(separacion, radio + float(entrada.radio) + ground_clearance)
		if Vector2(punto.x - criatura.global_position.x, punto.z - criatura.global_position.z).length_squared() < distancia * distancia:
			return false
	return true
