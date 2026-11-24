class_name Bala
extends RigidBody3D

@export_range(1.0, 200.0, 1.0) var velocidad: float = 45.0
@export_range(0.1, 3.0, 0.1) var vida_maxima: float = 0.5

var destino: Vector3
var _tiempo: float = 0.0
var _en_vuelo: bool = false


func _ready() -> void:
	add_to_group("BalasVisuales")
	# La trayectoria es solo visual: ArmaFuego resuelve el impacto inmediatamente.
	freeze = true
	gravity_scale = 0.0
	collision_layer = 0
	collision_mask = 0


func iniciar(origen: Vector3, objetivo: Vector3) -> void:
	global_position = origen
	destino = objetivo
	if origen.is_equal_approx(objetivo):
		queue_free()
		return
	look_at(objetivo, Vector3.UP)
	_tiempo = 0.0
	_en_vuelo = true


func _process(delta: float) -> void:
	if not _en_vuelo:
		return
	_tiempo += delta
	global_position = global_position.move_toward(destino, velocidad * delta)
	if global_position.is_equal_approx(destino) or _tiempo >= vida_maxima:
		queue_free()
