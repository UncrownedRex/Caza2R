class_name EstadisticasVitales
extends Node

signal vida_cambiada(actual: float, maxima: float)
signal stamina_cambiada(actual: float, maxima: float)
signal murio

@export_group("Vida")
@export_range(1.0, 10000.0, 1.0) var vida_maxima: float = 100.0
@export_range(0.0, 1000.0, 0.5) var regeneracion_vida: float = 2.0
@export_range(0.0, 60.0, 0.1) var espera_regeneracion_vida: float = 5.0

@export_group("Stamina")
@export_range(1.0, 10000.0, 1.0) var stamina_maxima: float = 200.0
@export_range(0.0, 1000.0, 0.5) var regeneracion_stamina: float = 20.0
@export_range(0.0, 60.0, 0.1) var espera_regeneracion_stamina: float = 1.0

var vida_actual: float = 0.0
var stamina_actual: float = 0.0
var _tiempo_sin_danio: float = 0.0
var _tiempo_sin_consumo: float = 0.0


func _ready() -> void:
	vida_maxima = maxf(vida_maxima, 1.0)
	stamina_maxima = maxf(stamina_maxima, 1.0)
	restaurar()


func recibir_danio(cantidad: float) -> void:
	if cantidad <= 0.0 or vida_actual <= 0.0:
		return
	_tiempo_sin_danio = 0.0
	_establecer_vida(vida_actual - cantidad)
	if vida_actual == 0.0:
		murio.emit()


func curar(cantidad: float) -> void:
	if cantidad > 0.0 and vida_actual > 0.0:
		_establecer_vida(vida_actual + cantidad)


func consumir_stamina(cantidad: float) -> bool:
	if cantidad < 0.0 or vida_actual <= 0.0 or stamina_actual < cantidad:
		return false
	if cantidad > 0.0:
		_tiempo_sin_consumo = 0.0
		_establecer_stamina(stamina_actual - cantidad)
	return true


# El controlador llama una vez por paso de física; la regeneración no depende del FPS.
func actualizar(delta: float, permitir_regeneracion_stamina: bool = true) -> void:
	if vida_actual <= 0.0 or delta <= 0.0:
		return
	var tiempo_anterior := _tiempo_sin_danio
	_tiempo_sin_danio += delta
	var tiempo_regenerando := maxf(_tiempo_sin_danio - espera_regeneracion_vida, 0.0) - maxf(tiempo_anterior - espera_regeneracion_vida, 0.0)
	_establecer_vida(vida_actual + regeneracion_vida * tiempo_regenerando)

	if permitir_regeneracion_stamina:
		tiempo_anterior = _tiempo_sin_consumo
		_tiempo_sin_consumo += delta
		tiempo_regenerando = maxf(_tiempo_sin_consumo - espera_regeneracion_stamina, 0.0) - maxf(tiempo_anterior - espera_regeneracion_stamina, 0.0)
		_establecer_stamina(stamina_actual + regeneracion_stamina * tiempo_regenerando)


func restaurar_partida(vida: float, stamina: float) -> void:
	_tiempo_sin_danio = 0.0
	_tiempo_sin_consumo = 0.0
	_establecer_vida(vida)
	_establecer_stamina(stamina)


func restaurar() -> void:
	_tiempo_sin_danio = 0.0
	_tiempo_sin_consumo = 0.0
	_establecer_vida(vida_maxima)
	_establecer_stamina(stamina_maxima)


func _establecer_vida(valor: float) -> void:
	var nueva_vida := clampf(valor, 0.0, vida_maxima)
	if nueva_vida != vida_actual:
		vida_actual = nueva_vida
		vida_cambiada.emit(vida_actual, vida_maxima)


func _establecer_stamina(valor: float) -> void:
	var nueva_stamina := clampf(valor, 0.0, stamina_maxima)
	if nueva_stamina != stamina_actual:
		stamina_actual = nueva_stamina
		stamina_cambiada.emit(stamina_actual, stamina_maxima)
