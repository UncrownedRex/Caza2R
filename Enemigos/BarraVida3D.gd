class_name BarraVida3D
extends Node3D

## Barra de vida 3D reutilizable. No muestra texto y mira siempre a la cámara.
@export_range(0.1, 10.0, 0.05) var ancho: float = 1.6
@export_range(0.01, 2.0, 0.01) var alto: float = 0.16

var porcentaje: float = 1.0
var _fondo: MeshInstance3D
var _relleno: MeshInstance3D


func _ready() -> void:
	_fondo = _crear_barra(Color(0.08, 0.08, 0.08, 0.9))
	_relleno = _crear_barra(Color(0.9, 0.04, 0.04, 1.0))
	actualizar(1.0)


func actualizar(nuevo_porcentaje: float) -> void:
	porcentaje = clampf(nuevo_porcentaje, 0.0, 1.0)
	if _fondo == null or _relleno == null:
		return
	_establecer_tamano(_fondo, ancho, 0.0)
	_relleno.visible = porcentaje > 0.0
	_establecer_tamano(_relleno, ancho * porcentaje, -ancho * 0.5 + ancho * porcentaje * 0.5)


func _crear_barra(color: Color) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = color
	instancia.material_override = material
	add_child(instancia)
	return instancia


func _establecer_tamano(instancia: MeshInstance3D, ancho_barra: float, posicion_x: float) -> void:
	var malla := QuadMesh.new()
	malla.size = Vector2(maxf(ancho_barra, 0.001), alto)
	instancia.mesh = malla
	instancia.position.x = posicion_x
