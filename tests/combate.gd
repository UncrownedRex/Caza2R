extends SceneTree

# Receptores de prueba: no añade enemigos ni modifica el mapa del juego.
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
	_run.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func crear_receptor(mundo: Node3D, posicion: Vector3) -> ReceptorPrueba:
	var receptor := ReceptorPrueba.new()
	# Dos formas comprueban que un mismo cuerpo no recibe dos daños.
	for desplazamiento in [-0.1, 0.1]:
		var colision := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(0.3, 1.2, 0.3)
		colision.shape = caja
		colision.position = Vector3(desplazamiento, 0.8, 0)
		receptor.add_child(colision)
	mundo.add_child(receptor)
	receptor.global_position = posicion
	return receptor


func _run() -> void:
	var mundo := preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	await physics_frame
	await physics_frame
	var jugador = mundo.get_node("Player")
	jugador.set_physics_process(false)
	var datos := load("res://Objetos/Bat/item_bat.tres") as ArmaBlancaData
	var datos_katana := load("res://Objetos/Katana/item_katana.tres") as ArmaBlancaData
	var katana_mundo := mundo.get_node("Katana") as ArmaBlanca
	jugador.agregar_item(datos)
	var arma := jugador.objeto_equipado_actual as ArmaBlanca
	var esqueleto := jugador.get_node("Personaje/RootNode/CharacterArmature/Skeleton3D") as Skeleton3D
	var anclaje_camara := esqueleto.get_node_or_null("CameraCabeza") as BoneAttachment3D
	var objetivo_camara := anclaje_camara.get_node_or_null("ObjetivoCamara") as Node3D
	var pivote_camara := jugador.get_node_or_null("SoporteCamara/PivoteCamara") as Node3D
	comprobar(anclaje_camara != null and anclaje_camara.bone_name == "Head", "La camara debe tener un BoneAttachment3D unido al hueso Head.")
	comprobar(objetivo_camara != null and objetivo_camara.get_parent() == anclaje_camara, "El objetivo de la camara debe seguir directamente la cabeza.")
	comprobar(jugador.camera_3d.get_parent() == pivote_camara, "La camara debe ser hija del pivote vertical de la cabeza.")
	comprobar(jugador.soporte_camara.get_parent() == jugador and jugador.suavizado_camara > 0.0, "El soporte de camara debe suavizar el movimiento de la cabeza.")
	comprobar(anclaje_camara.bone_idx == esqueleto.find_bone("Head"), "El anclaje de la camara debe resolver el hueso Head del esqueleto.")
	jugador._inclinar_camara(100000)
	comprobar(is_equal_approx(pivote_camara.rotation.x, deg_to_rad(-80)), "La inclinacion vertical de la camara debe detenerse a 80 grados.")
	comprobar(datos.danio == 20 and datos.animacion_golpe == &"CharacterArmature|Sword_Slash", "El bate debe tener 20 de daño y la animación común de armas blancas.")
	comprobar(datos_katana != null and datos_katana.danio == 50 and datos_katana.animacion_golpe == &"CharacterArmature|Sword_Slash", "La katana debe reutilizar el arma blanca con 50 de daño.")
	comprobar(katana_mundo != null and katana_mundo.datos_item == datos_katana, "La katana del mapa debe usar ArmaBlanca y sus datos.")
	comprobar(arma.portador == jugador and arma.esta_equipado, "El arma equipada debe conocer a su portador.")
	comprobar(jugador.animation_player.get_animation(datos.animacion_golpe).loop_mode == Animation.LOOP_NONE, "El golpe no debe repetirse como un bucle.")
	comprobar(jugador.animation_player.get_animation(jugador.ANIMACION_MUERTE).loop_mode == Animation.LOOP_NONE, "La muerte no debe repetirse como un bucle.")

	var origen: Vector3 = jugador.global_position
	var cercano := crear_receptor(mundo, origen + Vector3(0, 0, -1.2))
	var lejano := crear_receptor(mundo, origen + Vector3(0, 0, -4))
	var detras := crear_receptor(mundo, origen + Vector3(0, 0, 1.2))
	var lateral := crear_receptor(mundo, origen + Vector3(3, 0, -1.2))
	await physics_frame
	await physics_frame
	jugador.usar_item_equipado()
	jugador.animation_tree.advance(0)
	comprobar(jugador.golpe_en_curso and jugador.state_machine.get_current_node() == datos.animacion_golpe, "Usar el bate debe iniciar Sword_Slash en AnimationTree.")
	comprobar(jugador.estadisticas.stamina_actual == 185 and cercano.vida == 100, "El golpe debe gastar stamina al iniciar y esperar para hacer daño.")
	var pose_inicial := esqueleto.get_bone_global_pose(39)
	jugador.animation_tree.advance(0.2)
	comprobar(not esqueleto.get_bone_global_pose(39).is_equal_approx(pose_inicial), "La animación debe cambiar realmente la pose de la mano.")
	jugador.usar_item_equipado()
	comprobar(jugador.estadisticas.stamina_actual == 185, "Repetir clic durante el golpe no debe gastar más stamina.")
	jugador._physics_process(0.2)
	comprobar(cercano.vida == 100, "El daño no debe aplicarse antes del instante de impacto.")
	jugador._physics_process(0.2)
	comprobar(cercano.vida == 80 and cercano.impactos == 1, "Un golpe debe quitar exactamente 20 de vida una sola vez por cuerpo.")
	var numeros_danio: Array[Node] = jugador.hud.numeros_danio.get_children()
	comprobar(numeros_danio.size() == 1 and (numeros_danio[0] as Label).text == "20", "El golpe del bate debe mostrar 20 de daño en el HUD.")
	comprobar(lejano.vida == 100 and detras.vida == 100 and lateral.vida == 100, "El golpe solo debe alcanzar cuerpos cercanos delante del jugador.")
	comprobar(jugador.estadisticas.vida_actual == 100, "El jugador no debe golpearse a sí mismo.")
	jugador._physics_process(0.2)
	comprobar(cercano.vida == 80 and cercano.impactos == 1, "Mantener la animación activa no debe repetir daño.")
	jugador._physics_process(0.5)
	jugador.animation_tree.advance(0)
	comprobar(not jugador.golpe_en_curso and jugador.state_machine.get_current_node() == &"CharacterArmature|Idle_Sword", "Terminar el golpe debe devolver al reposo de arma blanca.")

	# Un obstáculo físico debe impedir golpear a través de paredes.
	var pared := StaticBody3D.new()
	var colision := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(2, 2, 0.1)
	colision.shape = caja
	pared.add_child(colision)
	mundo.add_child(pared)
	pared.global_position = origen + Vector3(0, 1, -0.6)
	await physics_frame
	await physics_frame
	jugador.estadisticas.restaurar()
	jugador.usar_item_equipado()
	jugador._physics_process(0.4)
	comprobar(cercano.vida == 80, "Una pared debe bloquear el daño aunque el objetivo esté dentro del alcance.")
	jugador._physics_process(0.7)
	pared.queue_free()
	await physics_frame
	await physics_frame

	# Cambiar de espacio cancela el impacto pendiente y conserva la espera.
	jugador.usar_item_equipado()
	jugador.cambiar_slot_activo(1)
	jugador.cambiar_slot_activo(0)
	var stamina_antes: float = jugador.estadisticas.stamina_actual
	jugador.usar_item_equipado()
	comprobar(not jugador.golpe_en_curso and jugador.estadisticas.stamina_actual == stamina_antes, "Cambiar de arma no debe permitir eludir la espera entre golpes.")
	jugador._physics_process(1.1)
	comprobar(cercano.vida == 80, "Cambiar de arma debe cancelar el daño pendiente.")
	jugador.usar_item_equipado()
	jugador.abrir_interfaz(jugador.menu_juego)
	jugador._physics_process(1.1)
	comprobar(not jugador.golpe_en_curso and cercano.vida == 80, "Abrir una interfaz debe cancelar el golpe antes del impacto.")
	jugador.cerrar_interfaz()
	jugador.estadisticas.consumir_stamina(jugador.estadisticas.stamina_actual)
	jugador.usar_item_equipado()
	comprobar(not jugador.golpe_en_curso and cercano.vida == 80, "Sin stamina no debe iniciar animación ni infligir daño.")

	jugador.estadisticas.restaurar()
	jugador.usar_item_equipado()
	Input.action_press("ui_up")
	jugador._physics_process(0.1)
	Input.action_release("ui_up")
	jugador.animation_tree.advance(0)
	comprobar(jugador.state_machine.get_current_node() == datos.animacion_golpe, "Caminar no debe interrumpir la animación de golpe.")
	jugador.demora_reaparicion = 0.1
	jugador.morir()
	jugador.animation_tree.advance(0)
	comprobar(jugador.esta_muerto and not jugador.golpe_en_curso and jugador.state_machine.get_current_node() == jugador.ANIMACION_MUERTE, "Morir debe cancelar el golpe e iniciar Death.")
	var duracion_muerte: float = jugador.animation_player.get_animation(jugador.ANIMACION_MUERTE).length
	comprobar(jugador._tiempo_reaparicion >= duracion_muerte, "La reaparición debe esperar a que termine la animación de muerte.")
	jugador.animation_tree.advance(duracion_muerte + 0.1)
	comprobar(jugador.state_machine.get_current_node() == jugador.ANIMACION_MUERTE, "El personaje debe mantener la pose de muerte hasta reaparecer.")
	jugador._physics_process(0.5)
	comprobar(jugador.esta_muerto and cercano.vida == 80, "La muerte debe impedir el impacto pendiente y esperar antes de revivir.")
	jugador._physics_process(duracion_muerte)
	comprobar(jugador.barra_herramientas[0] == null, "Morir debe soltar el bate antes de reaparecer.")
	jugador.agregar_item(datos)
	jugador.animation_tree.advance(0)
	comprobar(not jugador.esta_muerto and jugador.state_machine.get_current_node() == &"CharacterArmature|Idle_Sword", "Recoger otra vez el bate debe restaurar el reposo de arma blanca.")
	comprobar(jugador.global_position.is_equal_approx(jugador.transform_inicial.origin), "La animación de muerte no debe alterar el punto de reaparición.")
	jugador.usar_item_equipado()
	comprobar(jugador.golpe_en_curso, "Reaparecer debe permitir volver a golpear.")
	jugador._cancelar_golpe()
	jugador._espera_entre_golpes = 0.0
	comprobar(jugador.agregar_item(datos_katana), "La katana debe poder recogerse en un espacio libre.")
	jugador.cambiar_slot_activo(1)
	var katana_equipada := jugador.objeto_equipado_actual as ArmaBlanca
	comprobar(katana_equipada != null and katana_equipada.datos_item == jugador.inventario.obtener_item_activo() and katana_equipada.datos_item.id_item == datos_katana.id_item, "La katana recogida debe equiparse usando los datos de su ejemplar.")
	jugador.usar_item_equipado()
	jugador._physics_process(0.4)
	comprobar(cercano.vida == 30 and cercano.impactos == 2, "Un golpe de katana debe causar exactamente 50 de daño una sola vez.")
	comprobar(jugador.hud.numeros_danio.get_child_count() > 0 and (jugador.hud.numeros_danio.get_child(jugador.hud.numeros_danio.get_child_count() - 1) as Label).text == "50", "La katana debe mostrar 50 de daño en el HUD.")

	mundo.queue_free()
	await process_frame
	print("Combate: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	root.get_node("Sesion").salir(1 if fallos else 0)
