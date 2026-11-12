class_name RecursoMundo
extends RigidBody3D

@export var tipo: CatalogoRecursos.Tipo = CatalogoRecursos.Tipo.CARNE
# El dinero perdido usa una sola instancia física que conserva su valor exacto.
@export_storage var cantidad: int = 1

@export var datos_item: ItemData
@export_range(0.0, 3.0, 0.1) var velocidad_dispersion: float = 1.6
var _recogido: bool = false


func _ready() -> void:
	if tipo == CatalogoRecursos.Tipo.DINERO:
		return
	if datos_item == null:
		datos_item = CatalogoRecursos.datos(tipo)
	if datos_item != null:
		datos_item = datos_item.duplicate(true) as ItemData
	# Frenado físico del botín; no afecta a las armas ni cambia su peso de inventario.
	linear_damp = 0.8
	angular_damp = 1.0
	continuous_cd = true
	var material := PhysicsMaterial.new()
	material.friction = 0.85
	material.bounce = 0.0
	physics_material_override = material


func puede_recogerse() -> bool:
	return datos_item != null and not _recogido and not is_queued_for_deletion()


func recoger(jugador: Node) -> bool:
	if not puede_recogerse() or not jugador.controles_juego_habilitados() or jugador.interaccion.obtener_objetivo() != self:
		return false
	if not jugador.agregar_item(datos_item):
		return false
	_recogido = true
	queue_free()
	return true
