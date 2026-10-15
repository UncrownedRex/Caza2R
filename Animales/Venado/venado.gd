extends "res://Animales/AnimalPasivo.gd"

const ANIMACION_QUIETO: StringName = &"AnimalArmature|Idle"
const ANIMACION_CAMINAR: StringName = &"AnimalArmature|Walk"
const ANIMACION_HUIR: StringName = &"AnimalArmature|Gallop"
const ANIMACION_COMER: StringName = &"AnimalArmature|Eating"
const ANIMACION_MORIR: StringName = &"AnimalArmature|Death"


func _ready() -> void:
	animacion_quieto = ANIMACION_QUIETO
	animacion_caminar = ANIMACION_CAMINAR
	animacion_huir = ANIMACION_HUIR
	animacion_comer = ANIMACION_COMER
	animacion_morir = ANIMACION_MORIR
	super()
