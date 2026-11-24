extends "res://Enemigos/EnemigoDistancia.gd"

@export_group("Vuelo sobre terreno")
@export_range(0.1, 10.0, 0.1) var altura_vuelo: float = 3.0
@export_range(0.0, 0.5, 0.01) var amplitud_oscilacion: float = 0.15
@export_range(0.1, 4.0, 0.1) var frecuencia_oscilacion: float = 0.7
@export_range(0.1, 20.0, 0.1) var respuesta_altura: float = 6.0
@export_range(0.1, 20.0, 0.1) var velocidad_vertical_maxima: float = 6.0
## Fallback para escenas sin Terrain3D. Las áreas y los cuerpos móviles se omiten.
@export_flags_3d_physics var mascara_suelo: int = 1

var _terreno: Terrain3D
var _fase_vuelo: float = 0.0
var _altura_suelo: float = 0.0
var _suelo_encontrado: bool = false


func _ready() -> void:
	solo_proyectiles = true
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	for nodo in get_tree().root.find_children("*", "Terrain3D", true, false):
		_terreno = nodo as Terrain3D
		break
	super()
	if agente_navegacion != null:
		agente_navegacion.path_height_offset = -altura_vuelo


func altura_generacion() -> float:
	return altura_vuelo


func _actualizar_altura(delta: float) -> void:
	_fase_vuelo = fmod(_fase_vuelo + TAU * frecuencia_oscilacion * delta, TAU)
	var altura := _consultar_suelo()
	if is_finite(altura):
		_altura_suelo = altura
		_suelo_encontrado = true
	if not _suelo_encontrado:
		# Sin superficie válida, conservar altura en vez de caer o saltar a y=0.
		velocity.y = 0.0
		return
	var destino := _altura_suelo + altura_vuelo + sin(_fase_vuelo) * amplitud_oscilacion
	var deseada := clampf((destino - global_position.y) * respuesta_altura, -velocidad_vertical_maxima, velocidad_vertical_maxima)
	velocity.y = lerpf(velocity.y, deseada, 1.0 - exp(-respuesta_altura * delta))
	if not _origen_apoyado:
		punto_origen.y = _altura_suelo + altura_vuelo
		_origen_apoyado = true


func _consultar_suelo() -> float:
	# La API lee la superficie real: no confunde árboles/rocas con el suelo.
	if is_instance_valid(_terreno) and _terreno.data != null:
		return _terreno.data.get_height(global_position)
	var consulta := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 20.0, global_position + Vector3.DOWN * 100.0, mascara_suelo)
	consulta.exclude = [get_rid()]
	# Solo el respaldo sin Terrain3D necesita filtrar cuerpos del rayo.
	for intento in range(32):
		var impacto := get_world_3d().direct_space_state.intersect_ray(consulta)
		if impacto.is_empty():
			return NAN
		if impacto.collider is StaticBody3D:
			return impacto.position.y
		var excluidos := consulta.exclude
		excluidos.append(impacto.rid)
		consulta.exclude = excluidos
	return NAN
