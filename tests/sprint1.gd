extends SceneTree

# Ejecutar: Godot --headless --path . --script res://tests/sprint1.gd
class ItemEspia extends Node3D:
	var usos: int = 0

	func ejecutar_accion() -> void:
		usos += 1


var fallos: int = 0
var comprobaciones: int = 0


func _initialize() -> void:
	_run.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func enviar_accion(accion: StringName, pulsada: bool = true) -> void:
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _run() -> void:
	for nombre in ["main.tscn", "player.tscn", "bat.tscn", "tienda.tscn"]:
		comprobar(not FileAccess.file_exists("res://" + nombre), "No debe existir una copia de %s en la raíz." % nombre)
	var escena_inicial: String = ProjectSettings.get_setting("application/run/main_scene")
	comprobar(escena_inicial == "res://Mapa/main.tscn", "El proyecto debe arrancar desde Mapa/main.tscn.")
	var mundo := load(escena_inicial).instantiate() as Node3D
	root.add_child(mundo)
	current_scene = mundo
	await process_frame
	var jugador = mundo.get_node("Player")
	var datos := load("res://Objetos/Bat/item_bat.tres") as ItemData
	var bate := mundo.get_node("Bat") as ItemMundo
	var hud = jugador.hud

	comprobar(jugador.inventario != null and jugador.inventario.cantidad_slots == 3, "El jugador debe usar un componente de inventario con tres espacios.")
	comprobar(datos.id_item == &"bat" and datos.categoria == ItemData.Categoria.ARMA_CUERPO_A_CUERPO and datos.peso == 2.0 and datos.precio == 25 and datos.maximo_pila == 1, "Los datos del bate deben incluir ID, categoría, peso, precio y tamaño máximo de pila.")
	hud.limpiar_mensajes()
	bate._on_body_entered(jugador)
	comprobar(hud.tiene_mensaje("Presiona E para recoger: Bat"), "Un objeto cercano debe mostrar su mensaje de recogida en el HUD.")
	for indice in range(11):
		hud.mostrar_mensaje("Mensaje %d" % indice, StringName("prueba_%d" % indice), true)
	comprobar(hud.mensajes.get_child_count() == 10 and not hud.tiene_mensaje("Mensaje 0"), "El HUD debe mostrar como máximo diez mensajes sin superponerlos.")
	hud.limpiar_mensajes()
	comprobar(jugador.agregar_item(datos), "Se debe recoger el bate en el primer espacio.")
	comprobar(jugador.inventario.obtener_item_activo() != datos and jugador.inventario.obtener_item_activo().id_item == datos.id_item, "La unidad recogida debe conservar su identidad con datos propios.")
	datos = jugador.inventario.obtener_item_activo()
	comprobar(jugador.inventario.obtener_item_activo() == datos, "El componente de inventario debe conservar el objeto recogido en el espacio activo.")
	var equipado := jugador.objeto_equipado_actual as ItemMundo
	comprobar(equipado != null and equipado.datos_item == datos, "El bate equipado debe conservar sus datos.")
	comprobar(equipado.esta_equipado and equipado.freeze, "El bate en la mano debe estar equipado y congelado.")
	comprobar(equipado.collision_layer == 0 and equipado.collision_mask == 0, "El objeto equipado no debe colisionar con el jugador.")
	comprobar(not equipado.get_node("Area3D").monitoring, "El objeto equipado no debe detectar recogidas.")
	comprobar(equipado.position.is_equal_approx(datos.posicion_mano), "La posición debe proceder de ItemData.")
	comprobar(equipado.rotation_degrees.is_equal_approx(datos.rotacion_mano_grados), "El giro debe proceder de ItemData.")
	comprobar(equipado.scale.is_equal_approx(datos.escala_mano), "La escala debe proceder de ItemData.")
	var icono := jugador.slots_ui[0].get_node("TextureRect") as TextureRect
	comprobar(icono.visible and icono.texture == datos.icono, "El espacio ocupado debe mostrar el icono.")
	comprobar(icono.mouse_filter == Control.MOUSE_FILTER_IGNORE, "El HUD no debe consumir clics de ataque.")

	var variante := datos.duplicate() as ItemData
	variante.posicion_mano = Vector3(0.1, 0.2, 0.3)
	variante.rotacion_mano_grados = Vector3(10, 20, 30)
	variante.escala_mano = Vector3.ONE * 0.5
	jugador.inventario.quitar_item(0)
	jugador.agregar_item(variante)
	jugador.equipar_item_actual()
	var otro_ajuste := jugador.objeto_equipado_actual as ItemMundo
	comprobar(otro_ajuste.position.is_equal_approx(variante.posicion_mano) and otro_ajuste.rotation_degrees.is_equal_approx(variante.rotacion_mano_grados) and otro_ajuste.scale.is_equal_approx(variante.escala_mano), "Otro objeto debe poder configurar su propio ajuste de mano.")
	comprobar(datos.posicion_mano != variante.posicion_mano, "Configurar otro objeto no debe modificar los datos del bate.")
	jugador.inventario.quitar_item(0)
	jugador.agregar_item(datos)
	datos = jugador.inventario.obtener_item_activo()
	jugador.equipar_item_actual()

	# Una tecla distinta prueba que la selección utiliza InputMap.
	InputMap.action_erase_events("ui_slot2")
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_F
	InputMap.action_add_event("ui_slot2", tecla)
	tecla = tecla.duplicate()
	tecla.pressed = true
	Input.parse_input_event(tecla)
	Input.flush_buffered_events()
	await process_frame
	comprobar(jugador.slot_activo == 1 and jugador.objeto_equipado_actual == null, "Remapear ui_slot2 a F debe cambiar al espacio vacío.")
	tecla.pressed = false
	Input.parse_input_event(tecla)
	for i in [2, 0]:
		enviar_accion(jugador.ACCIONES_SLOTS[i])
		enviar_accion(jugador.ACCIONES_SLOTS[i], false)
		await process_frame
		comprobar(jugador.slot_activo == i, "Las acciones deben seleccionar cada espacio.")

	# Un objeto espía permite observar si un clic termina ejecutando una acción.
	jugador._limpiar_mano()
	var espia := ItemEspia.new()
	jugador.mano_jugador.add_child(espia)
	jugador.objeto_equipado_actual = espia
	enviar_accion(&"ui_atacar")
	enviar_accion(&"ui_atacar", false)
	comprobar(espia.usos == 1, "Se debe poder usar el objeto durante el juego.")

	jugador.velocity = Vector3(3, -1, 3)
	enviar_accion(&"ui_cancel")
	enviar_accion(&"ui_cancel", false)
	comprobar(jugador.menu_juego.visible and not jugador.controles_juego_habilitados(), "Escape debe abrir el menú y bloquear controles.")
	comprobar(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "El menú debe liberar el ratón.")
	comprobar(jugador.velocity.x == 0 and jugador.velocity.z == 0, "Abrir una interfaz debe detener el desplazamiento.")
	var giro: Vector3 = jugador.rotation
	var giro_camara: Vector3 = jugador.camera_3d.rotation
	var raton := InputEventMouseMotion.new()
	raton.relative = Vector2(100, 100)
	Input.parse_input_event(raton)
	Input.flush_buffered_events()
	enviar_accion(&"ui_atacar")
	enviar_accion(&"ui_atacar", false)
	# También se bloquean llamadas de uso/lanzamiento desde otros scripts.
	jugador.usar_item_equipado()
	jugador.tirar_objeto_activo()
	enviar_accion(&"ui_slot3")
	enviar_accion(&"ui_slot3", false)
	enviar_accion(&"ui_accept")
	enviar_accion(&"ui_accept", false)
	bate._on_body_entered(jugador)
	enviar_accion(&"ui_accionar")
	enviar_accion(&"ui_accionar", false)
	Input.action_press("ui_up")
	Input.action_press("ui_correr")
	jugador._physics_process(0.016)
	Input.action_release("ui_up")
	Input.action_release("ui_correr")
	comprobar(espia.usos == 1, "La interfaz debe bloquear ataques.")
	comprobar(jugador.slot_activo == 0 and jugador.barra_herramientas[0] == datos, "La interfaz debe bloquear selección y lanzamiento.")
	comprobar(jugador.barra_herramientas[1] == null and not bate.is_queued_for_deletion(), "La interfaz debe bloquear recogidas.")
	comprobar(jugador.velocity.x == 0 and jugador.velocity.z == 0, "La interfaz debe bloquear movimiento y carrera.")
	comprobar(not jugador.salto_solicitado, "La interfaz debe bloquear salto.")
	comprobar(jugador.rotation == giro and jugador.camera_3d.rotation == giro_camara, "La interfaz debe bloquear cámara.")

	jugador.menu_juego.get_node("Panel/VBoxContainer/Continuar").pressed.emit()
	comprobar(not jugador.menu_juego.visible and jugador.controles_juego_habilitados(), "Continuar debe cerrar el menú y recuperar controles.")
	enviar_accion(&"ui_atacar")
	enviar_accion(&"ui_atacar", false)
	comprobar(espia.usos == 2, "Se debe poder atacar de nuevo al cerrar el menú.")
	enviar_accion(&"ui_cancel")
	enviar_accion(&"ui_cancel", false)
	enviar_accion(&"ui_cancel")
	enviar_accion(&"ui_cancel", false)
	comprobar(jugador.controles_juego_habilitados(), "Escape debe cerrar el menú también.")

	# Aceptar el botón con Espacio no debe solicitar un salto al cerrar.
	jugador.abrir_interfaz(jugador.menu_juego)
	jugador.menu_juego.get_node("Panel/VBoxContainer/Continuar").grab_focus()
	var espacio := InputEventKey.new()
	espacio.keycode = KEY_SPACE
	espacio.physical_keycode = KEY_SPACE
	espacio.pressed = true
	Input.parse_input_event(espacio)
	Input.flush_buffered_events()
	espacio = espacio.duplicate()
	espacio.pressed = false
	Input.parse_input_event(espacio)
	Input.flush_buffered_events()
	comprobar(jugador.controles_juego_habilitados() and not jugador.salto_solicitado, "Aceptar Continuar con Espacio debe cerrar sin saltar.")

	var otra_interfaz := Control.new()
	jugador.get_node("CanvasLayer").add_child(otra_interfaz)
	jugador.abrir_interfaz(otra_interfaz)
	comprobar(not jugador.controles_juego_habilitados(), "Otras interfaces deben poder bloquear el juego.")
	otra_interfaz.hide()
	comprobar(jugador.controles_juego_habilitados(), "Ocultar una interfaz debe recuperar controles.")
	jugador.abrir_interfaz(otra_interfaz)
	otra_interfaz.queue_free()
	await process_frame
	await process_frame
	comprobar(jugador.controles_juego_habilitados(), "Eliminar una interfaz no debe dejar al jugador bloqueado.")

	jugador.equipar_item_actual()
	var hijos_antes: int = mundo.get_child_count()
	jugador.tirar_objeto_activo()
	comprobar(mundo.get_child_count() == hijos_antes + 1, "Tirar debe crear una instancia física en el mundo.")
	var tirado := mundo.get_child(mundo.get_child_count() - 1) as ItemMundo
	comprobar(tirado.datos_item == datos and not tirado.esta_equipado and not tirado.freeze, "El objeto tirado debe recuperar datos y física.")
	comprobar(tirado.scale.is_equal_approx(Vector3.ONE) and tirado.get_node("Area3D").monitoring, "El ajuste de la mano no debe aplicarse al objeto tirado.")
	comprobar(jugador.barra_herramientas[0] == null and not icono.visible and icono.texture == null, "Tirar debe vaciar espacio e icono.")
	tirado._on_body_entered(jugador)
	enviar_accion(&"ui_accionar")
	enviar_accion(&"ui_accionar", false)
	comprobar(jugador.barra_herramientas[0].id_item == datos.id_item and jugador.barra_herramientas[0].peso == datos.peso, "Debe ser posible volver a recoger el objeto con sus datos.")
	comprobar(tirado.is_queued_for_deletion() != bate.is_queued_for_deletion(), "Una pulsación debe recoger un solo objeto cercano.")

	mundo.queue_free()
	await process_frame
	print("Sprint 1: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)
