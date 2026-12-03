extends SceneTree

# Ejecutar: Godot --headless --path . --script res://tests/vitales.gd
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


func _run() -> void:
	var mundo := preload("res://tests/MundoPrueba.gd").crear()
	# El origen global no es cero: también prueba el umbral relativo de vacío.
	mundo.position = Vector3(10, 20, 30)
	root.add_child(mundo)
	current_scene = mundo
	await physics_frame
	await physics_frame
	var jugador = mundo.get_node("Player")
	jugador.set_physics_process(false)
	var estadisticas := jugador.estadisticas as EstadisticasVitales
	var hud = jugador.hud

	comprobar(estadisticas.vida_actual == 100 and estadisticas.stamina_actual == 200, "La partida debe comenzar con vida y stamina llenas.")
	comprobar(hud.barra_vida.value == 100 and hud.barra_stamina.value == 200, "Las barras deben mostrar los valores iniciales.")
	comprobar(jugador.dinero == 100 and hud.texto_dinero.text == "Dinero: $100", "El dinero inicial debe verse en el HUD.")
	jugador.recibir_danio(40)
	comprobar(estadisticas.vida_actual == 60 and hud.barra_vida.value == 60, "El daño debe reducir vida y actualizar la barra.")
	estadisticas.actualizar(4.9)
	comprobar(estadisticas.vida_actual == 60, "La vida no debe regenerarse antes de la espera.")
	estadisticas.actualizar(1.1)
	comprobar(is_equal_approx(estadisticas.vida_actual, 62), "Cruzar la espera debe regenerar únicamente el tiempo que sobra.")
	jugador.recibir_danio(2)
	estadisticas.actualizar(4.0)
	comprobar(estadisticas.vida_actual == 60, "Recibir daño debe reiniciar la espera de regeneración.")
	jugador.recibir_danio(-10)
	estadisticas.curar(-10)
	comprobar(estadisticas.vida_actual == 60, "Daño y curación negativos no deben cambiar la vida.")
	estadisticas.curar(10000)
	comprobar(estadisticas.vida_actual == 100, "Curar no debe superar la vida máxima.")

	comprobar_consumo_stamina(estadisticas, hud)
	# Simular pasos deterministas para comprobar consumo por segundo y agotamiento.
	Input.action_press("ui_correr")
	jugador._physics_process(0.5)
	comprobar(estadisticas.stamina_actual == 200, "Mantener Shift quieto no debe gastar stamina.")
	Input.action_press("ui_up")
	jugador._physics_process(0.5)
	comprobar(is_equal_approx(estadisticas.stamina_actual, 191), "Correr medio segundo debe gastar 9 de stamina.")
	comprobar(is_equal_approx(Vector2(jugador.velocity.x, jugador.velocity.z).length(), jugador.run_speed), "Con stamina se debe usar la velocidad de carrera.")
	estadisticas.consumir_stamina(estadisticas.stamina_actual)
	jugador._physics_process(0.016)
	comprobar(jugador.carrera_agotada and is_equal_approx(Vector2(jugador.velocity.x, jugador.velocity.z).length(), jugador.walk_speed), "Sin stamina debe pasar a caminar.")
	jugador._physics_process(0.5)
	comprobar(jugador.carrera_agotada and estadisticas.stamina_actual == 0, "Mantener Shift agotado no debe alternar carrera cada frame.")
	estadisticas.actualizar(2.5)
	jugador._physics_process(0.1)
	comprobar(not jugador.carrera_agotada and jugador.current_anim == "CharacterArmature|Run", "Recuperar el umbral debe permitir correr de nuevo.")
	Input.action_release("ui_correr")
	Input.action_release("ui_up")

	var datos := load("res://Objetos/Bat/item_bat.tres") as ItemData
	jugador.agregar_item(datos)
	jugador._limpiar_mano()
	var espia := ItemEspia.new()
	jugador.mano_jugador.add_child(espia)
	jugador.objeto_equipado_actual = espia
	estadisticas.restaurar()
	jugador.usar_item_equipado()
	comprobar(espia.usos == 1 and estadisticas.stamina_actual == 185, "Usar el bate debe gastar su costo de 15.")
	estadisticas.consumir_stamina(180)
	jugador.usar_item_equipado()
	comprobar(espia.usos == 1 and estadisticas.stamina_actual == 5, "Sin stamina suficiente no debe ejecutar ni gastar el ataque.")
	comprobar(hud.tiene_mensaje("Stamina insuficiente."), "Debe mostrar por qué no pudo atacar.")
	estadisticas.actualizar(0.5)
	comprobar(estadisticas.stamina_actual == 5, "Un intento fallido no debe regenerar stamina inmediatamente.")
	var antes := estadisticas.stamina_actual
	jugador.abrir_interfaz(jugador.menu_juego)
	jugador.usar_item_equipado()
	Input.action_press("ui_up")
	Input.action_press("ui_correr")
	jugador._physics_process(0.1)
	Input.action_release("ui_up")
	Input.action_release("ui_correr")
	comprobar(espia.usos == 1 and estadisticas.stamina_actual == antes, "Una interfaz abierta debe impedir ataques y consumo de carrera.")
	jugador.cerrar_interfaz()
	jugador._limpiar_mano()
	jugador.usar_item_equipado()
	comprobar(estadisticas.stamina_actual == antes, "No tener objeto equipado no debe gastar stamina.")
	jugador.equipar_item_actual()

	var muertes := {"cantidad": 0}
	estadisticas.murio.connect(func(): muertes.cantidad += 1)
	jugador.dinero = 101
	jugador.global_position += Vector3(8, 2, 8)
	jugador.rotation.y = 1.0
	jugador._inclinar_camara(-0.5 / jugador.mouse_sensitivity)
	jugador.velocity = Vector3(7, -20, 4)
	jugador.abrir_interfaz(jugador.menu_juego)
	jugador.recibir_danio(10000)
	comprobar(jugador.esta_muerto and estadisticas.vida_actual == 0 and hud.barra_vida.value == 0, "El daño letal debe causar muerte y vaciar la barra.")
	comprobar(jugador.dinero == 80 and hud.texto_dinero.text == "Dinero: $80", "Morir debe descontar 20 %, redondeado hacia arriba.")
	comprobar(not jugador.controles_juego_habilitados() and not jugador.menu_juego.visible and jugador.velocity == Vector3.ZERO, "Morir debe cerrar interfaces y bloquear controles.")
	jugador.recibir_danio(10000)
	jugador.morir()
	estadisticas.actualizar(100)
	estadisticas.curar(100)
	comprobar(jugador.dinero == 80 and muertes.cantidad == 1, "Daño repetido no debe duplicar la muerte ni la penalización.")
	comprobar(estadisticas.vida_actual == 0, "La curación y regeneración no deben revivir por sí solas.")
	jugador._physics_process(jugador.demora_reaparicion * 0.5)
	comprobar(jugador.esta_muerto, "No debe reaparecer antes de la demora configurada.")
	jugador._physics_process(jugador.demora_reaparicion)
	comprobar(not jugador.esta_muerto and jugador.controles_juego_habilitados(), "Reaparecer debe recuperar los controles.")
	comprobar(jugador.global_transform.is_equal_approx(jugador.transform_inicial) and is_equal_approx(jugador.pivote_camara.rotation.x, jugador.inclinacion_camara_inicial), "Debe volver a la posición y orientación iniciales.")
	comprobar(jugador.velocity == Vector3.ZERO and not jugador.salto_solicitado, "No debe conservar la velocidad de caída ni un salto pendiente.")
	comprobar(estadisticas.vida_actual == 100 and estadisticas.stamina_actual == 200 and hud.barra_stamina.value == 200, "Reaparecer debe llenar vida, stamina y barras.")
	comprobar(jugador.barra_herramientas[0] == null and jugador.objeto_equipado_actual == null, "La muerte debe vaciar el espacio de arma y reaparecer sin equipamiento.")

	jugador.dinero = 0
	jugador.global_position.y = jugador.transform_inicial.origin.y - jugador.profundidad_vacio + 0.5
	jugador.velocity = Vector3.ZERO
	jugador._physics_process(0.001)
	comprobar(not jugador.esta_muerto, "Estar por encima del límite de vacío no debe causar muerte.")
	jugador.abrir_interfaz(jugador.menu_juego)
	jugador.global_position.y = jugador.transform_inicial.origin.y - jugador.profundidad_vacio - 1
	jugador._physics_process(0.016)
	comprobar(jugador.esta_muerto and muertes.cantidad == 2, "Caer bajo el umbral debe causar muerte incluso con una interfaz abierta.")
	comprobar(jugador.dinero == 0, "Morir sin dinero no debe crear un saldo negativo.")
	jugador._physics_process(jugador.demora_reaparicion)
	comprobar(jugador.global_position.is_equal_approx(jugador.transform_inicial.origin), "Morir en el vacío debe devolver al origen global guardado.")
	jugador._physics_process(0.016)
	comprobar(not jugador.esta_muerto and muertes.cantidad == 2, "Reaparecer no debe iniciar otra muerte por la caída anterior.")

	mundo.queue_free()
	await process_frame
	print("Vitales: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)


func comprobar_consumo_stamina(estadisticas: EstadisticasVitales, hud: Control) -> void:
	comprobar(estadisticas.consumir_stamina(40), "Un consumo válido debe aceptarse.")
	comprobar(estadisticas.stamina_actual == 160 and hud.barra_stamina.value == 160, "Consumir debe actualizar stamina y barra.")
	comprobar(not estadisticas.consumir_stamina(1000) and not estadisticas.consumir_stamina(-1) and estadisticas.stamina_actual == 160, "Consumos inválidos no deben alterar stamina.")
	estadisticas.actualizar(0.5)
	comprobar(estadisticas.stamina_actual == 160, "La stamina debe esperar antes de regenerarse.")
	estadisticas.actualizar(1.0)
	comprobar(estadisticas.stamina_actual == 170, "La regeneración debe respetar el tiempo que cruza la espera.")
	estadisticas.actualizar(100)
	comprobar(estadisticas.stamina_actual == 200 and hud.barra_stamina.value == 200, "La regeneración no debe exceder el máximo.")
	estadisticas.restaurar()
