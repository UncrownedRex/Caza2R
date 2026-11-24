class_name GeneradorObjetos
extends RefCounted


static func crear(escena: PackedScene, contenedor: Node, posicion: Vector3, impulso: Vector3 = Vector3.ZERO, datos_item: ItemData = null) -> RigidBody3D:
	if escena == null or contenedor == null:
		return null
	var objeto := escena.instantiate() as RigidBody3D
	if objeto == null:
		push_warning("La escena soltada debe tener RigidBody3D como raíz.")
		return null
	if objeto is ItemMundo and datos_item != null:
		(objeto as ItemMundo).datos_item = datos_item
	elif objeto is RecursoMundo and datos_item != null:
		(objeto as RecursoMundo).datos_item = datos_item
	# Registrar el cuerpo en Jolt directamente en su destino, incluso al cargar dinero.
	objeto.position = contenedor.to_local(posicion) if contenedor is Node3D else posicion
	contenedor.add_child(objeto)
	if impulso != Vector3.ZERO:
		if objeto is RecursoMundo and objeto.tipo != CatalogoRecursos.Tipo.DINERO:
			var horizontal := Vector3(impulso.x, 0, impulso.z).limit_length(objeto.velocidad_dispersion * objeto.mass)
			impulso = horizontal + Vector3.UP * clampf(impulso.y, 0.0, 1.8 * objeto.mass)
		# Un cuerpo recién añadido puede entrar en Jolt al final del paso de física.
		objeto.call_deferred("apply_central_impulse", impulso)
	return objeto


static func dispersar(escena: PackedScene, contenedor: Node, origen: Vector3, radio: float, altura: float, fuerza: float, indice: int = 0, total: int = 1, datos_item: ItemData = null) -> RigidBody3D:
	var angulo := TAU * (float(indice) + randf_range(-0.18, 0.18)) / float(maxi(total, 1))
	var direccion := Vector3(cos(angulo), 0.0, sin(angulo))
	var posicion := origen + direccion * maxf(radio + randf_range(-0.1, 0.2), 0.0) + Vector3.UP * altura
	var impulso := direccion * randf_range(fuerza * 0.65, fuerza) + Vector3.UP * randf_range(fuerza * 0.7, fuerza * 1.1)
	return crear(escena, contenedor, posicion, impulso, datos_item)
