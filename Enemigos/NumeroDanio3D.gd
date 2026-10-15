class_name NumeroDanio3D
extends Node3D

## Número breve que marca un daño confirmado en el mundo 3D.
@export_range(0.1, 5.0, 0.05) var duracion: float = 0.85
@export_range(0.0, 5.0, 0.05) var elevacion: float = 0.7

var _tiempo: float = 0.0
var _etiqueta: Label3D


func configurar(dano: float) -> void:
	set_meta("dano", dano)


func _ready() -> void:
	add_to_group(&"NumerosDanio")
	_etiqueta = Label3D.new()
	_etiqueta.name = "Label3D"
	_etiqueta.text = str(roundi(float(get_meta("dano", 0.0))))
	_etiqueta.font_size = 64
	_etiqueta.outline_size = 8
	_etiqueta.pixel_size = 0.004
	_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiqueta.modulate = Color.WHITE
	_etiqueta.outline_modulate = Color(0.25, 0.0, 0.0, 1.0)
	add_child(_etiqueta)


func _process(delta: float) -> void:
	_tiempo += delta
	position.y += elevacion * delta
	var progreso := clampf(_tiempo / duracion, 0.0, 1.0)
	_etiqueta.modulate.a = 1.0 - progreso
	_etiqueta.outline_modulate.a = 1.0 - progreso
	if progreso >= 1.0:
		queue_free()
