class_name EspecieCriatura
extends Resource

enum Tamano { PEQUENA, MEDIANA, GRANDE }

@export var id_especie: StringName
@export var escena: PackedScene
@export var tamano: Tamano = Tamano.MEDIANA
@export var spawn_enabled: bool = true
## Conserva la escala de colocación sin modificar la escena original.
@export_range(0.1, 5.0, 0.05) var escala: float = 1.0
