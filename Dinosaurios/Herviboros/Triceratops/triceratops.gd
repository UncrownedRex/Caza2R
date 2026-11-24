extends "res://Dinosaurios/Herviboros/HerbivoroNeutral.gd"

const ANIMACION_QUIETO: StringName = &"Armature|Triceratops_Idle"
const ANIMACION_CAMINAR: StringName = &"Armature|Triceratops_Walk"
const ANIMACION_CORRER: StringName = &"Armature|Triceratops_Run"
const ANIMACION_ATACAR: StringName = &"Armature|Triceratops_Attack"
const ANIMACION_MORIR: StringName = &"Armature|Triceratops_Death"

func _ready() -> void:
	animacion_quieto = ANIMACION_QUIETO
	animacion_caminar = ANIMACION_CAMINAR
	animacion_correr = ANIMACION_CORRER
	animacion_atacar = ANIMACION_ATACAR
	animacion_morir = ANIMACION_MORIR
	super()
