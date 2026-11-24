extends SceneTree

class ReceptorPrueba extends StaticBody3D:
	var vida: float = 100.0
	var impactos: int = 0

	func recibir_danio(cantidad: float) -> float:
		vida -= cantidad
		impactos += 1
		return cantidad


var comprobaciones: int = 0
var fallos: int = 0


func _initialize() -> void:
	_probar.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func crear_cuerpo(mundo: Node3D, posicion: Vector3, receptor: bool = true) -> StaticBody3D:
	var cuerpo: StaticBody3D = ReceptorPrueba.new() if receptor else StaticBody3D.new()
	var colision := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3.ONE
	colision.shape = forma
	cuerpo.add_child(colision)
	mundo.add_child(cuerpo)
	cuerpo.global_position = posicion
	return cuerpo


func _probar() -> void:
	var mundo := preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	await physics_frame
	await physics_frame
	var jugador = mundo.get_node("Player")
	jugador.set_physics_process(false)
	var pistola_mundo := mundo.get_node("Pistola") as ArmaFuego
	var datos_base := load("res://Objetos/Pistola/item_pistola.tres") as ArmaFuegoData
	comprobar(pistola_mundo != null and pistola_mundo.datos_item is ArmaFuegoData and pistola_mundo.get_node_or_null("Area3D/CollisionShape3D") != null, "La pistola del mapa debe usar el sistema común de recogida.")
	comprobar(datos_base.escena_mundo != null and datos_base.icono != null and datos_base.capacidad_cargador == 8, "Los datos de la pistola deben incluir escena, icono y cargador.")
	comprobar(jugador.current_anim == "CharacterArmature|Idle", "Sin arma debe mantenerse Idle original.")
	var mira := jugador.hud.get_node("Mira") as Control
	var centro_pantalla: Vector2 = jugador.get_viewport().get_visible_rect().size * 0.5
	comprobar(mira != null and mira.visible and (mira.global_position + mira.size * 0.5).distance_to(centro_pantalla) < 1.0, "La mira debe verse en el centro de la pantalla.")
	jugador.global_position = pistola_mundo.global_position + Vector3(0, 0, 0.4)
	await physics_frame
	await physics_frame
	comprobar(pistola_mundo.jugador_en_rango == jugador, "El área debe detectar al jugador próximo.")
	var evento := InputEventAction.new()
	evento.action = &"ui_accionar"
	evento.pressed = true
	pistola_mundo._unhandled_input(evento)
	await process_frame
	var arma := jugador.objeto_equipado_actual as ArmaFuego
	comprobar(arma != null and arma.esta_equipado and arma.portador == jugador, "Recoger la pistola debe equiparla como ItemMundo.")
	var datos := arma.datos_item as ArmaFuegoData
	comprobar(datos != datos_base and datos.municion_actual == 0, "Cada pistola nueva debe comenzar descargada y tener munición independiente.")
	comprobar(arma.freeze and arma.collision_layer == 0 and not arma.get_node("Area3D").monitoring, "La pistola equipada no debe conservar física de suelo.")
	comprobar(jugador.hud.panel_municion.visible and jugador.hud.texto_municion.text == "Balas: 0 / 8 | Reserva: 0", "El HUD debe mostrar cargador y reserva al equipar la pistola.")
	comprobar(InputMap.has_action("ui_recargar") and datos.tiempo_recarga > 0.0, "La recarga debe tener entrada y duración configurables.")
	jugador.usar_item_equipado()
	comprobar(datos.municion_actual == 0, "Una pistola descargada no debe disparar sin munición.")
	jugador.municion.rellenar(ArmaFuegoData.CategoriaMunicion.PISTOLA)
	(arma as ArmaFuego).recargar()
	comprobar(datos.esta_recargando() and datos.cartuchos_recargando == 8, "La recarga inicial debe reservar ocho balas antes de completar su tiempo.")
	jugador.hud._process(0.0)
	comprobar(jugador.hud.barra_consumo.visible and jugador.hud.texto_accion.text == "Recargando...", "La recarga debe mostrar la barra central con su texto.")
	datos.recarga_hasta_usec = Time.get_ticks_usec() + int(datos.tiempo_recarga * 500000.0)
	jugador.hud._process(0.0)
	comprobar(absf(jugador.hud.barra_consumo.value - 0.5) < 0.02, "La barra debe reflejar el progreso real de recarga.")
	datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	jugador.actualizar_hud_municion()
	jugador.hud._process(0.0)
	comprobar(not jugador.hud.barra_consumo.visible, "La barra central debe desaparecer al completar la recarga.")
	comprobar(datos.municion_actual == 8 and jugador.municion.obtener(ArmaFuegoData.CategoriaMunicion.PISTOLA) == 32, "La primera recarga debe usar ocho balas de la reserva.")
	jugador.global_position = Vector3(20, 0, 0)
	jugador._sincronizar_soporte_camara()
	jugador._physics_process(0.01)
	jugador.animation_tree.advance(0.3)
	comprobar(jugador.state_machine.get_current_node() == &"CharacterArmature|Idle_Gun_Pointing", "La pistola quieta debe usar Idle_Gun_Pointing.")
	var estados := jugador.animation_tree.tree_root as AnimationNodeStateMachine
	comprobar(estados.has_node(&"CharacterArmature|Idle_Gun_Shoot") and jugador.animation_player.get_animation(&"CharacterArmature|Idle_Gun_Shoot").loop_mode == Animation.LOOP_NONE, "El disparo debe existir en el AnimationTree y no repetirse.")
	comprobar((estados.get_node(&"CharacterArmature|Idle_Gun_Pointing") as AnimationNodeAnimation).loop_mode == Animation.LOOP_LINEAR and (estados.get_node(&"CharacterArmature|Idle_Sword") as AnimationNodeAnimation).loop_mode == Animation.LOOP_LINEAR, "Los reposos de pistola y arma blanca deben repetirse sin alterar las animaciones importadas.")
	var empunadura: Vector3 = arma.global_transform * Vector3(0, -0.116, 0.115)
	var frente_arma: Vector3 = -arma.global_transform.basis.z.normalized()
	var frente_jugador: Vector3 = -jugador.global_transform.basis.z.normalized()
	comprobar(empunadura.distance_to(jugador.mano_jugador.global_position) < 0.025 and frente_arma.dot(frente_jugador) > 0.98, "La empuñadura debe quedar en la mano y el cañón mirar al frente.")
	var rotacion_camara_original: Vector3 = jugador.camera_3d.rotation
	jugador.camera_3d.rotation.x = -0.3
	arma._actualizar_orientacion()
	empunadura = arma.global_transform * datos.punto_empunadura
	frente_arma = -arma.global_transform.basis.z.normalized()
	var frente_mira: Vector3 = -jugador.camera_3d.global_transform.basis.z.normalized()
	comprobar(empunadura.distance_to(jugador.mano_jugador.global_position) < 0.025 and frente_arma.dot(frente_mira) > 0.99, "Al inclinar la cámara, la pistola debe seguir la mira sin separarse de la mano.")
	jugador.camera_3d.rotation = rotacion_camara_original
	arma._actualizar_orientacion()
	var origen: Vector3 = jugador.camera_3d.global_position
	var direccion: Vector3 = -jugador.camera_3d.global_transform.basis.z.normalized()
	var receptor := crear_cuerpo(mundo, origen + direccion * 5.0) as ReceptorPrueba
	await physics_frame
	jugador.usar_item_equipado()
	jugador.animation_tree.advance(0)
	comprobar(datos.municion_actual == 7 and receptor.vida == 75 and receptor.impactos == 1, "Un disparo debe consumir una bala y aplicar daño hitscan una vez.")
	var numeros_danio := get_nodes_in_group("NumerosDanio")
	comprobar(numeros_danio.size() == 1 and (numeros_danio[0] as Label).text == "25" and numeros_danio[0].get_parent() == jugador.hud.numeros_danio, "Un impacto de pistola debe mostrar el daño confirmado en el HUD.")
	comprobar(numeros_danio.size() == 1 and (numeros_danio[0] as Label).global_position.x > centro_pantalla.x + 16.0, "El número de daño debe aparecer a la derecha de la mira.")
	comprobar(jugador.hud.texto_municion.text == "Balas: 7 / 8 | Reserva: 32", "El HUD debe actualizar las balas tras disparar.")
	var bala_visible: Bala = null
	for hijo in mundo.get_children():
		if hijo is Bala:
			bala_visible = hijo
	comprobar(bala_visible != null and bala_visible.collision_layer == 0 and bala_visible.destino.distance_to(receptor.global_position) < 0.6, "El disparo debe crear una Bala visual sin colisión ni daño adicional.")
	if bala_visible == null:
		mundo.queue_free()
		quit(1)
		return
	var origen_bala: Vector3 = bala_visible.global_position
	bala_visible._process(0.03)
	comprobar(bala_visible.global_position.distance_to(origen_bala) > 0.1, "La Bala visual debe avanzar hacia el impacto.")
	bala_visible._process(1.0)
	comprobar(bala_visible.is_queued_for_deletion(), "La Bala visual debe desaparecer al terminar su vida máxima.")
	comprobar(jugador.disparo_en_curso and jugador.state_machine.get_current_node() == &"CharacterArmature|Idle_Gun_Shoot", "Al disparar debe reproducirse Idle_Gun_Shoot.")
	jugador.usar_item_equipado()
	comprobar(datos.municion_actual == 7 and receptor.impactos == 1, "El tiempo entre disparos debe impedir un segundo disparo inmediato.")
	jugador._physics_process(0.7)
	jugador.animation_tree.advance(0)
	comprobar(jugador.state_machine.get_current_node() == &"CharacterArmature|Idle_Gun_Pointing", "Al terminar el disparo debe volver al reposo de pistola.")
	var pared := crear_cuerpo(mundo, origen + direccion * 2.5, false)
	await physics_frame
	# La cadencia usa reloj real; un Timer puede avanzar más deprisa en headless.
	while Time.get_ticks_usec() < datos.proximo_disparo_usec:
		await process_frame
	jugador.usar_item_equipado()
	comprobar(datos.municion_actual == 6 and receptor.impactos == 1, "La pared debe detener el rayo antes del receptor.")
	comprobar(get_nodes_in_group("NumerosDanio").size() == 1, "La pared no debe mostrar números de daño.")
	pared.queue_free()
	await physics_frame
	comprobar(jugador.estadisticas.vida_actual == 100, "El disparo no debe impactar al jugador.")
	comprobar(jugador.agregar_item(load("res://Objetos/Bat/item_bat.tres")), "El bate debe seguir disponible en el inventario.")
	jugador.cambiar_slot_activo(1)
	jugador._physics_process(0.01)
	jugador.animation_tree.advance(0.3)
	comprobar(jugador.state_machine.get_current_node() == &"CharacterArmature|Idle_Sword", "El bate quieto debe usar Idle_Sword.")
	comprobar(not jugador.hud.panel_municion.visible, "El HUD de balas debe ocultarse con armas cuerpo a cuerpo.")
	jugador.cambiar_slot_activo(0)
	comprobar(jugador.hud.panel_municion.visible and jugador.hud.texto_municion.text == "Balas: 6 / 8 | Reserva: 32", "El HUD debe recuperar la munición propia de la pistola al volver a equiparla.")
	comprobar((jugador.objeto_equipado_actual as ArmaFuego).datos_item.municion_actual == 6, "Cambiar de slot debe conservar la munición.")
	jugador.usar_item_equipado()
	comprobar((jugador.objeto_equipado_actual as ArmaFuego).datos_item.municion_actual == 6, "Cambiar de slot no debe reiniciar la espera entre disparos.")
	jugador.tirar_objeto_activo()
	await physics_frame
	jugador._physics_process(0.01)
	jugador.animation_tree.advance(0.3)
	var tirada: ArmaFuego = null
	for hijo in mundo.get_children():
		if hijo is ArmaFuego and not hijo.is_queued_for_deletion():
			tirada = hijo
	comprobar(tirada != null and not tirada.freeze and tirada.collision_layer != 0 and tirada.datos_item.municion_actual == 6, "Al soltarla debe recuperar física y conservar la munición.")
	comprobar(jugador.state_machine.get_current_node() == &"CharacterArmature|Idle", "Sin arma equipada debe restaurarse Idle original.")
	comprobar(not jugador.hud.panel_municion.visible, "Soltar la pistola debe ocultar el HUD de balas.")
	jugador.agregar_item(tirada.datos_item)
	var recargada := jugador.objeto_equipado_actual as ArmaFuego
	var datos_recogidos := recargada.datos_item as ArmaFuegoData
	jugador.usar_item_equipado()
	comprobar(datos_recogidos.municion_actual == 6, "Soltar y recoger la pistola no debe reiniciar la espera entre disparos.")
	datos_recogidos.tiempo_entre_disparos = 0.0
	datos_recogidos.tiempo_recarga = 0.12
	datos_recogidos.proximo_disparo_usec = 0
	for indice in range(datos_recogidos.municion_actual):
		jugador.usar_item_equipado()
	comprobar(datos_recogidos.municion_actual == 0, "El cargador debe poder agotarse.")
	comprobar(datos_recogidos.esta_recargando() and jugador.hud.texto_municion.text == "Recargando... 0 / 8 | Reserva: 24", "Al agotar el cargador debe reservar ocho balas e indicar la recarga en el HUD.")
	var impactos_antes := receptor.impactos
	jugador.usar_item_equipado()
	comprobar(datos_recogidos.municion_actual == 0 and receptor.impactos == impactos_antes, "Sin munición no debe disparar.")
	datos_recogidos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	jugador._physics_process(0.01)
	comprobar(datos_recogidos.municion_actual == 8 and not datos_recogidos.esta_recargando() and jugador.hud.texto_municion.text == "Balas: 8 / 8 | Reserva: 24", "Tras la demora debe completar la recarga con la reserva limitada.")
	jugador.usar_item_equipado()
	var evento_recarga := InputEventAction.new()
	evento_recarga.action = &"ui_recargar"
	evento_recarga.pressed = true
	jugador._unhandled_input(evento_recarga)
	comprobar(datos_recogidos.esta_recargando() and jugador.hud.texto_municion.text == "Recargando... 7 / 8 | Reserva: 23", "R debe permitir recargar un cargador parcialmente usado.")
	var balas_antes := datos_recogidos.municion_actual
	jugador.usar_item_equipado()
	comprobar(datos_recogidos.municion_actual == balas_antes, "No debe disparar mientras recarga.")
	jugador.cambiar_slot_activo(1)
	comprobar(not jugador.hud.panel_municion.visible, "El HUD de balas debe ocultarse al guardar el arma durante la recarga.")
	datos_recogidos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	jugador.cambiar_slot_activo(0)
	comprobar(datos_recogidos.municion_actual == 8 and jugador.hud.texto_municion.text == "Balas: 8 / 8 | Reserva: 23", "La recarga debe completarse aunque el arma esté guardada en otro espacio.")
	mundo.queue_free()
	await process_frame
	print("Pistola: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)
