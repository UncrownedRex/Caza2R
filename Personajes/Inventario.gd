class_name Inventario
extends Node

signal contenido_cambiado
signal slot_activo_cambiado(indice: int)

@export_range(1, 12, 1) var cantidad_slots: int = 3

var items: Array[ItemData] = []
var slot_activo: int = 0


func _ready() -> void:
	if items.size() != cantidad_slots:
		items.resize(cantidad_slots)
	slot_activo = clampi(slot_activo, 0, items.size() - 1)


func agregar_item(item: ItemData) -> int:
	if item == null:
		return -1
	for indice in range(items.size()):
		if items[indice] == null:
			# Las armas de fuego guardan munición por ejemplar, no en el recurso compartido.
			items[indice] = item.duplicate(true) if item is ArmaFuegoData else item
			contenido_cambiado.emit()
			return indice
	return -1


func obtener_item(indice: int) -> ItemData:
	if indice < 0 or indice >= items.size():
		return null
	return items[indice]


func obtener_item_activo() -> ItemData:
	return obtener_item(slot_activo)


func quitar_item_activo() -> ItemData:
	return quitar_item(slot_activo)


func quitar_item(indice: int) -> ItemData:
	var item := obtener_item(indice)
	if item != null:
		items[indice] = null
		contenido_cambiado.emit()
	return item


func cambiar_slot_activo(nuevo_slot: int) -> bool:
	if nuevo_slot < 0 or nuevo_slot >= items.size() or nuevo_slot == slot_activo:
		return false
	slot_activo = nuevo_slot
	slot_activo_cambiado.emit(slot_activo)
	return true
