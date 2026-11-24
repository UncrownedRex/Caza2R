extends SceneTree

class GeneradorAislado extends Terrain3DInstanceColliders:
	var formas_prueba: Array[Dictionary] = []

	func get_collider_shapes() -> void:
		collider_instances.assign(formas_prueba)

const ESCENAS := [
	"res://Animales/Alpaca/Alpaca.tscn",
	"res://Animales/Vaca/Vaca.tscn",
	"res://Dinosaurios/Herviboros/Brontosaurio/Brontosaurio.tscn",
	"res://Dinosaurios/Herviboros/Estegosaurio/Estegosaurio.tscn",
	"res://Dinosaurios/Herviboros/Parasaurio/Parasaurio.tscn",
	"res://Dinosaurios/Herviboros/Reno/Reno.tscn",
	"res://Dinosaurios/Herviboros/Toro/Toro.tscn",
	"res://Dinosaurios/Carnivoros/Velociraptor/Velociraptor.tscn",
	"res://Enemigos/Zombie/Zombie.tscn",
	"res://Enemigos/Avispa/Avispa.tscn",
]

var comprobaciones: int = 0
var fallos: int = 0
var mundo: Node3D
var terreno: Terrain3D
var generador: Terrain3DInstanceColliders
var jugador: CharacterBody3D


func _initialize() -> void:
	_ejecutar.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func fotogramas(cantidad: int) -> void:
	for i in range(cantidad):
		await physics_frame


func colocar(criatura: Node3D, punto: Vector3, altura: float = 0.1) -> void:
	punto.y = terreno.data.get_height(punto) + altura
	criatura.global_position = punto
	if criatura is Enemigo:
		criatura.velocity = Vector3.ZERO
		criatura.punto_origen = punto
		criatura._origen_apoyado = false


func _ejecutar() -> void:
	mundo = preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	terreno = mundo.get_node("Mapa/Terrain3D")
	generador = mundo.get_node("Mapa/ColisionesVegetacion")
	jugador = mundo.get_node("Player")
	for nombre in ["Player", "Arana", "Venado", "Triceratops", "Rex"]:
		var nodo := mundo.get_node(nombre) as Node3D
		nodo.set_physics_process(false)
		nodo.global_position = Vector3(400, 100, 400)
	await fotogramas(3)
	# La malla grande se sincroniza en segundo plano; unos pocos fotogramas
	# no garantizan rutas disponibles para la primera especie de la batería.
	var inicio_navegacion := Time.get_ticks_msec()
	while NavigationServer3D.map_get_iteration_id(mundo.get_world_3d().navigation_map) < 2 and Time.get_ticks_msec() - inicio_navegacion < 15000:
		await fotogramas(6)
	comprobar(NavigationServer3D.map_get_iteration_id(mundo.get_world_3d().navigation_map) >= 2, "Navegación completa sincronizada antes de probar locomoción.")
	for ruta in ESCENAS:
		await probar_criatura(ruta)
	await probar_gigantes()
	await probar_avispa()
	mundo.free()
	await process_frame
	print("Criaturas ampliadas: %s comprobaciones, %s fallos." % [comprobaciones, fallos])
	quit(0 if fallos == 0 else 1)


func probar_criatura(ruta: String) -> void:
	var criatura := load(ruta).instantiate() as Enemigo
	comprobar(criatura != null, ruta + ": hereda Enemigo.")
	if criatura == null:
		return
	mundo.add_child(criatura)
	colocar(criatura, Vector3(-160, 0, 300))
	criatura._espera_deambulacion_restante = 100.0
	comprobar(criatura.animador != null and criatura.agente_navegacion != null and criatura.barra_vida != null, "%s: animador, navegación y vida." % criatura.name)
	for clip in [criatura.animacion_quieto, criatura.animacion_caminar, criatura.animacion_correr, criatura.animacion_atacar, criatura.animacion_morir]:
		comprobar(criatura.animador.has_animation(clip), "%s: clip real %s." % [criatura.name, clip])
	for clip in [criatura.animacion_quieto, criatura.animacion_caminar, criatura.animacion_correr]:
		comprobar(criatura.animador.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, "%s: bucle de %s." % [criatura.name, clip])
	for clip in [criatura.animacion_atacar, criatura.animacion_morir]:
		comprobar(criatura.animador.get_animation(clip).loop_mode == Animation.LOOP_NONE, "%s: acción sin bucle %s." % [criatura.name, clip])
	await fotogramas(120)
	if criatura.name == "Avispa":
		comprobar(absf(criatura.position.y - terreno.data.get_height(criatura.position) - 3.0) < 0.4, "Avispa asciende y se estabiliza a 3 m del terreno.")
	else:
		comprobar(criatura.is_on_floor() and absf(criatura.position.y - terreno.data.get_height(criatura.position)) < 0.5, "%s conserva apoyo físico sin hundir el modelo." % criatura.name)
	criatura.set_physics_process(false)
	var inicio := criatura.position
	criatura.estado = Enemigo.Estado.DEAMBULANDO
	criatura._mover_hacia(inicio + Vector3(4, 0, 0), 0.1)
	comprobar(Vector2(criatura.velocity.x, criatura.velocity.z).length() > 0.0, "%s se desplaza y usa locomoción." % criatura.name)
	comprobar(criatura.animador.current_animation == criatura.animacion_caminar, "%s reproduce Walk/Fly al caminar." % criatura.name)
	criatura.animador.advance(0.1)
	var posicion_clip := criatura.animador.current_animation_position
	criatura._reproducir_animacion(criatura.animacion_caminar)
	comprobar(is_equal_approx(posicion_clip, criatura.animador.current_animation_position), "%s no reinicia locomoción por fotograma." % criatura.name)
	colocar(jugador, criatura.position + Vector3(0, 0, 4))
	if criatura.is_in_group("CriaturaPasiva"):
		root.get_node("SistemaRuido").call("emitir", jugador, 8.0)
		criatura._actualizar_objetivo(0.1)
		criatura._actualizar_comportamiento(0.1)
		comprobar(criatura.objetivo == jugador and criatura.animador.current_animation == criatura.get("animacion_huir"), "%s huye del ruido usando Gallop." % criatura.name)
	elif criatura.is_in_group("DinosaurioNeutral"):
		criatura._actualizar_objetivo(0.1)
		comprobar(criatura.objetivo == null, "%s permanece neutral sin provocación." % criatura.name)
		criatura.call("recibir_danio_desde", 1.0, jugador)
		comprobar(criatura.objetivo == jugador, "%s se defiende al recibir daño." % criatura.name)
	else:
		criatura._actualizar_objetivo(0.1)
		comprobar(criatura.objetivo == jugador, "%s detecta al jugador y es hostil." % criatura.name)
	if not criatura.is_in_group("CriaturaPasiva"):
		criatura.objetivo = jugador
		criatura._iniciar_ataque()
		comprobar(criatura.animador.current_animation == criatura.animacion_atacar, "%s reproduce Attack." % criatura.name)
		criatura._actualizar_ataque(criatura._duracion_ataque + 0.01)
		comprobar(not criatura._ataque_en_curso, "%s termina su ataque." % criatura.name)
	jugador.position = Vector3(400, 100, 400)
	var botin_antes := contar_botin()
	var vida := criatura.vida_actual
	comprobar(criatura.recibir_danio(1.0) == 1.0 and criatura.vida_actual == vida - 1.0, "%s recibe daño." % criatura.name)
	criatura.recibir_danio(criatura.vida_maxima)
	criatura.recibir_danio(criatura.vida_maxima)
	comprobar(criatura.estado == Enemigo.Estado.MUERTO and criatura.animador.current_animation == criatura.animacion_morir, "%s muere con su clip real." % criatura.name)
	comprobar(contar_botin() - botin_antes == criatura.tabla_botin.cantidad_total, "%s genera su recompensa una sola vez." % criatura.name)
	criatura._tiempo_cadaver = 0.01
	criatura._physics_process(0.02)
	comprobar(criatura.is_queued_for_deletion(), "%s elimina el cadáver por el flujo compartido." % criatura.name)
	await process_frame


func contar_botin() -> int:
	var cantidad := 0
	for nodo in mundo.get_children():
		if nodo is RecursoMundo:
			cantidad += 1
	return cantidad


func probar_gigantes() -> void:
	var ejemplos: Array[Enemigo] = []
	for ruta in ["res://Dinosaurios/Carnivoros/Rex/Rex.tscn", "res://Dinosaurios/Herviboros/Triceratops/Triceratops.tscn", ESCENAS[2], ESCENAS[3]]:
		var criatura := load(ruta).instantiate() as Enemigo
		mundo.add_child(criatura)
		criatura.set_physics_process(false)
		colocar(criatura, Vector3(-160, 0, 300))
		ejemplos.append(criatura)
		comprobar(criatura.atraviesa_obstaculos_ambientales, "%s tiene la capacidad exclusiva activa." % criatura.name)
		comprobar(criatura.agente_navegacion.get_navigation_map() != mundo.get_world_3d().navigation_map, "%s usa rutas sin vegetación en un mapa independiente." % criatura.name)
		comprobar(criatura.get_collision_mask_value(1), "%s conserva la máscara del suelo, jugador y combate." % criatura.name)
	# Barrer los cuerpos reales contra las formas de árbol y roca del catálogo,
	# en un sector aislado, para comprobar el resultado físico de las excepciones.
	var plantillas := generador.extract_collider_shapes()
	for id in [0, 8]:
		var eje: Vector3 = plantillas[id][0].transform.origin
		var inicio_barrido := Vector3(2000 + eje.x, 1000.1, eje.z - 45)
		var cuerpo := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(cuerpo, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_set_collision_layer(cuerpo, 1)
		PhysicsServer3D.body_set_state(cuerpo, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, Vector3(2000, 1000, 0)))
		for entrada in plantillas[id]:
			PhysicsServer3D.body_add_shape(cuerpo, entrada.shape.get_rid(), entrada.transform)
		PhysicsServer3D.body_set_space(cuerpo, mundo.get_world_3d().space)
		generador.bodies.append(cuerpo)
		for criatura in ejemplos:
			generador.configurar_excepciones(criatura, true)
		await fotogramas(2)
		for criatura in ejemplos:
			criatura.position = inicio_barrido
			comprobar(criatura.move_and_collide(Vector3(0, 0, 90), true) == null, "%s atraviesa físicamente el asset ambiental %s." % [criatura.name, id])
			criatura.atraviesa_obstaculos_ambientales = false
			comprobar(criatura.move_and_collide(Vector3(0, 0, 90), true) != null, "%s vuelve a chocar con el asset %s al desactivar la capacidad." % [criatura.name, id])
			criatura.atraviesa_obstaculos_ambientales = true
			criatura.position = Vector3(2100, 1000, 0)
		for normal in [jugador, mundo.get_node("Venado")]:
			normal.position = inicio_barrido
			await fotogramas(1)
			var bloqueo := false
			for paso in range(180):
				if normal.move_and_collide(Vector3(0, 0, 0.5)) != null:
					bloqueo = true
					break
			comprobar(bloqueo, "%s conserva bloqueo físico contra el asset %s." % [normal.name, id])
			normal.position = Vector3(400, 100, 400)
	var referencia := generador.collider_instances[0]
	var centro: Vector3 = referencia.transform.origin
	# El mismo cuerpo/forma/transformación del generador bloquea a todos salvo gigantes.
	var forma := SphereShape3D.new()
	forma.radius = 0.3
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.transform.origin = centro
	consulta.collision_mask = 1
	comprobar(not mundo.get_world_3d().direct_space_state.intersect_shape(consulta).is_empty(), "Los obstáculos ambientales siguen activos globalmente.")
	var gigante := ejemplos[0]
	gigante.atraviesa_obstaculos_ambientales = false
	comprobar(gigante.agente_navegacion.navigation_layers == 1, "Deshabilitar la capacidad restaura rutas normales.")
	gigante.atraviesa_obstaculos_ambientales = true
	generador.generate_instance_collisions()
	comprobar(not generador.bodies.is_empty(), "Regenerar conserva los cuerpos ambientales.")
	# Ejecutar la regeneración real del generador en un sector aislado y barrer
	# de nuevo. No basta con comprobar una bandera o la lista de grupos.
	var aislado := GeneradorAislado.new()
	configurar_generador_aislado(aislado, plantillas[0])
	mundo.add_child(aislado)
	for repeticion in range(2):
		aislado.generate_instance_collisions()
		await fotogramas(2)
		for criatura in ejemplos:
			var eje: Vector3 = plantillas[0][0].transform.origin
			criatura.position = Vector3(2200 + eje.x, 1000.1, eje.z - 45)
			comprobar(criatura.move_and_collide(Vector3(0, 0, 90), true) == null, "%s atraviesa las formas tras generación %s." % [criatura.name, repeticion])
			criatura.position = Vector3(2300, 1000, 0)
		var eje: Vector3 = plantillas[0][0].transform.origin
		gigante.position = Vector3(2200 + eje.x, 1000.1, eje.z - 45)
		gigante.atraviesa_obstaculos_ambientales = false
		comprobar(gigante.move_and_collide(Vector3(0, 0, 90), true) != null, "La forma regenerada %s bloquea al desactivar la capacidad." % repeticion)
		gigante.atraviesa_obstaculos_ambientales = true
		gigante.position = Vector3(2300, 1000, 0)
	var terreno_prueba := aislado.terrain
	aislado.free()
	terreno_prueba.free()
	for criatura in ejemplos:
		criatura.free()
	await fotogramas(2)


func configurar_generador_aislado(aislado: GeneradorAislado, plantillas: Array) -> void:
	aislado.on_ready = false
	aislado.terrain = Terrain3D.new()
	for plantilla in plantillas:
		var copia: Dictionary = plantilla.duplicate()
		copia.transform.origin += Vector3(2200, 1000, 0)
		aislado.formas_prueba.append(copia)


func probar_avispa() -> void:
	var avispa := load(ESCENAS[9]).instantiate() as Enemigo
	mundo.add_child(avispa)
	colocar(avispa, Vector3(-160, 0, 300), 3.0)
	avispa._espera_deambulacion_restante = 100.0
	var minimo := INF
	var maximo := -INF
	for i in range(180):
		await physics_frame
		var altura := avispa.position.y - terreno.data.get_height(avispa.position)
		minimo = minf(minimo, altura)
		maximo = maxf(maximo, altura)
	comprobar(minimo > 2.5 and maximo < 3.5 and maximo - minimo > 0.08, "Avispa oscila suavemente alrededor de 3 m.")
	comprobar(avispa.animador.current_animation == avispa.animacion_quieto, "Fly se mantiene en reposo vivo.")
	colocar(jugador, avispa.position + Vector3(0, 0, 6))
	var vida_anterior: float = jugador.estadisticas.vida_actual
	await fotogramas(150)
	comprobar(jugador.estadisticas.vida_actual < vida_anterior, "Avispa detecta, lanza el proyectil compartido y daña al jugador.")
	colocar(jugador, avispa.position + Vector3(0, 0, 15))
	avispa.punto_origen = avispa.position
	var inicio := avispa.position
	await fotogramas(120)
	comprobar(avispa.position.distance_to(inicio) > 1.0, "Avispa persigue horizontalmente a un objetivo fuera del alcance de proyectil.")
	comprobar(absf(avispa.position.y - terreno.data.get_height(avispa.position) - 3.0) < 0.5, "Avispa conserva altura durante el desplazamiento.")
	avispa.set_physics_process(false)
	avispa.objetivo = jugador
	avispa._iniciar_ataque()
	avispa._actualizar_altura(0.1)
	comprobar(avispa.animador.current_animation == avispa.animacion_atacar, "El vuelo vertical no interrumpe Attack.")
	avispa.recibir_danio(avispa.vida_maxima)
	await fotogramas(15)
	avispa._physics_process(0.1)
	comprobar(avispa.animador.current_animation == avispa.animacion_morir and not avispa._ataque_en_curso, "Die cancela el ataque y no es sobrescrito por Fly.")
	avispa.free()
	jugador.position = Vector3(400, 100, 400)
	await probar_vuelo_pendiente()


func probar_vuelo_pendiente() -> void:
	# Buscar un tramo real con desnivel y línea de vuelo libre; no simular el
	# terreno mediante una Y global ni modificar las regiones del propietario.
	var origen := Vector3.INF
	for x in range(-450, 450, 30):
		for z in range(-450, 450, 30):
			var punto := Vector3(x, 0, z)
			var altura := terreno.data.get_height(punto)
			var altura_final := terreno.data.get_height(punto + Vector3(6, 0, 0))
			if not is_finite(altura) or not is_finite(altura_final) or absf(altura_final - altura) < 0.6 or absf(altura_final - altura) > 1.5:
				continue
			var consulta := PhysicsRayQueryParameters3D.create(Vector3(x, altura + 3.8, z), Vector3(x + 6, altura_final + 3.8, z), 1)
			if mundo.get_world_3d().direct_space_state.intersect_ray(consulta).is_empty():
				origen = Vector3(x, altura + 3.0, z)
				break
		if origen.is_finite():
			break
	comprobar(origen.is_finite(), "Hay un tramo con desnivel real para verificar vuelo.")
	if not origen.is_finite():
		return
	var avispa := load(ESCENAS[9]).instantiate() as Enemigo
	mundo.add_child(avispa)
	avispa.position = origen
	avispa.set_physics_process(false)
	var error_maximo := 0.0
	var altura_inicial := terreno.data.get_height(origen)
	for i in range(180):
		await physics_frame
		avispa.velocity.x = 2.0
		avispa._actualizar_altura(1.0 / 60.0)
		avispa.move_and_slide()
		error_maximo = maxf(error_maximo, absf(avispa.position.y - terreno.data.get_height(avispa.position) - 3.0))
	comprobar(absf(terreno.data.get_height(avispa.position) - altura_inicial) > 0.5, "Avispa recorre un desnivel físico del terreno.")
	comprobar(error_maximo < 0.6, "Avispa sigue la pendiente con oscilación y altura relativa estables.")
	avispa.free()
