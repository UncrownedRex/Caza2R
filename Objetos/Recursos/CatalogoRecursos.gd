class_name CatalogoRecursos
extends RefCounted

enum Tipo { CARNE, HUESO, PIEL, ORO, DINERO }

const RUTAS: Dictionary = {
	Tipo.CARNE: "res://Objetos/Recursos/Carne.tscn",
	Tipo.HUESO: "res://Objetos/Recursos/Hueso.tscn",
	Tipo.PIEL: "res://Objetos/Recursos/Piel.tscn",
	Tipo.ORO: "res://Objetos/Recursos/Oro.tscn",
	Tipo.DINERO: "res://Objetos/Recursos/Dinero.tscn",
}


static func escena(tipo: Tipo) -> PackedScene:
	var ruta: String = RUTAS.get(tipo, "")
	return load(ruta) as PackedScene if not ruta.is_empty() else null


static func datos(tipo: Tipo) -> ItemData:
	if tipo == Tipo.DINERO:
		return null
	var nombres := ["carne", "hueso", "piel", "oro"]
	return load("res://Objetos/Recursos/item_%s.tres" % nombres[tipo]) as ItemData
