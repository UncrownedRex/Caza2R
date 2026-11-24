extends SceneTree

var fallos := 0
var comprobaciones := 0
var mundo: Node3D
var jugador: CharacterBody3D


func _initialize() -> void:
	_ejecutar.call_deferred()


func comprobar(condicion: bool, detalle: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(detalle)


func pasos(cantidad: int) -> void:
	for i in range(cantidad):
		await physics_frame
		await process_frame


func pulsar(accion: StringName) -> void:
	Input.action_press(accion)
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = true
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func soltar(accion: StringName) -> void:
	Input.action_release(accion)
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = false
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _ejecutar() -> void:
	mundo = preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	jugador = mundo.get_node("Player")
	jugador.estadisticas.regeneracion_vida = 0.0
	await pasos(8)

	var pierna := mundo.get_node("PiernaPollo") as Consumible
	var escala_mundo: Vector3 = pierna.get_node("Malla").global_basis.get_scale()
	comprobar(pierna != null and pierna.datos_item is ConsumibleData, "La pierna debe aparecer en el mapa con datos de consumible.")
	jugador.global_position = pierna.global_position + Vector3(0, 0, 0.55)
	jugador.velocity = Vector3.ZERO
	await pasos(8)
	pulsar(&"ui_accionar")
	await pasos(2)
	soltar(&"ui_accionar")
	comprobar(jugador.inventario.obtener_item_activo() is ConsumibleData, "E debe recoger la pierna en la barra.")
	comprobar(jugador.objeto_equipado_actual.get_node("Malla").global_basis.get_scale().is_equal_approx(escala_mundo), "El pollo debe conservar su tamaño del mundo al equiparse.")
	comprobar(not is_instance_valid(pierna), "La unidad recogida debe desaparecer del mundo.")
	comprobar(is_equal_approx(jugador.inventario.peso_total, 0.5), "La unidad debe aportar su peso.")
	comprobar(jugador.tirar_objeto(0), "Q debe poder soltar el consumible.")
	comprobar(jugador.inventario.obtener_item_activo() == null, "Soltar debe vaciar la casilla.")
	var pierna_tirada: Consumible = null
	for hijo in mundo.get_children():
		if hijo is Consumible:
			pierna_tirada = hijo
	comprobar(pierna_tirada != null, "Soltar debe crear una pierna física.")
	if pierna_tirada != null:
		pierna_tirada.freeze = true
		jugador.global_position = pierna_tirada.global_position + Vector3(0, 0, 0.55)
		await pasos(8)
		pulsar(&"ui_accionar")
		await pasos(2)
		soltar(&"ui_accionar")
		comprobar(jugador.inventario.obtener_item_activo() is ConsumibleData, "E debe recuperar la unidad soltada.")

	jugador.estadisticas.recibir_danio(40.0)
	comprobar(is_equal_approx(jugador.estadisticas.vida_actual, 60.0), "La vida inicial dañada debe ser 60.")
	pulsar(&"ui_atacar")
	await pasos(25)
	comprobar(jugador.hud.barra_consumo.visible and jugador.hud.barra_consumo.value > 0.0 and jugador.hud.barra_consumo.value < 1.0, "La barra debe mostrar el progreso durante el consumo.")
	soltar(&"ui_atacar")
	await pasos(2)
	comprobar(not jugador.hud.barra_consumo.visible, "La barra debe desaparecer al soltar el clic.")
	comprobar(jugador.inventario.obtener_item_activo() is ConsumibleData and is_equal_approx(jugador.estadisticas.vida_actual, 60.0), "Soltar antes de un segundo debe cancelar sin gastar unidad.")
	pulsar(&"ui_atacar")
	await pasos(70)
	soltar(&"ui_atacar")
	comprobar(jugador.inventario.obtener_item_activo() == null, "Tras un segundo debe gastar exactamente una unidad.")
	comprobar(not jugador.hud.barra_consumo.visible, "La barra debe desaparecer al completar el consumo.")
	comprobar(is_equal_approx(jugador.estadisticas.vida_actual, 85.0), "La pierna debe curar 25 puntos.")
	comprobar(is_equal_approx(jugador.inventario.peso_total, 0.0), "El peso debe bajar al consumir.")

	var datos := load("res://Objetos/Consumibles/item_pierna_pollo.tres") as ConsumibleData
	comprobar(jugador.agregar_item(datos), "Debe poder guardar otra unidad.")
	jugador.estadisticas.curar(10.0)
	pulsar(&"ui_atacar")
	await pasos(70)
	soltar(&"ui_atacar")
	comprobar(is_equal_approx(jugador.estadisticas.vida_actual, 100.0), "La curación no debe superar la vida máxima.")
	comprobar(jugador.inventario.obtener_item_activo() == null, "La curación parcial debe gastar una unidad.")
	comprobar(jugador.agregar_item(datos), "Debe poder guardar una tercera unidad.")
	pulsar(&"ui_atacar")
	await pasos(70)
	soltar(&"ui_atacar")
	comprobar(jugador.inventario.obtener_item_activo() is ConsumibleData, "Con vida llena no debe gastar el consumible.")

	# Recorrido en la escena principal: carga, muerte y recuperación física del cofre.
	comprobar(jugador.agregar_item(load("res://Objetos/Bat/item_bat.tres")) and jugador.agregar_item(load("res://Objetos/Katana/item_katana.tres")), "Las armas deben ocupar las otras dos casillas rápidas.")
	var carne := CatalogoRecursos.datos(CatalogoRecursos.Tipo.CARNE)
	for i in range(20):
		jugador.agregar_item(carne)
	comprobar(jugador.inventario.peso_total > 20.0 and jugador.inventario.multiplicador_movimiento() < 1.0, "La carga del recorrido debe reducir la movilidad.")
	var peso_antes: float = jugador.inventario.peso_total
	jugador.morir()
	await pasos(2)
	var mochilas := get_nodes_in_group("MochilaMuerte")
	if mochilas.is_empty():
		for hijo in mundo.get_children():
			if hijo is MochilaMuerte:
				mochilas.append(hijo)
	comprobar(mochilas.size() == 1, "La muerte debe dejar una mochila en el mapa real.")
	if not mochilas.is_empty():
		var mochila := mochilas[0] as MochilaMuerte
		comprobar(is_equal_approx(mochila.inventario.peso_total, peso_antes) and is_equal_approx(jugador.inventario.peso_total, 0.0), "La mochila debe conservar la carga y vaciar al jugador.")
		await pasos(100)
		jugador.global_position = mochila.global_position + Vector3(0, 0, 1.0)
		jugador.camera_3d.look_at(mochila.global_position, Vector3.UP)
		await pasos(3)
		jugador.abrir_mochila_muerte(mochila)
		comprobar(jugador.interfaz_activa == jugador.ui_inventario, "La mochila debe abrir su interfaz tras reaparecer.")
		var recuperados := 0
		for i in range(23):
			if mochila.inventario.obtener_item(i) != null and mochila.recuperar(i, jugador):
				recuperados += 1
		comprobar(recuperados == 23 and is_equal_approx(jugador.inventario.peso_total, peso_antes), "La recuperación debe devolver las 23 unidades y su peso.")
		jugador.cerrar_interfaz()

	mundo.queue_free()
	await process_frame
	print("Recorrido sprint 3: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	root.get_node("Sesion").salir(1 if fallos else 0)
