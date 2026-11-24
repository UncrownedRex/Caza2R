extends "res://Enemigos/Enemigo.gd"

@export_range(0.1, 30.0, 0.1) var velocidad_correr: float = 9.0


func _ready() -> void:
	add_to_group("DinosaurioCarnivoro")
	super()


func _actualizar_objetivo(delta: float) -> void:
	var candidato := _objetivo_mas_cercano(true)
	if candidato != null:
		objetivo = candidato
		_regresando = false
		_tiempo_ultimo_avistamiento = memoria_persecucion
	elif objetivo != null and (not _objetivo_vivo(objetivo) or not _puede_perseguir(objetivo)):
		objetivo = null
		_iniciar_regreso()
		_tiempo_ultimo_avistamiento = 0.0
	elif _tiempo_ultimo_avistamiento > 0.0:
		_tiempo_ultimo_avistamiento = maxf(_tiempo_ultimo_avistamiento - delta, 0.0)
	else:
		if objetivo != null:
			objetivo = null
			_iniciar_regreso()


func _objetivo_mas_cercano(solo_detectables: bool = false) -> Node3D:
	var mejor: Node3D = null
	var distancia_mejor := INF
	var candidatos: Array = get_tree().get_nodes_in_group("Jugador") + get_tree().get_nodes_in_group("Presa")
	for candidato in candidatos:
		if not (candidato is Node3D):
			continue
		var criatura := candidato as Node3D
		if criatura == self or not _objetivo_vivo(criatura):
			continue
		var desplazamiento := criatura.global_position - global_position
		var distancia := Vector2(desplazamiento.x, desplazamiento.z).length_squared()
		if distancia >= distancia_mejor:
			continue
		# Descartar fuera de percepción antes de zona, navegación o rayos físicos.
		var alcance := maxf(distancia_vision, distancia_oido)
		if solo_detectables and (desplazamiento.length_squared() > alcance * alcance or not _puede_perseguir(criatura) or not _puede_detectar(criatura)):
			continue
		if distancia < distancia_mejor:
			mejor = criatura
			distancia_mejor = distancia
	return mejor


func _velocidad_al_mover() -> float:
	return velocidad_correr if objetivo != null else velocidad_caminar


func _animacion_al_mover() -> StringName:
	return animacion_correr if objetivo != null else animacion_caminar
