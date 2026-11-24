extends SceneTree

class Receptor extends StaticBody3D:
	var impactos: int = 0
	var danio_total: float = 0.0

	func recibir_danio(cantidad: float) -> float:
		impactos += 1
		danio_total += cantidad
		return cantidad


var comprobaciones: int = 0
var fallos: int = 0
var jugador: CharacterBody3D
var mundo: Node3D


func _initialize() -> void:
	_probar.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func accion(nombre: StringName, pulsada: bool = true) -> InputEventAction:
	var evento := InputEventAction.new()
	evento.action = nombre
	evento.pressed = pulsada
	return evento


func _probar() -> void:
	if "--capturas" in OS.get_cmdline_user_args():
		await _capturar()
		return
	mundo = Node3D.new()
	root.add_child(mundo)
	current_scene = mundo
	var suelo := StaticBody3D.new()
	var colision := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(100, 1, 100)
	colision.shape = forma
	suelo.position.y = -0.5
	suelo.add_child(colision)
	mundo.add_child(suelo)
	jugador = load("res://Personajes/Player/player.tscn").instantiate()
	mundo.add_child(jugador)
	jugador.set_physics_process(false)
	await physics_frame
	await physics_frame
	comprobar(InputMap.action_get_events("ui_apuntar")[0] is InputEventMouseButton and InputMap.action_get_events("ui_apuntar")[0].button_index == MOUSE_BUTTON_RIGHT, "Apuntar debe estar asociado al clic derecho.")
	var main := (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	for nombre in ["Escopeta", "AK47", "Rifle"]:
		comprobar(main.get_node(nombre) is ArmaFuego and main.get_node(nombre).datos_item is ArmaFuegoData, "Main debe incluir %s con sus datos." % nombre)
	main.free()
	for configuracion in [
		["res://Objetos/Escopeta/item_escopeta.tres", ArmaFuegoData.CategoriaMunicion.ESCOPETA],
		["res://Objetos/AK-47/item_ak47.tres", ArmaFuegoData.CategoriaMunicion.ASALTO],
		["res://Objetos/Rifle/item_rifle.tres", ArmaFuegoData.CategoriaMunicion.TIRADOR],
	]:
		await _probar_arma(configuracion[0], configuracion[1])
	await _probar_mira()
	mundo.queue_free()
	await process_frame
	print("Armas de fuego: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	root.get_node("Sesion").salir(1 if fallos else 0)


func _probar_arma(ruta: String, categoria: int) -> void:
	var base := load(ruta) as ArmaFuegoData
	var suelta := base.escena_mundo.instantiate() as ArmaFuego
	suelta.datos_item = base
	suelta.freeze = true
	suelta.position = Vector3(0, 0.5, 0.6)
	mundo.add_child(suelta)
	await physics_frame
	await physics_frame
	comprobar(suelta.jugador_en_rango == jugador and suelta.datos_item != base, "%s: el área detecta al jugador y crea datos independientes." % base.nombre)
	suelta._unhandled_input(accion(&"ui_accionar"))
	await process_frame
	var arma := jugador.objeto_equipado_actual as ArmaFuego
	comprobar(arma != null and arma.freeze and arma.collision_layer == 0 and not arma.get_node("Area3D").monitoring, "%s se recoge con E y se equipa sin colisiones." % base.nombre)
	if arma == null:
		return
	var datos := arma.datos_item as ArmaFuegoData
	comprobar(datos.icono != null and datos.categoria_municion == categoria and datos.municion_actual == 0, "%s debe tener icono, categoría correcta y cargador vacío." % base.nombre)
	jugador.usar_item_equipado()
	comprobar(datos.municion_actual == 0 and not jugador.disparo_en_curso, "%s no dispara sin cartuchos." % base.nombre)
	for c in range(4):
		jugador.municion.rellenar(c)
	var reservas: Array[int] = jugador.municion.reservas.duplicate()
	jugador._unhandled_input(accion(&"ui_recargar"))
	comprobar(datos.esta_recargando() and datos.cartuchos_recargando == datos.capacidad_cargador, "%s recarga con R." % base.nombre)
	for c in range(4):
		comprobar(jugador.municion.obtener(c) == reservas[c] - (datos.capacidad_cargador if c == categoria else 0), "%s solo debe consumir su propia reserva (%d)." % [base.nombre, c])
	jugador.usar_item_equipado()
	comprobar(datos.municion_actual == 0, "%s no dispara durante la recarga." % base.nombre)
	# Completar el tiempo sin esperas de varios segundos por cada arma.
	datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	jugador.actualizar_hud_municion()
	comprobar(datos.municion_actual == datos.capacidad_cargador and jugador.hud.panel_municion.visible, "%s completa cargador y HUD." % base.nombre)
	jugador.camera_3d.rotation.x = -0.2
	arma._actualizar_orientacion()
	var mango: Vector3 = arma.global_transform * datos.punto_empunadura
	var frente: Vector3 = arma.global_basis.x.normalized()
	comprobar(arma.global_basis.get_scale().is_equal_approx(Vector3.ONE), "%s compensa la escala del esqueleto al equipar." % base.nombre)
	var apoyo: Vector3 = jugador.mano_jugador.global_position + jugador.camera_3d.global_basis.orthonormalized() * datos.desplazamiento_camara
	comprobar(mango.distance_to(apoyo) < 0.001 and frente.dot(arma.direccion_apuntado()) > 0.99, "%s alinea mango y cañón con su ajuste individual." % base.nombre)
	jugador.camera_3d.rotation.x = 0
	arma._actualizar_orientacion()
	var origen: Vector3 = jugador.camera_3d.global_position
	var direccion: Vector3 = -jugador.camera_3d.global_basis.z.normalized()
	var receptor := Receptor.new()
	var colision := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(4, 4, 1)
	colision.shape = forma
	receptor.add_child(colision)
	mundo.add_child(receptor)
	receptor.global_position = origen + direccion * 5
	await physics_frame
	jugador.usar_item_equipado()
	comprobar(datos.municion_actual == datos.capacidad_cargador - 1 and receptor.impactos == datos.perdigones and is_equal_approx(receptor.danio_total, datos.danio * datos.perdigones), "%s aplica daño y consume un solo cartucho por disparo." % base.nombre)
	var balas: Array[Bala] = []
	for hijo in mundo.get_children():
		if hijo is Bala:
			balas.append(hijo)
	comprobar(balas.size() == datos.perdigones, "%s crea una trayectoria visual por proyectil." % base.nombre)
	if datos.perdigones > 1:
		comprobar(balas[0].destino.distance_to(balas[1].destino) > 0.001, "La escopeta dispersa sus perdigones.")
	var pared := StaticBody3D.new()
	var forma_pared := CollisionShape3D.new()
	forma_pared.shape = forma
	pared.add_child(forma_pared)
	mundo.add_child(pared)
	pared.global_position = origen + direccion * 2.5
	await physics_frame
	datos.proximo_disparo_usec = 0
	if datos.capacidad_cargador == 1:
		comprobar(datos.esta_recargando() and datos.municion_actual == 0 and datos.cartuchos_recargando == 1, "El rifle inicia recarga de una sola bala tras cada disparo.")
		comprobar(not datos.puede_disparar(), "El rifle no puede disparar hasta completar la recarga.")
		datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
		datos.actualizar_recarga()
	var antes := receptor.impactos
	jugador.usar_item_equipado()
	comprobar(receptor.impactos == antes, "%s respeta las paredes." % base.nombre)
	pared.queue_free()
	await physics_frame
	if datos.automatico:
		datos.proximo_disparo_usec = 0
		var cargador_antes := datos.municion_actual
		Input.action_press("ui_atacar")
		var fin := Time.get_ticks_usec() + 280000
		while Time.get_ticks_usec() < fin:
			await process_frame
		Input.action_release("ui_atacar")
		var consumidas := cargador_antes - datos.municion_actual
		comprobar(consumidas >= 2 and consumidas <= 3, "Mantener el clic dispara la AK-47 respetando su cadencia.")
		fin = Time.get_ticks_usec() + 150000
		while Time.get_ticks_usec() < fin:
			await process_frame
		comprobar(datos.municion_actual == cargador_antes - consumidas, "Soltar el clic detiene el fuego automático.")
	var restantes := datos.municion_actual
	jugador.cambiar_slot_activo(1)
	jugador.cambiar_slot_activo(0)
	comprobar(jugador.objeto_equipado_actual.datos_item == datos and datos.municion_actual == restantes, "%s conserva su ejemplar al cambiar de espacio." % base.nombre)
	jugador._unhandled_input(accion(&"ui_recargar"))
	jugador.cambiar_slot_activo(1)
	datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
	jugador.cambiar_slot_activo(0)
	comprobar(datos.municion_actual == datos.capacidad_cargador, "%s completa la recarga mientras está guardada." % base.nombre)
	var espera := datos.proximo_disparo_usec
	comprobar(jugador.tirar_objeto(0), "%s puede soltarse con física." % base.nombre)
	await process_frame
	var tirada: ArmaFuego
	for hijo in mundo.get_children():
		if hijo is ArmaFuego and not hijo.is_queued_for_deletion():
			tirada = hijo
	comprobar(tirada != null and not tirada.freeze and tirada.datos_item.municion_actual == datos.capacidad_cargador and tirada.datos_item.proximo_disparo_usec == espera, "%s conserva cargador y cadencia al soltarla." % base.nombre)
	if tirada != null:
		tirada.queue_free()
	receptor.queue_free()
	for hijo in mundo.get_children():
		if hijo is Bala:
			hijo.queue_free()
	await process_frame


func _probar_mira() -> void:
	jugador.agregar_item(load("res://Objetos/Rifle/item_rifle.tres"))
	var mira: Control = jugador.mira_telescopica
	var fov: float = jugador.camera_3d.fov
	var arma: ArmaFuego = jugador.objeto_equipado_actual
	jugador._unhandled_input(accion(&"ui_apuntar"))
	comprobar(mira.visible and jugador.camera_3d.fov == arma.datos_item.fov_mira and not arma.visible and not jugador.hud.get_node("Mira").visible, "Clic derecho activa visor, zoom y oculta el arma y la cruz normal.")
	comprobar(jugador.controles_juego_habilitados() and mira.mouse_filter == Control.MOUSE_FILTER_IGNORE and mira.multiplicador_sensibilidad() < 1.0, "El visor permite controles y reduce la sensibilidad.")
	var datos := arma.datos_item as ArmaFuegoData
	datos.municion_actual = 1
	jugador.usar_item_equipado()
	comprobar(datos.municion_actual == 0 and mira.visible, "El rifle puede disparar su única bala mientras apunta.")
	jugador._input(accion(&"ui_apuntar", false))
	comprobar(not mira.visible and jugador.camera_3d.fov == fov and arma.visible and jugador.hud.get_node("Mira").visible, "Soltar clic derecho restaura el campo de visión y el arma.")
	jugador._unhandled_input(accion(&"ui_apuntar"))
	jugador.abrir_interfaz(jugador.menu_juego)
	comprobar(not mira.visible and jugador.camera_3d.fov == fov, "Abrir un menú cancela el zoom inmediatamente.")
	jugador._unhandled_input(accion(&"ui_apuntar"))
	comprobar(not mira.visible, "El menú bloquea apuntar.")
	jugador.cerrar_interfaz()
	jugador._unhandled_input(accion(&"ui_apuntar"))
	jugador.cambiar_slot_activo(1)
	comprobar(not mira.visible and jugador.camera_3d.fov == fov, "Cambiar de arma cancela el zoom.")
	jugador.agregar_item(load("res://Objetos/Pistola/item_pistola.tres"))
	jugador._unhandled_input(accion(&"ui_apuntar"))
	comprobar(not mira.visible, "La pistola no activa la mira telescópica.")
	jugador.cambiar_slot_activo(0)
	jugador._unhandled_input(accion(&"ui_apuntar"))
	root.focus_exited.emit()
	comprobar(not mira.visible and jugador.camera_3d.fov == fov, "Perder el foco de la ventana cancela el zoom.")
	jugador._unhandled_input(accion(&"ui_apuntar"))
	comprobar(jugador.tirar_objeto(0) and not mira.visible and jugador.camera_3d.fov == fov, "Soltar el rifle cancela el zoom.")
	jugador.agregar_item(load("res://Objetos/Rifle/item_rifle.tres"))
	jugador._unhandled_input(accion(&"ui_apuntar"))
	jugador.morir()
	comprobar(not mira.visible and jugador.camera_3d.fov == fov, "Morir cancela el zoom.")
	var mochila: MochilaMuerte
	for hijo in mundo.get_children():
		if hijo is MochilaMuerte:
			mochila = hijo
	comprobar(mochila != null and mochila.inventario.obtener_item(0) is ArmaFuegoData, "El rifle se conserva en la mochila al morir.")


func _capturar() -> void:
	mundo = (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	mundo.get_node("SpawnCriaturas").free()
	root.add_child(mundo)
	current_scene = mundo
	jugador = mundo.get_node("Player")
	jugador.set_physics_process(false)
	for ruta in ["res://Objetos/Escopeta/item_escopeta.tres", "res://Objetos/AK-47/item_ak47.tres", "res://Objetos/Rifle/item_rifle.tres"]:
		jugador.inventario.quitar_item(0)
		jugador.agregar_item(load(ruta))
		jugador._physics_process(0.01)
		jugador.animation_tree.advance(0.5)
		for i in range(12):
			await process_frame
		await RenderingServer.frame_post_draw
		var datos: ArmaFuegoData = jugador.inventario.obtener_item_activo()
		root.get_texture().get_image().save_png("res://.godot/arma-%s.png" % datos.id_item)
		if datos.id_item == &"ak47":
			for estado in ["movimiento", "disparo", "recarga"]:
				if estado == "movimiento":
					jugador.state_machine.start("CharacterArmature|Run", true)
				elif estado == "disparo":
					datos.municion_actual = 30
					jugador.usar_item_equipado()
				else:
					jugador._cancelar_disparo()
					jugador.municion.rellenar(datos.categoria_municion)
					jugador.objeto_equipado_actual.recargar()
				jugador.animation_tree.advance(0.15)
				for i in range(4):
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/arma-ak47-%s.png" % estado)
		if datos.mira_telescopica:
			jugador.mira_telescopica.establecer_apuntado(true)
			for i in range(5):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/arma-rifle-mira.png")
			jugador.mira_telescopica.cancelar()
	mundo.queue_free()
	await process_frame
	quit()
