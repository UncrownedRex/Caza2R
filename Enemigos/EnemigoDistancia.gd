extends Enemigo

const ESCENA_PROYECTIL := preload("res://Enemigos/ProyectilEnemigo.tscn")

@export_range(2.0, 30.0, 0.1) var alcance_proyectil: float = 10.0
@export_range(0.1, 10.0, 0.1) var altura_proyectil: float = 0.8


@export var solo_proyectiles: bool = false


func _actualizar_comportamiento(delta: float = 0.016) -> void:
	if objetivo != null and _objetivo_vivo(objetivo):
		var distancia := _distancia_plana(global_position, objetivo.global_position)
		if (solo_proyectiles or distancia > alcance_ataque) and distancia <= alcance_proyectil and _tiene_linea_de_vision(objetivo):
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
	if congelada_por_distancia or estado == Estado.MUERTO:
		return
	if objetivo == null or not _objetivo_vivo(objetivo):
		return
	if _protegido_por_pueblo(objetivo):
		return
	var distancia := _distancia_plana(global_position, objetivo.global_position)
	if not solo_proyectiles and distancia <= alcance_ataque:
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
