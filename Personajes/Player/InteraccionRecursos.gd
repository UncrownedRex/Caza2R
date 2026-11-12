extends Node

@export_range(0.1, 2.0, 0.1) var alcance: float = 2.0
@onready var jugador: CharacterBody3D = get_parent()


func obtener_objetivo() -> Node3D:
	var camara: Camera3D = jugador.camera_3d
	var origen := camara.global_position
	var consulta := PhysicsRayQueryParameters3D.create(origen, origen - camara.global_basis.z.normalized() * alcance)
	consulta.exclude = [jugador.get_rid()]
	var impacto := jugador.get_world_3d().direct_space_state.intersect_ray(consulta)
	if impacto.is_empty():
		return null
	var cuerpo := impacto.collider as Node3D
	if cuerpo is RecursoMundo and cuerpo.puede_recogerse():
		return cuerpo
	if cuerpo is MochilaMuerte and not cuerpo.is_queued_for_deletion():
		return cuerpo
	return null


func actualizar_mensaje() -> void:
	var objetivo := obtener_objetivo() if jugador.controles_juego_habilitados() else null
	if objetivo is RecursoMundo:
		jugador.mostrar_mensaje("E — Recoger %s" % objetivo.datos_item.nombre, &"recurso_apuntado", true)
	elif objetivo is MochilaMuerte:
		jugador.mostrar_mensaje("E — Abrir mochila", &"recurso_apuntado", true)
	else:
		jugador.ocultar_mensaje(&"recurso_apuntado")


func interactuar() -> bool:
	if not jugador.controles_juego_habilitados():
		return false
	var objetivo := obtener_objetivo()
	if objetivo is RecursoMundo:
		objetivo.recoger(jugador)
	elif objetivo is MochilaMuerte:
		objetivo.abrir(jugador)
	else:
		return false
	actualizar_mensaje()
	# Consumir E incluso si falta capacidad: una pulsación solo intenta una interacción.
	return true
