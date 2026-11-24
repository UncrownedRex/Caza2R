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
		add_to_group("DineroRecuperable")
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
	return (datos_item != null or (tipo == CatalogoRecursos.Tipo.DINERO and cantidad > 0)) and not _recogido and not is_queued_for_deletion()


func recoger(jugador: Node) -> bool:
	if not puede_recogerse() or not jugador.controles_juego_habilitados() or jugador.interaccion.obtener_objetivo() != self:
		return false
	var dias := get_tree().get_first_node_in_group("SistemaDias")
	_recogido = true
	if tipo == CatalogoRecursos.Tipo.DINERO:
		if jugador.dinero > 9223372036854775807 - cantidad:
			_recogido = false
			return false
		jugador.dinero += cantidad
		if dias != null:
			dias.registrar_recuperacion(cantidad)
		get_node("/root/AudioMundo").efecto(&"moneda")
	else:
		var contabilizado: bool = datos_item.get_meta(&"botin_contabilizado", false)
		# Esta marca viaja con el ejemplar al inventario, suelo y cofre.
		datos_item.set_meta(&"botin_contabilizado", true)
		if not jugador.agregar_item(datos_item):
			datos_item.set_meta(&"botin_contabilizado", contabilizado)
			_recogido = false
			return false
		if dias != null and not contabilizado:
			dias.registrar_botin(datos_item.id_item)
	queue_free()
	return true
