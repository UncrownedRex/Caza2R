extends SceneTree

var comprobaciones: int = 0
var fallos: int = 0
var mundo: Node3D
var jugador: CharacterBody3D


func _initialize() -> void:
	_ejecutar.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func pasos(cantidad: int = 2) -> void:
	for paso in range(cantidad):
		await physics_frame
		await process_frame


func accion(nombre: StringName) -> void:
	for pulsado in [true, false]:
		var evento := InputEventAction.new()
		evento.action = nombre
		evento.pressed = pulsado
		Input.parse_input_event(evento)
		Input.flush_buffered_events()


func vaciar() -> void:
	for indice in range(23):
		jugador.inventario.quitar_item(indice)
	jugador.cambiar_slot_activo(0)


func apuntar(objetivo: Node3D) -> void:
	jugador.camera_3d.look_at(objetivo.global_position, Vector3.UP)


func recurso(tipo: CatalogoRecursos.Tipo, distancia: float = 1.2) -> RecursoMundo:
	var objeto := CatalogoRecursos.escena(tipo).instantiate() as RecursoMundo
	objeto.freeze = true
	mundo.add_child(objeto)
	objeto.global_position = jugador.camera_3d.global_position + Vector3.FORWARD * distancia
	apuntar(objeto)
	return objeto


func _ejecutar() -> void:
	root.size = Vector2i(1152, 720)
	mundo = Node3D.new()
	root.add_child(mundo)
	current_scene = mundo
	var suelo := StaticBody3D.new()
	var colision := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(100, 1, 100)
	colision.shape = caja
	suelo.add_child(colision)
	mundo.add_child(suelo)
	suelo.position.y = -0.5
	jugador = (load("res://Personajes/Player/player.tscn") as PackedScene).instantiate()
	mundo.add_child(jugador)
	await pasos(4)
	jugador.set_physics_process(false)
	jugador.set_process(false)
	await _probar_inventario()
	await _probar_movimiento()
	await _probar_recogida()
	await _probar_arma_guardada()
	await _probar_muerte()
	await _probar_dispersion()
	mundo.queue_free()
	await process_frame
	print("Inventario sprint 3: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	root.get_node("Sesion").salir(1 if fallos else 0)


func _probar_inventario() -> void:
	var inventario: Inventario = jugador.inventario
	var ui: Control = jugador.ui_inventario
	var bat := load("res://Objetos/Bat/item_bat.tres") as ItemData
	var katana := load("res://Objetos/Katana/item_katana.tres") as ItemData
	var pistola := load("res://Objetos/Pistola/item_pistola.tres") as ArmaFuegoData
	comprobar(inventario.items.size() == 23 and inventario.peso_total == 0.0, "Debe haber 23 casillas inicialmente vacías.")
	comprobar(bat.peso == 2.0 and katana.peso == 2.5 and pistola.peso == 1.0, "Los pesos de las tres armas deben coincidir con el sprint.")
	comprobar(jugador.hud.texto_peso.text == "Peso: 0 / 30 kg" and jugador.hud.barra_peso.max_value == 30, "El HUD debe iniciar vacío con máximo 30 kg.")
	var color: Color = jugador.hud.barra_peso.get_theme_stylebox("fill").bg_color
	comprobar(color.r > 0.8 and color.g > 0.6 and color.b < 0.3, "La barra de peso debe ser amarilla.")
	accion(&"ui_inventario")
	await pasos()
	comprobar(ui.visible and jugador.interfaz_activa == ui and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "I debe abrir el panel y liberar el cursor.")
	comprobar(ui.panel_jugador.get_node("Mochila").get_child_count() == 20 and ui.panel_jugador.get_node("BarraRapida").get_child_count() == 3, "La cuadrícula debe mostrar 20 casillas y tres espacios rápidos.")
	accion(&"ui_inventario")
	comprobar(not ui.visible and jugador.controles_juego_habilitados(), "I debe cerrar y restaurar los controles.")
	if DisplayServer.get_name() != "headless":
		comprobar(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Cerrar debe capturar el ratón en una ventana real.")
	accion(&"ui_inventario")
	accion(&"ui_cancel")
	comprobar(not ui.visible and jugador.controles_juego_habilitados(), "Escape también debe cerrar el inventario.")
	var pesos := [1.0, 0.5, 0.5, 1.0]
	for tipo in range(4):
		var datos := CatalogoRecursos.datos(tipo)
		comprobar(datos.peso == pesos[tipo] and datos.icono != null and datos.escena_mundo != null, "Cada recurso debe tener peso, icono y escena física.")
		comprobar(inventario.agregar_item(datos) == 3 + tipo, "Cada recurso debe ocupar una casilla de mochila.")
	comprobar(inventario.peso_total == 3.0 and inventario.obtener_item(0) == null, "Los recursos no deben equiparse en la barra rápida.")
	var copia := inventario.items
	copia[3] = null
	comprobar(inventario.obtener_item(3) != null, "Modificar la vista del inventario no debe saltarse su API.")
	comprobar(not inventario.mover_item(3, 0), "Un recurso no puede trasladarse a equipamiento.")
	jugador.agregar_item(bat)
	var ejemplar := inventario.obtener_item(0)
	comprobar(ejemplar != bat and jugador.objeto_equipado_actual.datos_item == ejemplar, "La mano debe representar el mismo ejemplar con datos propios.")
	comprobar(inventario.peso_total == 5.0, "Equipar no debe contar el arma dos veces.")
	accion(&"ui_inventario")
	ui._pulsar_casilla(0, false)
	ui._pulsar_casilla(8, false)
	comprobar(inventario.obtener_item(8) == ejemplar and jugador.objeto_equipado_actual == null and inventario.peso_total == 5.0, "La interfaz debe guardar el arma sin duplicarla ni cambiar su peso.")
	ui._pulsar_casilla(8, false)
	ui._pulsar_casilla(1, false)
	accion(&"ui_inventario")
	jugador.cambiar_slot_activo(1)
	comprobar(jugador.objeto_equipado_actual.datos_item == ejemplar and inventario.peso_total == 5.0, "Devolver y equipar el arma debe conservar el ejemplar.")
	comprobar(not inventario.cambiar_slot_activo(3), "Solo se pueden equipar los tres espacios rápidos.")
	vaciar()
	for i in range(3):
		inventario.agregar_item(bat)
	for i in range(20):
		inventario.agregar_item(CatalogoRecursos.datos(0))
	comprobar(inventario.items.count(null) == 0 and inventario.peso_total == 26.0, "Debe poder llenarse el total de 23 casillas sin apilar.")
	comprobar(inventario.validar_insercion(pistola) == Inventario.Resultado.SIN_ESPACIO and inventario.agregar_item(pistola) == -1, "Con 23 objetos debe rechazarse otra unidad.")
	var negativo := ItemData.new()
	negativo.peso = -10.0
	comprobar(negativo.peso == 0.0, "No se admiten pesos negativos.")
	vaciar()


func _probar_movimiento() -> void:
	var inventario: Inventario = jugador.inventario
	var ui: Control = jugador.ui_inventario
	var carga := CatalogoRecursos.datos(0).duplicate(true) as ItemData
	carga.peso = 23.5
	inventario.agregar_item(carga)
	comprobar(inventario.multiplicador_movimiento() == 1.0, "Menos de 24 kg debe permitir velocidad normal.")
	var carga_real := inventario.obtener_item(3)
	carga_real.peso = 24.0
	comprobar(inventario.multiplicador_movimiento() == 1.0, "La penalización progresiva debe iniciar en 24 kg.")
	carga_real.peso = 27.0
	comprobar(is_equal_approx(inventario.multiplicador_movimiento(), 0.5) and jugador.hud.barra_peso.value == 27.0, "27 kg debe reducir velocidad a la mitad y actualizar el HUD.")
	Input.action_press("ui_up")
	jugador._physics_process(1.0 / 60.0)
	comprobar(is_equal_approx(Vector2(jugador.velocity.x, jugador.velocity.z).length(), jugador.walk_speed * 0.5), "Caminar debe aplicar el factor sin cambiar la velocidad base.")
	Input.action_press("ui_correr")
	jugador._physics_process(1.0 / 60.0)
	comprobar(is_equal_approx(Vector2(jugador.velocity.x, jugador.velocity.z).length(), jugador.run_speed * 0.5), "Correr debe mantener su diferencia de velocidad bajo carga.")
	carga_real.peso = 30.0
	var stamina: float = jugador.estadisticas.stamina_actual
	jugador._physics_process(1.0 / 60.0)
	comprobar(jugador.velocity.x == 0 and jugador.velocity.z == 0 and jugador.estadisticas.stamina_actual >= stamina, "A 30 kg no debe haber movimiento voluntario ni consumo de carrera.")
	Input.action_release("ui_up")
	Input.action_release("ui_correr")
	comprobar(inventario.agregar_item(CatalogoRecursos.datos(1)) == -1 and inventario.peso_total == 30.0, "No se puede superar 30 kg aunque haya casillas libres.")
	if DisplayServer.get_name() != "headless":
		var giro: float = jugador.rotation.y
		var raton := InputEventMouseMotion.new()
		raton.relative = Vector2(25, 0)
		jugador._unhandled_input(raton)
		comprobar(jugador.rotation.y != giro, "La carga máxima no debe bloquear la cámara.")
	jugador.global_position.y = 4.0
	jugador.velocity = Vector3.ZERO
	await pasos()
	jugador._physics_process(0.1)
	jugador._physics_process(0.1)
	comprobar(jugador.velocity.y < 0.0, "La carga máxima debe conservar la gravedad.")
	accion(&"ui_inventario")
	comprobar(ui.visible, "A 30 kg se debe poder abrir el inventario.")
	await pasos()
	if DisplayServer.get_name() != "headless":
		Input.warp_mouse(ui.casillas[3].get_global_rect().get_center())
		await pasos()
	var antes := mundo.get_child_count()
	if DisplayServer.get_name() == "headless":
		jugador.tirar_objeto(3) # El servidor sin ventana no tiene posición de cursor.
	else:
		accion(&"ui_tirar")
	comprobar(inventario.obtener_item(3) == null and mundo.get_child_count() == antes + 1 and inventario.peso_total == 0.0, "Q sobre la casilla debe soltar una sola unidad y liberar el peso.")
	accion(&"ui_tirar")
	comprobar(mundo.get_child_count() == antes + 1, "Q repetida sobre una casilla vacía no debe duplicar.")
	comprobar(inventario.multiplicador_movimiento() == 1.0 and jugador.hud.barra_peso.value == 0.0, "Soltar carga debe recuperar movilidad y HUD inmediatamente.")
	accion(&"ui_inventario")
	for hijo in mundo.get_children():
		if hijo is RecursoMundo:
			hijo.queue_free()
	jugador.global_position = Vector3.ZERO
	jugador.rotation = Vector3.ZERO
	jugador._sincronizar_soporte_camara()
	vaciar()
	await pasos()


func _probar_recogida() -> void:
	var inventario: Inventario = jugador.inventario
	for tipo in range(4):
		var objeto := recurso(tipo)
		await pasos()
		jugador.interaccion.actualizar_mensaje()
		comprobar(jugador.interaccion.obtener_objetivo() == objeto and jugador.hud.tiene_mensaje("E — Recoger %s" % objeto.datos_item.nombre), "Apuntar a un recurso cercano debe mostrar su mensaje.")
		accion(&"ui_accionar")
		comprobar(objeto.is_queued_for_deletion() and inventario.obtener_item(3 + tipo) != null, "E debe recoger el recurso apuntado en su casilla.")
		comprobar(not objeto.recoger(jugador), "El mismo cuerpo no debe poder recogerse dos veces.")
		await pasos()
	comprobar(inventario.peso_total == 3.0 and jugador.hud.barra_peso.value == 3.0, "Recoger los cuatro tipos debe sumar su peso exacto.")
	var lejano := recurso(CatalogoRecursos.Tipo.CARNE, 2.7)
	await pasos()
	accion(&"ui_accionar")
	comprobar(jugador.interaccion.obtener_objetivo() == null and not lejano.is_queued_for_deletion(), "Un recurso fuera de dos metros debe permanecer en el mundo.")
	lejano.global_position = jugador.camera_3d.global_position + Vector3(0.8, 0, -1)
	await pasos()
	comprobar(jugador.interaccion.obtener_objetivo() == null, "Acercarse sin apuntar no debe seleccionar el recurso.")
	lejano.global_position = jugador.camera_3d.global_position + Vector3(0, 0, -1.3)
	apuntar(lejano)
	var pared := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var bloque := BoxShape3D.new()
	bloque.size = Vector3(1, 1, 0.2)
	forma.shape = bloque
	pared.add_child(forma)
	mundo.add_child(pared)
	pared.global_position = jugador.camera_3d.global_position + Vector3(0, 0, -0.6)
	await pasos()
	accion(&"ui_accionar")
	comprobar(jugador.interaccion.obtener_objetivo() == null and not lejano.is_queued_for_deletion(), "Las paredes deben impedir recoger recursos.")
	pared.queue_free()
	await pasos()
	vaciar()
	var carga := CatalogoRecursos.datos(0).duplicate(true) as ItemData
	carga.peso = 30
	inventario.agregar_item(carga)
	accion(&"ui_accionar")
	comprobar(not lejano.is_queued_for_deletion() and inventario.peso_total == 30.0 and jugador.hud.tiene_mensaje("No hay capacidad de carga suficiente."), "Una recogida fallida por peso debe conservar el cuerpo y avisar.")
	vaciar()
	for i in range(20):
		inventario.agregar_item(CatalogoRecursos.datos(1))
	accion(&"ui_accionar")
	comprobar(not lejano.is_queued_for_deletion() and inventario.peso_total == 10.0 and jugador.hud.tiene_mensaje("Inventario lleno: no hay casillas compatibles libres."), "Una mochila llena debe rechazar recursos aunque la barra esté vacía.")
	vaciar()
	accion(&"ui_inventario")
	accion(&"ui_accionar")
	comprobar(not lejano.is_queued_for_deletion(), "El inventario abierto debe bloquear recogidas del mundo.")
	accion(&"ui_inventario")
	accion(&"ui_accionar")
	await pasos()
	comprobar(inventario.obtener_item(3) != null, "Tras liberar capacidad, el recurso debe poder recogerse.")
	comprobar(jugador.tirar_objeto(3), "Los recursos deben poder soltarse con su escena original.")
	var tirado := mundo.get_child(mundo.get_child_count() - 1) as RecursoMundo
	comprobar(tirado != null and not tirado.freeze and tirado.datos_item.id_item == &"carne", "El recurso soltado debe recuperar datos y física.")
	if tirado != null:
		tirado.freeze = true
		tirado.global_position = jugador.camera_3d.global_position + Vector3(0, 0, -1)
		apuntar(tirado)
		await pasos()
		accion(&"ui_accionar")
		comprobar(tirado.is_queued_for_deletion() and inventario.obtener_item(3) != null, "El recurso soltado debe poder recogerse otra vez.")
	await pasos()
	vaciar()


func _probar_muerte() -> void:
	var inventario: Inventario = jugador.inventario
	jugador.agregar_item(load("res://Objetos/Pistola/item_pistola.tres"))
	jugador.agregar_item(load("res://Objetos/Bat/item_bat.tres"))
	jugador.agregar_item(load("res://Objetos/Katana/item_katana.tres"))
	for i in range(20):
		inventario.agregar_item(CatalogoRecursos.datos(i % 4))
	var datos := inventario.obtener_item(0) as ArmaFuegoData
	datos.municion_actual = 5
	jugador.municion.rellenar(3)
	datos.iniciar_recarga(jugador.municion)
	var reserva: int = jugador.municion.obtener(3)
	inventario.mover_item(0, 22)
	comprobar(inventario.obtener_item(0) == datos, "Un intercambio no puede poner un recurso en la barra rápida.")
	var contenido := inventario.items
	var peso_antes := inventario.peso_total
	jugador.dinero = 101
	jugador.global_position = Vector3(5, 0, 0)
	jugador.morir()
	var cofre: MochilaMuerte
	for hijo in mundo.get_children():
		if hijo is MochilaMuerte:
			cofre = hijo
	comprobar(cofre != null and cofre.inventario.items == contenido and cofre.inventario.items.size() == 23, "La muerte debe conservar exactamente las 23 casillas, con todos sus ejemplares.")
	comprobar(inventario.items.count(null) == 23 and inventario.peso_total == 0.0 and jugador.hud.barra_peso.value == 0.0, "La muerte debe vaciar el inventario del jugador y su peso.")
	comprobar(cofre.inventario.peso_total == peso_antes and jugador.dinero == 80 and jugador.municion.obtener(3) == reserva, "El cofre debe conservar el peso y la muerte la lógica de dinero y reservas.")
	var cofres_antes := mundo.get_child_count()
	jugador.morir()
	comprobar(mundo.get_child_count() == cofres_antes, "Repetir la muerte no debe duplicar pertenencias.")
	jugador._reaparecer()
	jugador.global_position = Vector3(5, 0, 0.9)
	jugador._sincronizar_soporte_camara()
	apuntar(cofre)
	await pasos()
	accion(&"ui_accionar")
	comprobar(jugador.ui_inventario.mochila == cofre and jugador.ui_inventario.visible and jugador.ui_inventario.casillas_cofre.size() == 23, "E debe abrir las 23 casillas del cofre tras reaparecer.")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/sprint3-mochila.png")
	var carga := CatalogoRecursos.datos(0).duplicate(true) as ItemData
	carga.peso = 30.0
	inventario.agregar_item(carga)
	comprobar(not cofre.recuperar(4, jugador) and cofre.inventario.obtener_item(4) == contenido[4], "No se debe retirar del cofre si el jugador carece de peso disponible.")
	comprobar(jugador.ui_inventario.descripcion.text == "No hay capacidad de carga suficiente.", "El rechazo debe poder leerse dentro del cofre abierto.")
	vaciar()
	for i in range(20):
		inventario.agregar_item(CatalogoRecursos.datos(1))
	comprobar(not cofre.recuperar(3, jugador) and cofre.inventario.obtener_item(3) == contenido[3], "Recuperar también debe respetar las casillas compatibles disponibles.")
	vaciar()
	datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	jugador.ui_inventario._pulsar_casilla(0, true)
	comprobar(inventario.obtener_item(0) == datos and datos.municion_actual == 8 and jugador.municion.obtener(3) == reserva, "Recuperar la pistola debe conservar la recarga y consumir la reserva una sola vez.")
	comprobar(not cofre.recuperar(0, jugador), "No se puede recuperar dos veces una casilla del cofre.")
	for i in range(1, 23):
		jugador.ui_inventario._pulsar_casilla(i, true)
	comprobar(inventario.items == contenido and inventario.peso_total == peso_antes and cofre.inventario.items.count(null) == 23, "Recuperar todo debe restituir posiciones y peso sin duplicar objetos.")
	accion(&"ui_inventario")
	comprobar(jugador.controles_juego_habilitados() and jugador.ui_inventario.mochila == null, "Cerrar el cofre debe restaurar controles y liberar su referencia.")
	vaciar()
	jugador.global_position = Vector3.ZERO
	jugador._sincronizar_soporte_camara()
	# Una nueva muerte con espacios vacíos también debe respetar las posiciones.
	inventario.agregar_item(CatalogoRecursos.datos(2), 15)
	inventario.agregar_item(load("res://Objetos/Pistola/item_pistola.tres"), 2)
	var disperso := inventario.items
	jugador.ultima_posicion_suelo = Vector3(8, 0, 8)
	jugador.global_position.y = -100
	accion(&"ui_inventario")
	jugador.morir()
	var nueva_mochila: MochilaMuerte
	for hijo in mundo.get_children():
		if hijo is MochilaMuerte and hijo != cofre:
			nueva_mochila = hijo
	comprobar(nueva_mochila != null and nueva_mochila.inventario.items == disperso, "La mochila de muerte debe conservar también los huecos entre pertenencias.")
	comprobar(Vector2(nueva_mochila.global_position.x, nueva_mochila.global_position.z).is_equal_approx(Vector2(8, 8)), "Caer al vacío debe dejar la mochila en el último suelo pisado.")
	comprobar(not jugador.ui_inventario.visible and inventario.peso_total == 0.0, "Morir con inventario abierto debe cerrar la interfaz y liberar el peso.")
	jugador._reaparecer()


func _probar_arma_guardada() -> void:
	var inventario: Inventario = jugador.inventario
	jugador.agregar_item(load("res://Objetos/Pistola/item_pistola.tres"))
	var datos := inventario.obtener_item(0) as ArmaFuegoData
	datos.municion_actual = 4
	jugador.municion.rellenar(3)
	datos.iniciar_recarga(jugador.municion)
	var plazo := datos.recarga_hasta_usec
	var reserva: int = jugador.municion.obtener(3)
	comprobar(inventario.mover_item(0, 12) and inventario.obtener_item(12) == datos and jugador.objeto_equipado_actual == null, "La pistola debe guardarse en mochila sin reiniciar el ejemplar.")
	comprobar(datos.municion_actual == 4 and datos.cartuchos_recargando == 4 and datos.recarga_hasta_usec == plazo and inventario.peso_total == 1.0, "Guardar la pistola debe conservar cargador, recarga y peso.")
	accion(&"ui_inventario")
	comprobar(jugador.tirar_objeto(12), "Debe poder soltarse una pistola guardada durante la recarga.")
	var arma := mundo.get_child(mundo.get_child_count() - 1) as ArmaFuego
	comprobar(arma != null and arma.datos_item.municion_actual == 4 and arma.datos_item.recarga_hasta_usec == plazo and inventario.peso_total == 0.0, "La pistola física debe preservar el estado al salir de la mochila.")
	accion(&"ui_inventario")
	if arma != null:
		arma._on_body_entered(jugador)
		accion(&"ui_accionar")
		var recuperada := inventario.obtener_item_activo() as ArmaFuegoData
		comprobar(recuperada != null and recuperada.cartuchos_recargando == 4 and arma.is_queued_for_deletion(), "Recoger la pistola debe conservar los cartuchos apartados.")
		if recuperada != null:
			recuperada.recarga_hasta_usec = Time.get_ticks_usec() - 1
			jugador.actualizar_hud_municion()
			comprobar(recuperada.municion_actual == 8 and jugador.municion.obtener(3) == reserva, "La recarga tras guardar y tirar debe terminar sin consumir munición otra vez.")
	await pasos()
	vaciar()


func _probar_dispersion() -> void:
	var recursos: Array[RecursoMundo] = []
	var origen := Vector3(-10, 0, -10)
	for i in range(12):
		recursos.append(GeneradorObjetos.dispersar(CatalogoRecursos.escena(i % 4), mundo, origen, 1.5, 0.8, 1.6, i, 12))
	await pasos(3)
	var se_mueven := true
	for objeto in recursos:
		se_mueven = se_mueven and objeto.linear_velocity.length() > 0.0
	comprobar(se_mueven, "El botín debe recibir un impulso físico real.")
	await pasos(180)
	var limitados := true
	var apoyados := true
	for objeto in recursos:
		limitados = limitados and Vector2(objeto.global_position.x, objeto.global_position.z).distance_to(Vector2(origen.x, origen.z)) <= 4.0
		apoyados = apoyados and objeto.global_position.y > -0.1 and objeto.global_position.y < 0.5 and not objeto.is_queued_for_deletion()
	comprobar(limitados, "La dispersión inicial en suelo plano debe permanecer dentro de aproximadamente 4 metros.")
	comprobar(apoyados, "Los recursos deben caer, colisionar y persistir en el suelo.")
