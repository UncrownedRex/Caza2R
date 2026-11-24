class_name Comerciante
extends StaticBody3D

@export var catalogo: CatalogoComercial
@onready var area: Area3D = $Area3D


func _ready() -> void:
	add_to_group("Comerciante")


func esta_al_alcance(jugador: Node3D) -> bool:
	if not is_instance_valid(jugador) or is_queued_for_deletion() or catalogo == null:
		return false
	var colision := area.get_node("CollisionShape3D") as CollisionShape3D
	var esfera := colision.shape as SphereShape3D
	if esfera == null or colision.global_position.distance_to(jugador.global_position + Vector3.UP * 0.85) > esfera.radius:
		return false
	var consulta := PhysicsRayQueryParameters3D.create(jugador.global_position + Vector3.UP, global_position + Vector3.UP)
	consulta.exclude = [jugador.get_rid()]
	var impacto := get_world_3d().direct_space_state.intersect_ray(consulta)
	return impacto.is_empty() or impacto.collider == self


func abrir(jugador: Node3D) -> void:
	if esta_al_alcance(jugador) and jugador.controles_juego_habilitados():
		jugador.ui_comercio.configurar(jugador, self)
		jugador.abrir_interfaz(jugador.ui_comercio)
