extends "res://Dinosaurios/Carnivoros/Carnivoro.gd"

const ANIMACION_QUIETO: StringName = &"Armature|TRex_Idle"
const ANIMACION_CAMINAR: StringName = &"Armature|TRex_Walk"
const ANIMACION_CORRER: StringName = &"Armature|TRex_Run"
const ANIMACION_ATACAR: StringName = &"Armature|TRex_Attack"
const ANIMACION_MORIR: StringName = &"Armature|TRex_Death"

func _ready() -> void:
	animacion_quieto = ANIMACION_QUIETO
	animacion_caminar = ANIMACION_CAMINAR
	animacion_correr = ANIMACION_CORRER
	animacion_atacar = ANIMACION_ATACAR
	animacion_morir = ANIMACION_MORIR
	super()
