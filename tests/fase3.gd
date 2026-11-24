extends SceneTree

var comprobaciones := 0
var fallos := 0
var mundo: Node3D
var jugador: CharacterBody3D
var gestor: CreatureSpawnManager
var dias: SistemaDias
var casa: Node3D
var solicitud := 0


func _initialize() -> void:
	ejecutar.call_deferred()


func comprobar(valor: bool, detalle: String) -> void:
	comprobaciones += 1
	if not valor:
		fallos += 1
		push_error(detalle)


func pasos(numero: int = 3) -> void:
	for i in range(numero):
		await physics_frame
		await process_frame
		comprobar(gestor.cantidad_actual() <= gestor.max_creatures, "Presupuesto respetado durante los cambios de día.")


func esperar_poblacion(dia: int = 0) -> void:
	var fin := Time.get_ticks_msec() + 180000
	var siguiente := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < fin:
		if gestor.cantidad_actual() == gestor.max_creatures and (dia == 0 or gestor.estado_poblacion().pendientes_renovacion == 0):
			return
		if Time.get_ticks_msec() > siguiente:
			print("FASE3_ESPERA dia=", dia, " ", gestor.estado_poblacion(), " búsquedas fallidas=", gestor.failed_spawn_batches)
			siguiente += 15000
		await physics_frame
	comprobar(false, "Población/renovación incompleta: " + str(gestor.estado_poblacion()))


func ejecutar() -> void:
	root.size = Vector2i(1280, 720)
	mundo = (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	gestor = mundo.get_node("SpawnCriaturas")
	gestor.max_creatures = 12
	gestor.random_seed = 20261121
	gestor.get_node("CreatureActivationManager").activation_distance = 0
	gestor.get_node("CreatureActivationManager").deactivation_distance = 0
	root.add_child(mundo)
	current_scene = mundo
	jugador = mundo.get_node("Player")
	dias = mundo.get_node("SistemaDias")
	casa = mundo.get_node("Pueblo/CasaDelCazador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	await pasos(5)
	comprobar(dias.dia_actual == 1 and dias.estadisticas_actuales().bajas == 0, "Nueva partida comienza en Día 1.")
	comprobar(jugador.municion.reservas == [0, 0, 0, 0], "Las reservas empiezan vacías; las capacidades no son munición gratuita.")
	comprobar(jugador.municion.maximo(0) == 15 and jugador.municion.maximo(1) == 200 and jugador.municion.maximo(2) == 30 and jugador.municion.maximo(3) == 40, "Reservas canónicas 15/200/30/40.")
	await esperar_poblacion()
	gestor.enabled = false
	await probar_zonas()
	await probar_armas()
	await probar_dias()
	await probar_limpieza()
	print("FASE3_POBLACION ", gestor.estado_poblacion())
	jugador.cerrar_interfaz()
	mundo.free()
	await process_frame
	comprobar(get_nodes_in_group("SistemaDias").is_empty(), "El sistema diario pertenece a la sesión; no queda como autoload huérfano.")
	print("Fase 3: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	root.get_node("Sesion").salir(1 if fallos else 0)


func ruta(origen: Vector3, destino: Vector3, mapa: RID, capas: int = 1) -> PackedVector3Array:
	var consulta := NavigationPathQueryParameters3D.new()
	consulta.map = mapa
	consulta.navigation_layers = capas
	consulta.start_position = origen
	consulta.target_position = destino
	consulta.path_search_max_polygons = 65536
	var resultado := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(consulta, resultado)
	return resultado.path


func probar_zonas() -> void:
	comprobar(gestor.zonas.size() == 3, "Tres zonas de peligro configuradas sobre el mismo mapa.")
	var cantidades := {}
	for entrada in gestor._registro.values():
		var criatura: Enemigo = entrada.criatura
		var zona: ZonaPeligro = entrada.zona
		cantidades[zona.id_zona] = cantidades.get(zona.id_zona, 0) + 1
		comprobar(zona.contiene(criatura.global_position, entrada.radio) and zona.peso(entrada.especie) > 0, "La criatura nace con toda su huella en su zona y catálogo.")
		comprobar(not ZonaSegura.protegida(self, criatura.global_position, entrada.radio), "Ninguna criatura nace dentro del pueblo/castillo seguro.")
		comprobar(Vector2(criatura.global_position.x - jugador.position.x, criatura.global_position.z - jugador.position.z).length() >= gestor.min_player_distance + entrada.radio, "Separación física del jugador.")
		var region: NavigationRegion3D = gestor.giant_navigation_region if criatura.atraviesa_obstaculos_ambientales else gestor.navigation_region
		var destino := NavigationServer3D.region_get_closest_point(region.get_rid(), criatura.global_position)
		var ida := ruta(jugador.position, destino, region.get_navigation_map(), region.navigation_layers)
		var vuelta := ruta(destino, jugador.position, region.get_navigation_map(), region.navigation_layers)
		comprobar(ida.size() > 1 and ida[-1].distance_to(destino) < 2 and vuelta.size() > 1, "Encuentro accesible desde el pueblo y ruta de regreso, también gigantes.")
		var paseo := destino + Vector3(4, 0, 0)
		paseo = NavigationServer3D.region_get_closest_point(region.get_rid(), paseo)
		comprobar(ruta(destino, paseo, region.get_navigation_map(), region.navigation_layers).size() > 1, "Recorrido local navegable en la zona.")
	comprobar(cantidades.size() == 3 and cantidades.values().min() >= 3, "Las tres zonas contienen encuentros reales con presupuesto repartido.")
	for zona in gestor.zonas:
		var vistas := {}
		for i in range(1000):
			var especie := gestor.seleccionar_especie(zona)
			vistas[especie.id_especie] = true
			if zona.peso(especie) <= 0:
				comprobar(false, "Especie fuera de catálogo zonal.")
		comprobar(not vistas.is_empty(), "Sorteo zonal operativo: " + zona.nombre)
		if zona.dificultad == 1:
			comprobar(not vistas.has(&"rex") and not vistas.has(&"velociraptor") and not vistas.has(&"avispa"), "Zona baja excluye depredadores más peligrosos.")
		if zona.dificultad == 3:
			comprobar(vistas.has(&"rex") and vistas.has(&"velociraptor") and vistas.has(&"avispa"), "Zona alta incorpora Rex, Velociraptor y Avispa.")


func recoger_recurso(objeto: RecursoMundo) -> void:
	jugador.cerrar_interfaz()
	jugador.global_position = Vector3(-160, 0.1, 340)
	jugador._sincronizar_soporte_camara()
	objeto.freeze = true
	objeto.global_position = jugador.camera_3d.global_position + Vector3(0, 0, -1.2)
	await pasos()
	jugador.camera_3d.look_at(objeto.get_node("CollisionShape3D").global_position)
	comprobar(jugador.interaccion.obtener_objetivo() == objeto, "El rayo real selecciona el botín.")
	comprobar(objeto.recoger(jugador) and not objeto.recoger(jugador), "Recogida confirmada exactamente una vez.")
	await pasos()


func comerciar(nombre: String, id: StringName, venta: bool, cantidad: int = 1) -> String:
	jugador.cerrar_interfaz()
	var puesto := mundo.get_node(nombre) as Comerciante
	jugador.global_position = puesto.position + Vector3(-1.1 if nombre == "Granjero" else 1.1, 0.05, 0.6)
	puesto.abrir(jugador)
	await create_timer(0.35).timeout
	solicitud += 1
	return jugador.comercio.operar(puesto, id, cantidad, venta, solicitud)


func dormir() -> void:
	jugador.cerrar_interfaz()
	jugador.global_position = casa.global_position + Vector3(1, 0, 0)
	casa.abrir(jugador)
	comprobar(jugador.interfaz_activa == jugador.ui_casa, "Descanso se abre en la casa existente.")
	jugador.ui_casa.dormir.pressed.emit()
	comprobar(jugador.ui_casa.resumen_visible and not jugador.ui_casa.dormir.visible, "Descanso muestra resumen y retira la acción de dormir.")


func probar_dias() -> void:
	var criatura: Enemigo = gestor.criaturas_registradas()[0]
	var camara_inicial: Transform3D = jugador.camera_3d.transform
	# Un disparo real del arma compartida debe alcanzar a la criatura generada.
	jugador.agregar_item(load("res://Objetos/Rifle/item_rifle.tres"))
	var arma := jugador.objeto_equipado_actual as ArmaFuego
	var datos := arma.datos_item as ArmaFuegoData
	var entrada: Dictionary = gestor._registro[criatura.get_instance_id()]
	var perfil := gestor.obtener_perfil(entrada.especie)
	var centro: Vector3 = Transform3D(criatura.global_basis.orthonormalized(), criatura.global_position) * perfil.formas[0].transform.origin
	var despejado := false
	for direccion in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
		var origen: Vector3 = centro + direccion * (float(perfil.radio) + 2.0)
		var consulta := PhysicsRayQueryParameters3D.create(origen, centro)
		consulta.exclude = [jugador.get_rid(), arma.get_rid()]
		var impacto := criatura.get_world_3d().direct_space_state.intersect_ray(consulta)
		if not impacto.is_empty() and impacto.collider == criatura:
			jugador.camera_3d.global_position = origen
			jugador.camera_3d.look_at(centro)
			despejado = true
			break
	comprobar(despejado, "Línea de tiro real despejada hacia una criatura generada.")
	jugador.municion.rellenar(0)
	for disparo in range(15):
		if criatura.estado == Enemigo.Estado.MUERTO:
			break
		if datos.esta_recargando():
			datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
			datos.actualizar_recarga()
		if datos.municion_actual == 0:
			datos.municion_actual = 1
		datos.proximo_disparo_usec = 0
		jugador.usar_item_equipado()
	comprobar(criatura.estado == Enemigo.Estado.MUERTO, "Combate: el arma real elimina la criatura y genera su botín.")
	criatura.recibir_danio_desde(100000, jugador)
	jugador.camera_3d.transform = camara_inicial
	jugador._sincronizar_soporte_camara()
	comprobar(dias.estadisticas_actuales().bajas == 1, "Baja real del jugador contada una vez, nunca por cadáveres existentes.")
	var otro: Enemigo = gestor.criaturas_registradas()[1]
	otro.recibir_danio_desde(100000, gestor.criaturas_registradas()[2])
	comprobar(dias.estadisticas_actuales().bajas == 1, "Caza entre criaturas no da bajas al jugador.")
	var recurso: RecursoMundo
	for hijo in mundo.get_children():
		if hijo is RecursoMundo and hijo.tipo != CatalogoRecursos.Tipo.DINERO:
			recurso = hijo
			break
	comprobar(recurso != null, "La criatura derrotada dejó botín físico real.")
	var id := recurso.datos_item.id_item
	await recoger_recurso(recurso)
	comprobar(dias.estadisticas_actuales().botin.get(id, 0) == 1, "Botín registrado al recoger y no al consultar inventario.")
	var precio: int = 0
	var item: ItemData = jugador.inventario.obtener_item(3)
	precio = item.precio
	comprobar((await comerciar("Granjero", id, true)).is_empty(), "Venta real del botín recogido.")
	comprobar((await comerciar("Granjero", &"pierna_pollo", false)).is_empty(), "Compra real de suministros.")
	var antes := dias.estadisticas_actuales()
	comprobar(not (await comerciar("Granjero", id, true, 23)).is_empty() and dias.estadisticas_actuales() == antes, "Transacción fallida no altera el resumen.")
	jugador.cerrar_interfaz()
	comprobar(dias.descansar(jugador, casa, 1).is_empty(), "No se puede dormir desde comercio/cualquier lugar.")
	var pertenencias: Array = jugador.inventario.items
	var saldo: int = jugador.dinero
	var reservas: Array = jugador.municion.reservas.duplicate()
	# Cofre de muerte independiente con un ejemplar pendiente de recuperar.
	var mochila := (load("res://Objetos/Mochila/Mochila.tscn") as PackedScene).instantiate() as MochilaMuerte
	mundo.add_child(mochila)
	mochila.position = Vector3(-160, 0.15, 340)
	mochila.inventario.agregar_item(load("res://Objetos/Pistola/item_pistola.tres"))
	var guardado := mochila.inventario.obtener_item(0)
	await dormir()
	var resumen := dias.ultimo_resumen.duplicate(true)
	comprobar(resumen.dia == 1 and resumen.nuevo_dia == 2 and resumen.bajas == 1 and resumen.botin.get(id) == 1 and resumen.ingresos == precio and resumen.gastos == 10, "Resumen del Día 1 refleja solo eventos reales, aunque se vendió el botín.")
	comprobar(dias.dia_actual == 2 and dias.estadisticas_actuales().bajas == 0 and dias.estadisticas_actuales().botin.is_empty() and dias.estadisticas_actuales().ingresos == 0, "Día 2 comienza con acumuladores vacíos.")
	for i in range(8):
		jugador.ui_casa.dormir.pressed.emit()
	comprobar(dias.dia_actual == 2 and dias.ultimo_resumen == resumen and dias.descansar(jugador, casa, 1).is_empty(), "Clics repetidos y solicitud antigua no avanzan otro día.")
	comprobar(jugador.inventario.items == pertenencias and jugador.dinero == saldo and jugador.municion.reservas == reservas, "Dormir conserva inventario, saldo, equipo y reservas.")
	comprobar(is_instance_valid(mochila) and mochila.inventario.obtener_item(0) == guardado, "Mochila recuperable conserva su ejemplar tras cambiar día.")
	if "--capturas" in OS.get_cmdline_user_args():
		await capturar_paneles()
	jugador.cerrar_interfaz()
	gestor.enabled = true
	# Conservar 100/110 m reales también durante la renovación.
	gestor.activation_manager.activation_distance = 100
	gestor.activation_manager.deactivation_distance = 110
	# Simular alejarse del entorno del refugio para renovar también encuentros
	# que permanecen cerca y que no deben desaparecer ante el jugador.
	jugador.position = Vector3(2000, 100, 2000)
	await esperar_poblacion(2)
	gestor.enabled = false
	comprobar(gestor.estado_poblacion().vivas > 0 and gestor.estado_poblacion().pendientes_renovacion == 0, "Día 2 tiene nuevos encuentros sin acumular entidades.")
	var segunda: Enemigo
	for viva in gestor.criaturas_registradas():
		if viva.estado != Enemigo.Estado.MUERTO:
			segunda = viva
			break
	segunda.recibir_danio_desde(100000, jugador)
	var nuevo := CatalogoRecursos.escena(CatalogoRecursos.Tipo.ORO).instantiate() as RecursoMundo
	mundo.add_child(nuevo)
	await recoger_recurso(nuevo)
	# Soltar y volver a recoger el mismo ejemplar no es botín nuevo.
	var datos_oro: ItemData = jugador.inventario.obtener_item(3)
	jugador.inventario.quitar_item(3)
	var soltado := GeneradorObjetos.crear(datos_oro.escena_mundo, mundo, jugador.position, Vector3.ZERO, datos_oro) as RecursoMundo
	await recoger_recurso(soltado)
	comprobar(dias.estadisticas_actuales().botin.get(&"oro") == 1, "Soltar y recoger no duplica botín diario.")
	var dinero := CatalogoRecursos.escena(CatalogoRecursos.Tipo.DINERO).instantiate() as RecursoMundo
	dinero.cantidad = 7
	mundo.add_child(dinero)
	await recoger_recurso(dinero)
	comprobar(dias.estadisticas_actuales().recuperado == 7 and dias.estadisticas_actuales().ingresos == 0, "La recuperación monetaria se separa de ingresos y botín.")
	comprobar((await comerciar("Granjero", &"oro", true)).is_empty(), "Día 2 vende oro.")
	comprobar((await comerciar("Granjero", &"pierna_pollo", false)).is_empty(), "Día 2 compra otro suministro.")
	await dormir()
	resumen = dias.ultimo_resumen
	comprobar(dias.dia_actual == 3 and resumen.dia == 2 and resumen.bajas == 1 and resumen.botin == {&"oro": 1} and resumen.ingresos == 40 and resumen.gastos == 10 and resumen.recuperado == 7, "Día 3: segundo resumen independiente del Día 1.")
	comprobar(is_instance_valid(mochila) and mochila.inventario.obtener_item(0) == guardado, "Dos descansos conservan pertenencias recuperables.")
	jugador.cerrar_interfaz()
	jugador.global_position = mochila.position + Vector3(0, 0, 1)
	jugador._sincronizar_soporte_camara()
	jugador.camera_3d.look_at(mochila.global_position)
	await pasos()
	var antes_recuperar := dias.estadisticas_actuales()
	jugador.abrir_mochila_muerte(mochila)
	comprobar(mochila.recuperar(0, jugador) and jugador.inventario.items.has(guardado), "La pertenencia puede recuperarse después de dos descansos conservando su ejemplar.")
	comprobar(dias.estadisticas_actuales() == antes_recuperar and is_instance_valid(mochila), "Recuperación no añade botín ni elimina la mochila vacía.")
	# Coalescer muchos cambios mientras aún quedan encuentros de días anteriores.
	gestor.renovar_encuentros(4)
	gestor.renovar_encuentros(5)
	gestor.renovar_encuentros(5)
	comprobar(gestor.estado_poblacion().pendientes_renovacion <= gestor.cantidad_actual(), "Renovación repetida no crea una segunda cola de actores.")
	jugador.cerrar_interfaz()
	gestor.enabled = true
	jugador.position = Vector3(2000, 100, 2000)
	await esperar_poblacion(5)
	gestor.enabled = false
	comprobar(dias.estadisticas_actuales().bajas == 0 and dias.estadisticas_actuales().ingresos == 0, "Retirar vivos por renovación no concede bajas ni dinero.")


func probar_armas() -> void:
	var camara_inicial: Transform3D = jugador.camera_3d.transform
	jugador.agregar_item(load("res://Objetos/Rifle/item_rifle.tres"))
	var arma := jugador.objeto_equipado_actual as ArmaFuego
	var datos := arma.datos_item as ArmaFuegoData
	comprobar(datos.capacidad_cargador == 1, "Rifle de una sola bala por recarga.")
	jugador.municion.rellenar(0)
	comprobar(datos.iniciar_recarga(jugador.municion) and datos.cartuchos_recargando == 1 and jugador.municion.obtener(0) == 14 and not datos.puede_disparar(), "Carga una bala de las quince y bloquea el disparo incompleto.")
	datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	datos.actualizar_recarga()
	jugador.camera_3d.global_position = Vector3(-160, 8, 310)
	jugador.camera_3d.look_at(Vector3(-160, 8, 250))
	jugador.mira_telescopica.establecer_apuntado(true)
	var centro := arma.punto_apuntado_pantalla()
	comprobar(centro.x < root.size.x * 0.5 and is_equal_approx(jugador.camera_3d.fov, 18), "Retícula ligeramente a la izquierda con zoom intacto.")
	for distancia in [5.0, 30.0, 120.0]:
		var destino: Vector3 = jugador.camera_3d.global_position + arma.direccion_apuntado() * distancia
		comprobar(jugador.camera_3d.unproject_position(destino).distance_to(centro) < 0.02, "Retícula y dirección real coinciden a %s metros." % distancia)
		var receptor := StaticBody3D.new()
		var colision := CollisionShape3D.new()
		var forma := SphereShape3D.new()
		forma.radius = 0.05
		colision.shape = forma
		receptor.add_child(colision)
		mundo.add_child(receptor)
		receptor.position = destino
		await pasos(2)
		arma._actualizar_orientacion()
		comprobar(arma.global_basis.x.normalized().dot(arma.direccion_apuntado()) > 0.9999, "Orientación del rifle sigue la referencia real.")
		var consulta := PhysicsRayQueryParameters3D.create(jugador.camera_3d.global_position, destino + arma.direccion_apuntado())
		consulta.exclude = [jugador.get_rid(), arma.get_rid()]
		var impacto := arma.get_world_3d().direct_space_state.intersect_ray(consulta)
		comprobar(not impacto.is_empty() and impacto.collider == receptor, "El rayo alcanza un blanco de 10 cm a %s m." % distancia)
		arma._disparar_rayo(datos)
		var balas := get_nodes_in_group("BalasVisuales")
		comprobar(not balas.is_empty() and balas[-1].destino.distance_to(destino) < 0.06, "El disparo real y la bala visual terminan en el blanco.")
		receptor.free()
	jugador.mira_telescopica.cancelar()
	comprobar(arma.direccion_apuntado().dot(-jugador.camera_3d.global_basis.z.normalized()) > 0.9999, "Sin zoom se restaura el disparo central.")
	jugador.inventario.quitar_item(0)
	jugador.camera_3d.transform = camara_inicial
	jugador._sincronizar_soporte_camara()
	# Preparar estadísticas económicas sin efectos de las pruebas de armas.


func capturar_paneles() -> void:
	for resolucion in [Vector2i(800, 600), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolucion
		await pasos(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/fase3-resumen-%dx%d.png" % [resolucion.x, resolucion.y])
		comprobar(jugador.ui_casa.dormir.get_parent().size.x <= resolucion.x and jugador.ui_casa.dormir.get_parent().size.y <= resolucion.y, "Panel de resumen dentro del viewport.")
	root.size = Vector2i(1280, 720)


func probar_limpieza() -> void:
	var bala := (load("res://Objetos/Bala.tscn") as PackedScene).instantiate() as Bala
	mundo.add_child(bala)
	bala.iniciar(Vector3(0, 100, 0), Vector3(0, 100, -400))
	var proyectil := (load("res://Enemigos/ProyectilEnemigo.tscn") as PackedScene).instantiate() as ProyectilEnemigo
	mundo.add_child(proyectil)
	proyectil.iniciar(Vector3(0, 100, 0), Vector3(0, 100, -20), null, 10)
	await create_timer(2).timeout
	comprobar(not is_instance_valid(bala) and not is_instance_valid(proyectil), "Balas visuales y proyectiles fuera del combate se liberan por vida/alcance existentes.")
	comprobar(jugador.ui_casa._alcance.is_stopped() and jugador.ui_comercio._alcance.is_stopped(), "Paneles ocultos no ejecutan consultas periódicas de alcance.")
