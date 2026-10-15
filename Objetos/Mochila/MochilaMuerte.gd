class_name MochilaMuerte
extends StaticBody3D

# Preparado para la futura mochila por recursos; el inventario actual aún no los almacena.
@export_storage var contenido_recursos: Dictionary = {}


func guardar_contenido(contenido: Dictionary) -> void:
	contenido_recursos = contenido.duplicate(true)
