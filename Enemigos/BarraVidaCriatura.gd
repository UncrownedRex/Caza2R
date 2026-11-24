extends Node3D

## Barra 3D independiente de la entidad. El color se aplica desde Enemigo.
var porcentaje: float = 1.0

var _relleno: MeshInstance3D
var _malla_relleno: QuadMesh
var _material_relleno: StandardMaterial3D


func _ready() -> void:
	var fondo := MeshInstance3D.new()
	var malla_fondo := QuadMesh.new()
	malla_fondo.size = Vector2(2.4, 0.22)
	fondo.mesh = malla_fondo
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fondo.visibility_range_end = 45.0
	fondo.material_override = _material(Color(0.04, 0.04, 0.04, 0.9))
	add_child(fondo)

	_relleno = MeshInstance3D.new()
	_malla_relleno = QuadMesh.new()
	_relleno.mesh = _malla_relleno
	_relleno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_relleno.visibility_range_end = 45.0
	_material_relleno = _material(Color(0.9, 0.15, 0.15, 1.0))
	_relleno.material_override = _material_relleno
	_relleno.position.z = 0.01
	add_child(_relleno)
	actualizar(porcentaje)


func actualizar(nuevo_porcentaje: float) -> void:
	porcentaje = clampf(nuevo_porcentaje, 0.0, 1.0)
	if _malla_relleno == null:
		return
	var ancho := 2.24 * porcentaje
	_malla_relleno.size = Vector2(ancho, 0.12)
	_relleno.position.x = -(2.24 - ancho) * 0.5


func establecer_color(color: Color) -> void:
	if _material_relleno != null:
		_material_relleno.albedo_color = color


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = color
	return material
