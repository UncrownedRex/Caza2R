extends RefCounted

## Las regresiones de combate/inventario usan un encuentro estable; las pruebas
## de spawn cargan main directamente y verifican la integración de población real.
static func crear() -> Node3D:
	var mundo := (load("res://Mapa/main.tscn") as PackedScene).instantiate() as Node3D
	mundo.get_node("SpawnCriaturas").free()
	for datos in [
		["res://Enemigos/Arana/Arana.tscn", "Arana", Vector3(-18.092754, 0.12, -14.1435175), 1.0],
		["res://Animales/Venado/Venado.tscn", "Venado", Vector3(-6.6190996, -0.14, -14.834309), 0.6],
		["res://Dinosaurios/Herviboros/Triceratops/Triceratops.tscn", "Triceratops", Vector3(8.89291, -0.58, -12.732897), 0.5],
		["res://Dinosaurios/Carnivoros/Rex/Rex.tscn", "Rex", Vector3(36.827805, -1.58, -14.193865), 1.0],
	]:
		var criatura := (load(datos[0]) as PackedScene).instantiate() as Enemigo
		criatura.name = datos[1]
		criatura.position = datos[2]
		criatura.scale = Vector3.ONE * float(datos[3])
		mundo.add_child(criatura)
	return mundo
