class_name EnemigoArana
extends Enemigo

const ANIMACION_QUIETO: StringName = &"SpiderArmature|Spider_Idle"
const ANIMACION_CAMINAR: StringName = &"SpiderArmature|Spider_Walk"
const ANIMACION_ATACAR: StringName = &"SpiderArmature|Spider_Attack"
const ANIMACION_MORIR: StringName = &"SpiderArmature|Spider_Death"
const ESCENA_PROYECTIL := preload("res://Enemigos/ProyectilEnemigo.tscn")

@export_range(2.0, 30.0, 0.1) var alcance_proyectil: float = 10.0
@export_range(0.1, 10.0, 0.1) var altura_proyectil: float = 0.8


func _ready() -> void:
	# La araña no usa Spider_Jump. Sus cuatro animaciones de comportamiento
	# están aquí para que el modelo pueda evolucionar sin contaminar la base.
	animacion_quieto = ANIMACION_QUIETO
	animacion_caminar = ANIMACION_CAMINAR
	animacion_atacar = ANIMACION_ATACAR
	animacion_morir = ANIMACION_MORIR
	super()


func _actualizar_comportamiento(delta: float = 0.016) -> void:
	if objetivo != null and _objetivo_vivo(objetivo):
		var distancia := _distancia_plana(global_position, objetivo.global_position)
		if distancia > alcance_ataque and distancia <= alcance_proyectil and _tiene_linea_de_vision(objetivo):
			_detener_movimiento()
			_girar_hacia(objetivo.global_position - global_position, delta)
			if _espera_ataque_restante <= 0.0:
				_iniciar_ataque()
			else:
				estado = Estado.INACTIVO
				_reproducir_animacion(animacion_quieto)
			return
	super._actualizar_comportamiento(delta)


func _aplicar_ataque() -> void:
	if objetivo == null or not _objetivo_vivo(objetivo):
		return
	var distancia := _distancia_plana(global_position, objetivo.global_position)
	if distancia <= alcance_ataque:
		super._aplicar_ataque()
		return
	if distancia > alcance_proyectil or not _tiene_linea_de_vision(objetivo):
		return
	var contenedor: Node = get_tree().current_scene
	if contenedor == null:
		contenedor = get_parent()
	var proyectil := ESCENA_PROYECTIL.instantiate() as ProyectilEnemigo
	contenedor.add_child(proyectil)
	proyectil.iniciar(global_position + Vector3.UP * altura_proyectil, objetivo.global_position + Vector3.UP * 0.8, self, dano_ataque)
