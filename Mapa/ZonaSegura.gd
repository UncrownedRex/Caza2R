class_name ZonaSegura
extends Area3D

@onready var volumen: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("ZonaSegura")
	body_entered.connect(_cambiar_zona)
	body_exited.connect(_cambiar_zona)


func _cambiar_zona(cuerpo: Node3D) -> void:
	if not is_inside_tree() or not cuerpo.is_inside_tree():
		return
	if cuerpo.is_in_group("Jugador"):
		get_node("/root/AudioMundo").actualizar_zona(cuerpo)


func contiene(punto: Vector3, margen: float = 0.0) -> bool:
	if not is_inside_tree() or not is_instance_valid(volumen) or not volumen.is_inside_tree():
		return false
	var caja := volumen.shape as BoxShape3D
	var local := volumen.to_local(punto)
	var mitad := caja.size * 0.5 + Vector3(margen, 0, margen)
	return absf(local.x) <= mitad.x and absf(local.y) <= mitad.y and absf(local.z) <= mitad.z


static func protegida(arbol: SceneTree, punto: Vector3, margen: float = 0.0) -> bool:
	for zona in arbol.get_nodes_in_group("ZonaSegura"):
		if zona.contiene(punto, margen):
			return true
	return false


static func bloquea_trayecto(arbol: SceneTree, origen: Vector3, destino: Vector3) -> bool:
	for zona in arbol.get_nodes_in_group("ZonaSegura"):
		var caja: BoxShape3D = zona.volumen.shape
		var limites := AABB(-caja.size * 0.5, caja.size)
		if limites.intersects_segment(zona.volumen.to_local(origen), zona.volumen.to_local(destino)) != null:
			return true
	return false
