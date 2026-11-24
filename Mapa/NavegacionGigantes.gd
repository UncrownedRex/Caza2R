extends NavigationRegion3D

## Mapa independiente: las dos mallas cubren el mismo terreno y no deben
## fusionar sus aristas. Solo cambia la inclusión de instancias ambientales.
var _mapa_gigantes: RID


func _enter_tree() -> void:
	_mapa_gigantes = NavigationServer3D.map_create()
	NavigationServer3D.map_set_active(_mapa_gigantes, true)
	NavigationServer3D.map_set_cell_size(_mapa_gigantes, navigation_mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_mapa_gigantes, navigation_mesh.cell_height)
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(_mapa_gigantes, 0.001)
	set_navigation_map(_mapa_gigantes)
	add_to_group("NavegacionGigantes")


func _ready() -> void:
	for criatura in get_tree().get_nodes_in_group("PasoAmbiental"):
		criatura.agente_navegacion.set_navigation_map(_mapa_gigantes)


func _exit_tree() -> void:
	NavigationServer3D.free_rid(_mapa_gigantes)
