class_name EnemigoArana
extends "res://Enemigos/EnemigoDistancia.gd"

const ANIMACION_QUIETO: StringName = &"SpiderArmature|Spider_Idle"
const ANIMACION_CAMINAR: StringName = &"SpiderArmature|Spider_Walk"
const ANIMACION_ATACAR: StringName = &"SpiderArmature|Spider_Attack"
const ANIMACION_MORIR: StringName = &"SpiderArmature|Spider_Death"
func _ready() -> void:
	# La araña no usa Spider_Jump. Sus cuatro animaciones de comportamiento
	# están aquí para que el modelo pueda evolucionar sin contaminar la base.
	animacion_quieto = ANIMACION_QUIETO
	animacion_caminar = ANIMACION_CAMINAR
	animacion_atacar = ANIMACION_ATACAR
	animacion_morir = ANIMACION_MORIR
	super()
