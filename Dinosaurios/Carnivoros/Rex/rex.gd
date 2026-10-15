extends "res://Enemigos/Enemigo.gd"

const ANIMACION_QUIETO: StringName = &"Armature|TRex_Idle"
const ANIMACION_CAMINAR: StringName = &"Armature|TRex_Walk"
const ANIMACION_CORRER: StringName = &"Armature|TRex_Run"
const ANIMACION_ATACAR: StringName = &"Armature|TRex_Attack"
const ANIMACION_MORIR: StringName = &"Armature|TRex_Death"

@export_range(0.1, 30.0, 0.1) var velocidad_correr: float = 9.0


func _ready() -> void:
	add_to_group("DinosaurioCarnivoro")
	animacion_quieto = ANIMACION_QUIETO
	animacion_caminar = ANIMACION_CAMINAR
	animacion_atacar = ANIMACION_ATACAR
	animacion_morir = ANIMACION_MORIR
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
		if solo_detectables and (not _puede_perseguir(criatura) or not _puede_detectar(criatura)):
			continue
		var distancia := _distancia_plana(global_position, criatura.global_position)
		if distancia < distancia_mejor:
			mejor = criatura
			distancia_mejor = distancia
	return mejor


func _velocidad_al_mover() -> float:
	return velocidad_correr if objetivo != null else velocidad_caminar


func _animacion_al_mover() -> StringName:
	return ANIMACION_CORRER if objetivo != null else animacion_caminar
