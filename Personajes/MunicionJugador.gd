class_name MunicionJugador
extends Node

signal reserva_cambiada(categoria: int, cantidad: int)

@export_range(0, 9999, 1) var maximo_tirador: int = 15
@export_range(0, 9999, 1) var maximo_asalto: int = 200
@export_range(0, 9999, 1) var maximo_escopeta: int = 30
@export_range(0, 9999, 1) var maximo_pistola: int = 40

var reservas: Array[int] = [0, 0, 0, 0]


func maximo(categoria: int) -> int:
	match categoria:
		ArmaFuegoData.CategoriaMunicion.TIRADOR:
			return maximo_tirador
		ArmaFuegoData.CategoriaMunicion.ASALTO:
			return maximo_asalto
		ArmaFuegoData.CategoriaMunicion.ESCOPETA:
			return maximo_escopeta
		ArmaFuegoData.CategoriaMunicion.PISTOLA:
			return maximo_pistola
	return 0


func obtener(categoria: int) -> int:
	return reservas[categoria] if categoria >= 0 and categoria < reservas.size() else 0


func rellenar(categoria: int) -> int:
	return agregar(categoria, maximo(categoria))


func agregar(categoria: int, cantidad: int) -> int:
	if categoria < 0 or categoria >= reservas.size() or cantidad <= 0:
		return 0
	var anterior := reservas[categoria]
	reservas[categoria] = mini(maximo(categoria), anterior + cantidad)
	var agregado := reservas[categoria] - anterior
	if agregado > 0:
		reserva_cambiada.emit(categoria, reservas[categoria])
	return agregado


func consumir(categoria: int, cantidad: int) -> int:
	if categoria < 0 or categoria >= reservas.size() or cantidad <= 0:
		return 0
	var consumido := mini(reservas[categoria], cantidad)
	reservas[categoria] -= consumido
	if consumido > 0:
		reserva_cambiada.emit(categoria, reservas[categoria])
	return consumido
