class_name Inventario
extends Node

signal contenido_cambiado
signal slot_activo_cambiado(indice: int)
signal peso_cambiado(actual: float, maximo: float)

enum Resultado { OK, SIN_ESPACIO, SIN_CAPACIDAD, NO_COMPATIBLE }

@export_range(1, 3, 1) var cantidad_slots: int = 3
@export_range(0, 20, 1) var cantidad_mochila: int = 20
@export_range(0.1, 1000.0, 0.1) var capacidad_peso: float = 30.0

# Una ubicación por ejemplar: 0..2 barra, 3..22 mochila. La mano solo lo representa.
var _items: Array[ItemData] = []
var items: Array[ItemData]:
	get:
		return _items.duplicate()
var slot_activo: int = 0
var peso_total: float:
	get:
		var total := 0.0
		for item in _items:
			if item != null:
				total += item.peso
		return total


func _ready() -> void:
	_items.resize(cantidad_slots + cantidad_mochila)
	slot_activo = clampi(slot_activo, 0, cantidad_slots - 1)


func acepta_en(indice: int, item: ItemData) -> bool:
	return indice >= 0 and indice < _items.size() and (item == null or indice >= cantidad_slots or item.admite_barra_rapida())


func _buscar_espacio(item: ItemData, preferido: int = -1) -> int:
	if acepta_en(preferido, item) and _items[preferido] == null:
		return preferido
	# Las armas ocupan primero la barra; los recursos solo la mochila.
	for indice in range(_items.size()):
		if _items[indice] == null and acepta_en(indice, item):
			return indice
	return -1


func validar_insercion(item: ItemData) -> Resultado:
	if item == null or item.categoria == ItemData.Categoria.MUNICION:
		return Resultado.NO_COMPATIBLE
	if _buscar_espacio(item) < 0:
		return Resultado.SIN_ESPACIO
	if peso_total + item.peso > capacidad_peso:
		return Resultado.SIN_CAPACIDAD
	return Resultado.OK


func mensaje_rechazo(item: ItemData) -> String:
	match validar_insercion(item):
		Resultado.SIN_ESPACIO:
			return "Inventario lleno: no hay casillas compatibles libres."
		Resultado.SIN_CAPACIDAD:
			return "No hay capacidad de carga suficiente."
		Resultado.NO_COMPATIBLE:
			return "Este objeto no se almacena en casillas."
	return ""


func agregar_item(item: ItemData, preferido: int = -1) -> int:
	if validar_insercion(item) != Resultado.OK:
		return -1
	var indice := _buscar_espacio(item, preferido)
	# Cada unidad tiene datos propios, incluyendo cargador y recarga pendiente.
	_items[indice] = item.duplicate(true) as ItemData
	_items[indice].changed.connect(_notificar)
	_notificar()
	return indice


func obtener_item(indice: int) -> ItemData:
	return _items[indice] if indice >= 0 and indice < _items.size() else null


func obtener_item_activo() -> ItemData:
	return obtener_item(slot_activo)


func quitar_item_activo() -> ItemData:
	return quitar_item(slot_activo)


func quitar_item(indice: int) -> ItemData:
	var item := obtener_item(indice)
	if item != null:
		item.changed.disconnect(_notificar)
		_items[indice] = null
		_notificar()
	return item


func mover_item(origen: int, destino: int) -> bool:
	if origen == destino or obtener_item(origen) == null or not acepta_en(destino, obtener_item(origen)) or not acepta_en(origen, obtener_item(destino)):
		return false
	var anterior := _items[destino]
	_items[destino] = _items[origen]
	_items[origen] = anterior
	_notificar()
	return true


func transferir_item(indice: int, destino: Inventario) -> bool:
	var item := obtener_item(indice)
	if destino == null or destino == self or destino.validar_insercion(item) != Resultado.OK:
		return false
	var casilla := destino._buscar_espacio(item, indice)
	# Transferencia validada antes de retirar, sin duplicar ni reiniciar datos.
	item.changed.disconnect(_notificar)
	_items[indice] = null
	destino._items[casilla] = item
	item.changed.connect(destino._notificar)
	_notificar()
	destino._notificar()
	return true


func trasladar_a_mochila_muerte(destino: Inventario) -> bool:
	if destino == null or destino == self or destino._items.size() != _items.size():
		return false
	for item in destino._items:
		if item != null:
			return false
	for indice in range(_items.size()):
		var item := _items[indice]
		if item != null:
			item.changed.disconnect(_notificar)
			item.changed.connect(destino._notificar)
		destino._items[indice] = item
		_items[indice] = null
	destino.slot_activo = slot_activo
	_notificar()
	destino._notificar()
	return true


# La sesión prepara y valida las unidades antes de publicar el cambio completo.
func restaurar_casillas(unidades: Array[ItemData], activo: int) -> void:
	for item in _items:
		if item != null:
			item.changed.disconnect(_notificar)
	_items = unidades
	slot_activo = activo
	for item in _items:
		if item != null:
			item.changed.connect(_notificar)
	_notificar()


func multiplicador_movimiento() -> float:
	var inicio := capacidad_peso * 0.8
	return clampf((capacidad_peso - peso_total) / (capacidad_peso - inicio), 0.0, 1.0)


func cambiar_slot_activo(nuevo_slot: int) -> bool:
	if nuevo_slot < 0 or nuevo_slot >= cantidad_slots or nuevo_slot == slot_activo:
		return false
	slot_activo = nuevo_slot
	slot_activo_cambiado.emit(slot_activo)
	return true


func _notificar() -> void:
	contenido_cambiado.emit()
	peso_cambiado.emit(peso_total, capacidad_peso)


func notificar_cambios() -> void:
	_notificar()


static func formatear_peso(valor: float) -> String:
	return ("%.2f" % valor).trim_suffix("0").trim_suffix("0").trim_suffix(".")
