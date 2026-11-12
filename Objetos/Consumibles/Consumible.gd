class_name Consumible
extends ItemMundo

var _consumiendo: bool = false
var _tiempo: float = 0.0


func puede_ejecutar_accion() -> bool:
	return esta_equipado and not _consumiendo and not is_queued_for_deletion() and is_instance_valid(portador) and datos_item is ConsumibleData and portador.controles_juego_habilitados()


func ejecutar_accion() -> void:
	if puede_ejecutar_accion() and portador.estadisticas.vida_actual < portador.estadisticas.vida_maxima:
		_consumiendo = true
		_tiempo = 0.0
		portador.hud.actualizar_consumo(0.0)
	else:
		if esta_equipado and is_instance_valid(portador) and datos_item is ConsumibleData and portador.estadisticas.vida_actual >= portador.estadisticas.vida_maxima:
			portador.mostrar_mensaje("La vida ya está al máximo.")


func _physics_process(delta: float) -> void:
	if not _consumiendo:
		return
	if not is_instance_valid(portador) or not portador.controles_juego_habilitados() or not Input.is_action_pressed("ui_atacar") or not esta_equipado:
		cancelar_consumo()
		return
	_tiempo += delta
	portador.hud.actualizar_consumo(_tiempo / (datos_item as ConsumibleData).duracion_consumo)
	if _tiempo >= (datos_item as ConsumibleData).duracion_consumo:
		cancelar_consumo()
		portador.consumir_item_equipado(self)


func cancelar_consumo() -> void:
	_consumiendo = false
	_tiempo = 0.0
	if is_instance_valid(portador):
		portador.hud.ocultar_consumo()
