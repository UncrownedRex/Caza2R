extends SceneTree

var fallos := 0

func verificar(ok: bool, mensaje: String) -> void:
	if not ok:
		fallos += 1
		push_error(mensaje)

func _initialize() -> void:
	probar.call_deferred()

func probar() -> void:
	var mundo: Node3D = load("res://Mapa/main.tscn").instantiate()
	root.add_child(mundo)
	current_scene = mundo
	var gestor: CreatureSpawnManager = mundo.get_node("SpawnCriaturas")
	var jugador = gestor.player
	jugador.set_physics_process(false)
	var reloj: SistemaDias = mundo.get_node("SistemaDias")
	paused = true
	var antes := reloj.hora
	for i in 4:
		await process_frame
	verificar(reloj.hora == antes, "Pausa conserva la hora.")
	paused = false
	reloj.set_process(false)
	reloj.hora = 0
	reloj._process(60)
	var luz := reloj.sol.light_energy
	reloj._process(360)
	verificar(reloj.sol.light_energy < luz, "La noche debe oscurecer el bosque.")
	reloj._process(300)
	verificar(is_zero_approx(reloj.hora) and reloj.dia_actual == 1, "Ciclo de 720 segundos sin cerrar jornada.")
	var caballo: Comerciante = mundo.get_node("Mapa/Stand/CompradorOro")
	jugador.global_position = caballo.global_position + Vector3(1.5, 0.05, 0)
	for i in 3:
		await physics_frame
	caballo.abrir(jugador)
	verificar(jugador.ui_comercio.comerciante == caballo, "Abrir puesto del caballo.")
	for i in 3:
		jugador.inventario.agregar_item(CatalogoRecursos.datos(3))
	var saldo: int = jugador.dinero
	verificar(jugador.comercio.operar(caballo, &"oro", 1, true, 1).is_empty(), "Venta individual.")
	while Time.get_ticks_msec() < jugador.comercio._proxima_operacion:
		await process_frame
	var error: String = jugador.comercio.operar(caballo, &"oro", 2, true, 2)
	verificar(error.is_empty(), "Venta del resto: " + error)
	verificar(not jugador.comercio.operar(caballo, &"oro", 2, true, 2).is_empty(), "Rechazar reenvío.")
	verificar(jugador.dinero == saldo + 150 and jugador.comercio.cantidad_recurso(&"oro") == 0, "Saldo e inventario tras vender.")
	jugador.cerrar_interfaz()
	gestor._actualizar_aviso_zona(1)
	await create_timer(2.0).timeout
	jugador.global_position = Vector3(-80, 1, 300)
	gestor._actualizar_aviso_zona(1)
	var etiqueta: Label = jugador.hud._mensajes_por_clave.get(&"zona_peligro")
	await create_timer(2.8).timeout
	verificar(is_instance_valid(etiqueta) and etiqueta.modulate.a == 1, "Zona nueva permanece opaca.")
	await create_timer(0.7).timeout
	verificar(is_instance_valid(etiqueta) and etiqueta.modulate.a < 1 and etiqueta.modulate.a > 0, "Fade progresivo.")
	await create_timer(0.7).timeout
	verificar(not is_instance_valid(etiqueta), "Aviso retirado al terminar.")
	print("Previas fase 5: ", fallos, " fallos.")
	mundo.free()
	quit(int(fallos > 0))
