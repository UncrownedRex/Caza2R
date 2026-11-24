class_name OfertaComercial
extends Resource

@export var id: StringName
@export var item: ItemData
@export var nombre_municion: String
@export_range(-1, 3, 1) var categoria_municion: int = -1
@export_range(1, 120, 1) var cantidad_municion: int = 1
@export_range(0, 1000000, 1) var precio_municion: int = 0


func nombre() -> String:
	return item.nombre if item != null else nombre_municion


func precio() -> int:
	return item.precio if item != null else precio_municion


func es_municion() -> bool:
	return item == null and categoria_municion >= 0 and categoria_municion <= 3
