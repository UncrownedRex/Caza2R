extends "res://Enemigos/Enemigo.gd"

const ANIMACION_QUIETO: StringName = &"Armature|Triceratops_Idle"
const ANIMACION_CAMINAR: StringName = &"Armature|Triceratops_Walk"
const ANIMACION_CORRER: StringName = &"Armature|Triceratops_Run"
const ANIMACION_ATACAR: StringName = &"Armature|Triceratops_Attack"
const ANIMACION_MORIR: StringName = &"Armature|Triceratops_Death"

@export_range(0.1, 100.0, 0.1) var radio_alerta_manada: float = 20.0
@export_range(0.1, 30.0, 0.1) var velocidad_correr: float = 7.0


func _ready() -> void:
	add_to_group("DinosaurioNeutral")
	add_to_group("Presa")
	animacion_quieto = ANIMACION_QUIETO
	animacion_caminar = ANIMACION_CAMINAR
	animacion_atacar = ANIMACION_ATACAR
	animacion_morir = ANIMACION_MORIR
	for animacion in [ANIMACION_QUIETO, ANIMACION_CAMINAR, ANIMACION_CORRER]:
		if animador != null and animador.has_animation(animacion):
			animador.get_animation(animacion).loop_mode = Animation.LOOP_LINEAR
	super()


func recibir_danio(cantidad: float) -> float:
	return recibir_danio_desde(cantidad, _obtener_jugador())


func recibir_danio_desde(cantidad: float, atacante: Node3D) -> float:
	var dano: float = super.recibir_danio(cantidad)
	if dano > 0.0 and estado != Estado.MUERTO:
		_alertar_manada(atacante)
	return dano


func enfurecer_con(atacante: Node3D) -> void:
	if estado == Estado.MUERTO or atacante == null or not is_instance_valid(atacante):
		return
	objetivo = atacante
	_regresando = false
	_tiempo_ultimo_avistamiento = memoria_persecucion


func _alertar_manada(atacante: Node3D) -> void:
	enfurecer_con(atacante)
	for aliado in get_tree().get_nodes_in_group("DinosaurioNeutral"):
		if aliado != self and aliado is Node3D and aliado.has_method("enfurecer_con") and _distancia_plana(global_position, (aliado as Node3D).global_position) <= radio_alerta_manada:
			aliado.enfurecer_con(atacante)


func _actualizar_objetivo(delta: float) -> void:
	# Un neutral nunca inicia una pelea: conserva solo el objetivo provocado.
	if objetivo != null and (not _objetivo_vivo(objetivo) or not _puede_perseguir(objetivo)):
		objetivo = null
		_iniciar_regreso()
		_tiempo_ultimo_avistamiento = 0.0
		return
	if objetivo != null and is_instance_valid(objetivo) and _puede_perseguir(objetivo) and _puede_detectar(objetivo):
		_tiempo_ultimo_avistamiento = memoria_persecucion
	elif _tiempo_ultimo_avistamiento > 0.0:
		_tiempo_ultimo_avistamiento = maxf(_tiempo_ultimo_avistamiento - delta, 0.0)
	else:
		if objetivo != null:
			objetivo = null
			_iniciar_regreso()


func _velocidad_al_mover() -> float:
	return velocidad_correr if objetivo != null else velocidad_caminar


func _animacion_al_mover() -> StringName:
	return ANIMACION_CORRER if objetivo != null else animacion_caminar
