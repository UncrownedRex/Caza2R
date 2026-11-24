class_name MochilaMuerte
extends StaticBody3D

@onready var inventario: Inventario = $Inventario


func _ready() -> void:
	add_to_group("MochilasRecuperables")


func guardar_inventario(origen: Inventario) -> bool:
	return origen.trasladar_a_mochila_muerte(inventario)


func abrir(jugador: Node) -> void:
	if jugador.controles_juego_habilitados() and jugador.interaccion.obtener_objetivo() == self:
		jugador.abrir_mochila_muerte(self)


func recuperar(indice: int, jugador: Node) -> bool:
	if jugador.esta_muerto or jugador.interfaz_activa != jugador.ui_inventario or jugador.ui_inventario.mochila != self or not esta_al_alcance(jugador):
		return false
	var item := inventario.obtener_item(indice)
	if item == null:
		return false
	if not inventario.transferir_item(indice, jugador.inventario):
		jugador.mostrar_mensaje(jugador.inventario.mensaje_rechazo(item))
		return false
	return true


func esta_al_alcance(jugador: Node3D) -> bool:
	var origen: Vector3 = jugador.camera_3d.global_position
	if origen.distance_to(global_position) > 2.3:
		return false
	var consulta := PhysicsRayQueryParameters3D.create(origen, global_position)
	consulta.exclude = [jugador.get_rid()]
	var impacto := get_world_3d().direct_space_state.intersect_ray(consulta)
	return impacto.is_empty() or impacto.collider == self
