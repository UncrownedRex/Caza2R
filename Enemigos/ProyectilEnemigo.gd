class_name ProyectilEnemigo
extends Node3D

@export_range(0.1, 100.0, 0.1) var velocidad: float = 14.0
@export_range(0.1, 100.0, 0.1) var alcance_maximo: float = 20.0

var dano: float = 0.0
var emisor: CollisionObject3D
var direccion: Vector3 = Vector3.FORWARD
var recorrido: float = 0.0


func _ready() -> void:
	add_to_group("ProyectilesEnemigos")


func iniciar(origen: Vector3, destino: Vector3, atacante: CollisionObject3D, dano_ataque: float) -> void:
	global_position = origen
	direccion = (destino - origen).normalized()
	emisor = atacante
	dano = dano_ataque


func _physics_process(delta: float) -> void:
	var paso := minf(velocidad * delta, alcance_maximo - recorrido)
	if paso <= 0.0:
		queue_free()
		return
	var siguiente := global_position + direccion * paso
	var consulta := PhysicsRayQueryParameters3D.create(global_position, siguiente)
	if is_instance_valid(emisor):
		consulta.exclude = [emisor.get_rid()]
	var impacto := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not impacto.is_empty():
		var objetivo := impacto.collider as Node
		if objetivo != null and objetivo.has_method("recibir_danio"):
			if objetivo.has_method("recibir_danio_desde"):
				objetivo.recibir_danio_desde(dano, emisor if is_instance_valid(emisor) else null)
			else:
				objetivo.recibir_danio(dano)
		queue_free()
		return
	global_position = siguiente
	recorrido += paso
	if recorrido >= alcance_maximo:
		queue_free()
