class_name CreatureActivationManager
extends Node

signal actividad_actualizada(activas: int, congeladas: int)

@export var player: Node3D
@export_range(0.0, 1000.0, 1.0) var activation_distance: float = 100.0
@export_range(0.0, 1000.0, 1.0) var deactivation_distance: float = 110.0
@export_range(0.05, 10.0, 0.05) var activation_check_interval: float = 0.5

@export_range(110.0, 500.0, 10.0) var visibility_distance: float = 180.0

var _criaturas: Dictionary[int, Enemigo] = {}
var _temporales: Dictionary[int, bool] = {}
var _temporizador: Timer
var comprobaciones_distancia: int = 0


func _ready() -> void:
	_temporizador = Timer.new()
	_temporizador.name = "ComprobarDistancias"
	_temporizador.process_callback = Timer.TIMER_PROCESS_PHYSICS
	_temporizador.wait_time = maxf(activation_check_interval, 0.05)
	_temporizador.timeout.connect(comprobar_actividad)
	add_child(_temporizador)
	_temporizador.start()


func registrar(criatura: Enemigo, temporal: bool = false) -> void:
	var id := criatura.get_instance_id()
	if _criaturas.has(id):
		return
	_criaturas[id] = criatura
	if temporal:
		_temporales[id] = true
	criatura.configurar_distancia_visual(visibility_distance)
	criatura.tree_exited.connect(_al_salir.bind(id), CONNECT_ONE_SHOT)
	_actualizar_jugador()
	_aplicar_distancia(criatura)


func _al_salir(id: int) -> void:
	_criaturas.erase(id)
	_temporales.erase(id)


func _actualizar_jugador() -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		player = get_tree().get_first_node_in_group("Jugador") as Node3D


func comprobar_actividad() -> void:
	_actualizar_jugador()
	var activas := 0
	var congeladas := 0
	for criatura in _criaturas.values():
		if not is_instance_valid(criatura) or criatura.is_queued_for_deletion():
			continue
		if criatura.estado == Enemigo.Estado.MUERTO:
			continue
		_aplicar_distancia(criatura)
		if criatura.congelada_por_distancia:
			congeladas += 1
		else:
			activas += 1
	if _temporizador != null:
		_temporizador.wait_time = maxf(activation_check_interval, 0.05)
	actividad_actualizada.emit(activas, congeladas)


func _aplicar_distancia(criatura: Enemigo) -> void:
	if criatura.estado == Enemigo.Estado.MUERTO:
		return
	if not is_instance_valid(player):
		criatura.establecer_actividad(false)
		return
	if _temporales.has(criatura.get_instance_id()) and criatura.interaccion_activa():
		criatura.establecer_actividad(true)
		return
	var diferencia := Vector2(criatura.global_position.x - player.global_position.x, criatura.global_position.z - player.global_position.z)
	var distancia := activation_distance if criatura.congelada_por_distancia else maxf(deactivation_distance, activation_distance)
	comprobaciones_distancia += 1
	criatura.establecer_actividad(diferencia.length_squared() <= distancia * distancia)


func cantidad_registrada() -> int:
	return _criaturas.size()
