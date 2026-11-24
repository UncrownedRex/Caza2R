extends Node3D

@export var punto_reaparicion: Marker3D
@export var alcance: float = 2.5


func _ready() -> void:
	add_to_group("CasaFuncional")


func esta_al_alcance(jugador: Node3D) -> bool:
	if not is_instance_valid(jugador) or global_position.distance_to(jugador.global_position) > alcance:
		return false
	var consulta := PhysicsRayQueryParameters3D.create(jugador.global_position + Vector3.UP, global_position + Vector3.UP)
	consulta.exclude = [jugador.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func abrir(jugador: Node3D) -> void:
	if not esta_al_alcance(jugador) or not jugador.controles_juego_habilitados():
		return
	jugador.transform_inicial = punto_reaparicion.global_transform
	jugador.mostrar_mensaje("Casa del cazador: reaparecerás junto a esta entrada durante la sesión.")
	jugador.ui_casa.configurar(jugador, self)
	jugador.abrir_interfaz(jugador.ui_casa)
