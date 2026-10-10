class_name ArmaBlancaData
extends ItemData

@export_group("Golpe cuerpo a cuerpo")
@export_range(0.0, 10000.0, 1.0) var danio: float = 20.0
@export_range(0.1, 10.0, 0.1) var alcance: float = 2.0
@export_range(0.1, 5.0, 0.1) var ancho_golpe: float = 1.2
@export_range(0.1, 5.0, 0.1) var alto_golpe: float = 1.6
@export_range(0.0, 1.0, 0.05) var fraccion_impacto: float = 0.35
@export_range(0.0, 10.0, 0.1) var tiempo_entre_golpes: float = 1.0
@export var animacion_golpe: StringName = &"CharacterArmature|Sword_Slash"
@export_flags_3d_physics var mascara_objetivos: int = 1
