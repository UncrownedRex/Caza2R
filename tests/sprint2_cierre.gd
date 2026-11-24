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


func recursos_en(mundo: Node) -> Array[RecursoMundo]:
	var recursos: Array[RecursoMundo] = []
	for hijo in mundo.get_children():
		if hijo is RecursoMundo and not hijo.is_queued_for_deletion():
			recursos.append(hijo)
	return recursos


func contar_armas(mundo: Node) -> int:
	var total := 0
	for hijo in mundo.get_children():
		if hijo is ArmaBlanca or hijo is ArmaFuego:
			if not hijo.is_queued_for_deletion():
				total += 1
	return total


func _ejecutar() -> void:
	var mundo := preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	await physics_frame
	await physics_frame
	var jugador = mundo.get_node("Player")
	jugador.set_physics_process(false)
	var criaturas: Array[Enemigo] = [mundo.get_node("Arana"), mundo.get_node("Venado"), mundo.get_node("Triceratops"), mundo.get_node("Rex")]
	for criatura in criaturas:
		criatura.set_physics_process(false)

	# La araña usa un proyectil a distancia y conserva su ataque cuerpo a cuerpo.
	var arana := criaturas[0] as EnemigoArana
	arana.global_position = Vector3(100, 0.5, 100)
	jugador.global_position = Vector3(100, 0.5, 94)
	arana.objetivo = jugador
	await physics_frame
	var vida_previa: float = jugador.estadisticas.vida_actual
	arana._actualizar_comportamiento(0.016)
	comprobar(arana.estado == Enemigo.Estado.ATACANDO and get_nodes_in_group("ProyectilesEnemigos").is_empty(), "El proyectil debe esperar al instante de impacto de la animación de ataque.")
	arana._actualizar_ataque(arana._duracion_ataque * arana.fraccion_impacto_ataque + 0.01)
	var proyectiles := get_nodes_in_group("ProyectilesEnemigos")
	comprobar(proyectiles.size() == 1, "La araña debe crear un proyectil cuando el objetivo está fuera del alcance cuerpo a cuerpo.")
	if proyectiles.size() == 1:
		var proyectil := proyectiles[0] as ProyectilEnemigo
		for paso in range(10):
			if proyectil.is_queued_for_deletion():
				break
			proyectil._physics_process(0.1)
		comprobar(jugador.estadisticas.vida_actual == vida_previa - arana.dano_ataque and proyectil.is_queued_for_deletion(), "El proyectil debe causar el daño configurado una sola vez.")
	await process_frame

	# Cada muerte usa la tabla de la escena y crea objetos independientes.
	var cantidades: Array[int] = [1, 2, 6, 12]
	for indice in range(criaturas.size()):
		var criatura := criaturas[indice]
		var anteriores := recursos_en(mundo)
		var ids: Dictionary = {}
		for recurso in anteriores:
			ids[recurso.get_instance_id()] = true
		comprobar(criatura.tabla_botin != null and criatura.tabla_botin.cantidad_total == cantidades[indice], "Cada criatura debe tener la cantidad de botín configurada.")
		criatura.recibir_danio(100000.0)
		var nuevos: Array[RecursoMundo] = []
		for recurso in recursos_en(mundo):
			if not ids.has(recurso.get_instance_id()):
				nuevos.append(recurso)
		comprobar(nuevos.size() == cantidades[indice], "La muerte de %s debe generar exactamente %d unidades físicas." % [criatura.name, cantidades[indice]])
		await process_frame
		await physics_frame
		await physics_frame
		var tipos_correctos := true
		var impulsos_moderados := true
		for recurso in nuevos:
			tipos_correctos = tipos_correctos and (recurso.tipo == CatalogoRecursos.Tipo.ORO if indice == 0 else recurso.tipo in [CatalogoRecursos.Tipo.CARNE, CatalogoRecursos.Tipo.HUESO, CatalogoRecursos.Tipo.PIEL])
			impulsos_moderados = impulsos_moderados and recurso.get_parent() == mundo and recurso.linear_velocity.length() > 0.0 and recurso.linear_velocity.length() < 6.0
		comprobar(tipos_correctos and impulsos_moderados, "El botín debe usar los recursos correctos y salir con impulso moderado fuera del cadáver.")
		criatura.recibir_danio(100000.0)
		criatura._generar_botin()
		comprobar(recursos_en(mundo).size() == anteriores.size() + cantidades[indice], "El botín no debe duplicarse por daño repetido.")
		criatura._physics_process(9.9)
		comprobar(not criatura.is_queued_for_deletion(), "El cadáver debe seguir visible antes de 10 segundos.")
		criatura._physics_process(0.2)
		comprobar(criatura.is_queued_for_deletion(), "El cadáver debe eliminarse alrededor de los 10 segundos.")
		await process_frame
		comprobar(recursos_en(mundo).size() == anteriores.size() + cantidades[indice], "El botín debe permanecer tras desaparecer el cadáver.")
	var vistos: Dictionary = {}
	for sorteo in range(100):
		vistos[(load("res://Animales/Venado/botin_venado.tres") as TablaBotin).elegir_tipo()] = true
	comprobar(vistos.size() >= 2 and not vistos.has(CatalogoRecursos.Tipo.ORO), "La tabla animal debe sortear de manera independiente entre recursos válidos.")

	# Las cuatro cajas ilimitadas rellenan solo su categoría y respetan máximos.
	jugador.global_position = Vector3.ZERO
	await physics_frame
	await physics_frame
	var nombres: Array[String] = ["MunicionTirador", "MunicionAsalto", "MunicionEscopeta", "MunicionPistola"]
	for categoria in range(4):
		var caja := mundo.get_node(nombres[categoria]) as CajaMunicion
		comprobar(caja != null and caja.categoria == categoria, "Cada caja del spawn debe corresponder a su categoría.")
		jugador.global_position = caja.global_position + Vector3(0, 0, 0.4)
		await physics_frame
		await physics_frame
		comprobar(caja.jugador_en_rango == jugador, "El área de la caja debe detectar al jugador.")
		var evento := InputEventAction.new()
		evento.action = &"ui_accionar"
		evento.pressed = true
		caja._unhandled_input(evento)
		comprobar(jugador.municion.obtener(categoria) == jugador.municion.maximo(categoria), "La caja debe rellenar su reserva hasta el máximo.")
		caja._unhandled_input(evento)
		comprobar(jugador.municion.obtener(categoria) == jugador.municion.maximo(categoria) and not caja.is_queued_for_deletion(), "La caja debe permanecer y no superar el máximo.")
	comprobar(jugador.municion.maximo_tirador == 15 and jugador.municion.maximo_asalto == 200 and jugador.municion.maximo_escopeta == 30 and jugador.municion.maximo_pistola == 40, "Reservas actualizadas de fase 3; pistola y escopeta conservadas.")

	# El cargador pertenece al ejemplar; la reserva permanece en el jugador.
	comprobar(jugador.agregar_item(load("res://Objetos/Pistola/item_pistola.tres")), "Debe poder equiparse una pistola nueva.")
	var arma := jugador.objeto_equipado_actual as ArmaFuego
	var datos := arma.datos_item as ArmaFuegoData
	comprobar(datos.municion_actual == 0 and jugador.hud.texto_municion.text == "Balas: 0 / 8 | Reserva: 40", "Un arma nueva debe estar descargada aunque exista reserva.")
	arma.recargar()
	comprobar(datos.esta_recargando() and datos.cartuchos_recargando == 8 and jugador.municion.obtener(3) == 32, "La recarga debe consumir ocho cartuchos de pistola de su reserva.")
	comprobar(jugador.municion.obtener(0) == 15 and jugador.municion.obtener(1) == 200 and jugador.municion.obtener(2) == 30, "Recargar la pistola no debe consumir otras categorías.")
	datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	jugador.actualizar_hud_municion()
	datos.tiempo_entre_disparos = 0.0
	for disparo in range(3):
		datos.proximo_disparo_usec = 0
		jugador.usar_item_equipado()
	comprobar(datos.municion_actual == 5, "Tres disparos deben dejar cinco balas en el cargador.")
	var segunda := (load("res://Objetos/Pistola/Pistola.tscn") as PackedScene).instantiate() as ArmaFuego
	segunda.datos_item = load("res://Objetos/Pistola/item_pistola.tres")
	mundo.add_child(segunda)
	comprobar(segunda.datos_item != datos and segunda.datos_item.municion_actual == 0, "Dos pistolas independientes no deben compartir cargador.")
	jugador.municion.consumir(3, 29)
	comprobar((segunda.datos_item as ArmaFuegoData).iniciar_recarga(jugador.municion) and (segunda.datos_item as ArmaFuegoData).cartuchos_recargando == 3 and jugador.municion.obtener(3) == 0, "Una reserva parcial debe cargar solo los cartuchos restantes.")
	var tercera := ArmaFuegoData.new()
	comprobar(not tercera.iniciar_recarga(jugador.municion) and jugador.municion.obtener(2) == 30, "Sin munición de pistola, otra categoría no debe permitir la recarga.")
	(segunda.datos_item as ArmaFuegoData).recarga_hasta_usec = Time.get_ticks_usec() - 1
	comprobar((segunda.datos_item as ArmaFuegoData).actualizar_recarga() and (segunda.datos_item as ArmaFuegoData).municion_actual == 3, "La recarga parcial debe terminar con tres balas.")
	jugador.municion.rellenar(3)
	segunda.queue_free()
	jugador.tirar_objeto_activo()
	await process_frame
	var tirada: ArmaFuego = null
	for hijo in mundo.get_children():
		if hijo is ArmaFuego and hijo.name != "Pistola" and not hijo.is_queued_for_deletion():
			tirada = hijo
	comprobar(tirada != null and tirada.datos_item.municion_actual == 5, "Al soltar la pistola deben conservarse cinco balas.")
	if tirada != null:
		jugador.global_position = tirada.global_position + Vector3(0.35, -0.75, 0)
		for paso in range(12):
			await physics_frame
			await process_frame
			if tirada.jugador_en_rango == jugador:
				break
		comprobar(tirada.jugador_en_rango == jugador, "Jolt confirma el alcance antes de recuperar el arma soltada.")
		var recoger := InputEventAction.new()
		recoger.action = &"ui_accionar"
		recoger.pressed = true
		tirada._unhandled_input(recoger)
		await process_frame
	comprobar(jugador.objeto_equipado_actual is ArmaFuego and (jugador.objeto_equipado_actual as ArmaFuego).datos_item.municion_actual == 5, "Recoger el mismo ejemplar debe recuperar sus cinco balas.")

	# Sprint 3: las armas se transfieren a las mismas casillas de la mochila de muerte.
	jugador.agregar_item(load("res://Objetos/Bat/item_bat.tres"))
	jugador.agregar_item(load("res://Objetos/Katana/item_katana.tres"))
	var altura_suelo: float = mundo.get_node("Mapa/Terrain3D").data.get_height(Vector3(10,0,5))
	jugador.global_position = Vector3(10, altura_suelo + 0.5, 5)
	jugador.dinero = 101
	var armas_antes := contar_armas(mundo)
	var dinero_antes := recursos_en(mundo).size()
	jugador.recibir_danio(100000.0)
	comprobar(jugador.esta_muerto and jugador.dinero == 80 and contar_armas(mundo) == armas_antes, "Morir debe guardar las armas en la mochila y descontar exactamente 21 de dinero.")
	var mochila: MochilaMuerte = null
	for hijo in mundo.get_children():
		if hijo is MochilaMuerte:
			mochila = hijo
	comprobar(mochila != null and mochila.get_parent() == mundo and Vector2(mochila.global_position.x, mochila.global_position.z).distance_to(Vector2(10, 5)) < 0.01 and absf(mochila.global_position.y - altura_suelo - 0.15) < 0.3, "La mochila debe quedar sobre el relieve en el lugar exacto de muerte.")
	var dinero_suelto: RecursoMundo = null
	comprobar(mochila.inventario.obtener_item(0) is ArmaFuegoData and mochila.inventario.obtener_item(0).municion_actual == 5 and mochila.inventario.obtener_item(1).id_item == &"bat" and mochila.inventario.obtener_item(2).id_item == &"katana", "La mochila debe conservar las tres armas en sus casillas y las cinco balas.")
	for recurso in recursos_en(mundo):
		if recurso.tipo == CatalogoRecursos.Tipo.DINERO:
			dinero_suelto = recurso
	comprobar(dinero_suelto != null and dinero_suelto.cantidad == 21, "El dinero físico debe conservar el importe perdido.")
	comprobar(recursos_en(mundo).size() == dinero_antes + 1, "La muerte debe crear una sola instancia de dinero físico.")
	jugador.recibir_danio(100000.0)
	jugador.morir()
	var cantidad_mochilas := 0
	for hijo in mundo.get_children():
		if hijo is MochilaMuerte:
			cantidad_mochilas += 1
	comprobar(contar_armas(mundo) == armas_antes and recursos_en(mundo).size() == dinero_antes + 1 and cantidad_mochilas == 1, "Los eventos repetidos de muerte no deben duplicar pertenencias ni mochilas.")
	jugador._physics_process(jugador.demora_reaparicion + 0.1)
	comprobar(not jugador.esta_muerto and jugador.barra_herramientas[0] == null and is_instance_valid(mochila) and is_instance_valid(dinero_suelto) and contar_armas(mundo) == armas_antes and mochila.inventario.peso_total == 5.5, "La mochila con las armas y el dinero deben permanecer tras reaparecer.")

	mundo.queue_free()
	await process_frame
	print("Cierre sprint 2: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)
