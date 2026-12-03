class_name Comerciante
extends StaticBody3D

const REPOSO := &"comerciante/reposo"
const COMER := &"comerciante/comer"

@export var catalogo: CatalogoComercial
@export var ruta_animador: NodePath
@export var animacion_reposo: StringName
@export var animacion_comer: StringName
@onready var area: Area3D = $Area3D

var _animador: AnimationPlayer


func _ready() -> void:
	add_to_group("Comerciante")
	if ruta_animador.is_empty():
		return
	_animador = get_node(ruta_animador) as AnimationPlayer
	var biblioteca := AnimationLibrary.new()
	var reposo := _animador.get_animation(animacion_reposo).duplicate() as Animation
	reposo.loop_mode = Animation.LOOP_LINEAR
	biblioteca.add_animation(&"reposo", reposo)
	if not animacion_comer.is_empty():
		var comer := _animador.get_animation(animacion_comer).duplicate() as Animation
		comer.loop_mode = Animation.LOOP_NONE
		biblioteca.add_animation(&"comer", comer)
	_animador.add_animation_library(&"comerciante", biblioteca)
	_animador.play(REPOSO)


func recibir_venta(id: StringName) -> void:
	if id != &"oro" or _animador == null or animacion_comer.is_empty():
		return
	if _animador.current_animation == COMER:
		_animador.seek(0.0, true)
		return
	_animador.play(COMER, 0.15)
	_animador.queue(REPOSO)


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
