class_name CatalogoComercial
extends Resource

@export var titulo: String = "Comercio"
@export var compras: Array[OfertaComercial] = []
@export var ventas: Array[ItemData] = []


func oferta(id: StringName) -> OfertaComercial:
	for entrada in compras:
		if entrada != null and entrada.id == id:
			return entrada
	return null


func recurso_vendible(id: StringName) -> ItemData:
	for entrada in ventas:
		if entrada != null and entrada.id_item == id and entrada.categoria == ItemData.Categoria.RECURSO:
			return entrada
	return null


@export var precios_venta: Dictionary[StringName, int] = {}

func precio_venta(recurso: ItemData) -> int:
	return precios_venta.get(recurso.id_item, recurso.precio)
