class_name TablaBotin
extends Resource

@export_range(0, 1000, 1) var cantidad_total: int = 0
@export var opciones: Array[BotinOpcion] = []


func elegir_tipo() -> int:
	var peso_total: float = 0.0
	for opcion in opciones:
		if opcion != null:
			peso_total += maxf(opcion.peso, 0.0)
	if peso_total <= 0.0:
		return -1
	var sorteo := randf() * peso_total
	for opcion in opciones:
		if opcion == null or opcion.peso <= 0.0:
			continue
		sorteo -= opcion.peso
		if sorteo <= 0.0:
			return opcion.tipo
	return opciones.back().tipo
