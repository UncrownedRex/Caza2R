class_name ZonaPeligro
extends Resource

## Límites X/Z sobre el mapa existente. El spawn comprueba también la huella.
@export var id_zona: StringName
@export var nombre: String
@export_range(1, 3) var dificultad: int = 1
@export var limites: Rect2
@export_range(0.0, 10.0, 0.1) var peso_poblacion: float = 1.0
## Multiplicadores de los pesos base para tamaños pequeño, mediano y grande.
@export var multiplicadores_tamano: Vector3 = Vector3.ONE
## Pesos relativos de las especies dentro de cada tamaño.
@export var pesos_especies: Dictionary[StringName, float] = {}


func contiene(punto: Vector3, margen: float = 0.0) -> bool:
	var interior := limites.grow(-margen)
	return interior.size.x > 0.0 and interior.size.y > 0.0 and interior.has_point(Vector2(punto.x, punto.z))


func peso(especie: EspecieCriatura) -> float:
	return maxf(pesos_especies.get(especie.id_especie, 0.0), 0.0)
