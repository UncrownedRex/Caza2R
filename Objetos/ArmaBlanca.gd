class_name ArmaBlanca
extends ItemMundo

func puede_ejecutar_accion() -> bool:
	return esta_equipado and not is_queued_for_deletion() and is_instance_valid(portador) and datos_item is ArmaBlancaData and portador.puede_iniciar_golpe(datos_item)


func ejecutar_accion() -> void:
	if puede_ejecutar_accion():
		portador.iniciar_golpe(self, datos_item)


# El portador llama una sola vez, en el instante de impacto de su animación.
func aplicar_danio() -> void:
	if not esta_equipado or not is_instance_valid(portador) or not datos_item is ArmaBlancaData or not portador.controles_juego_habilitados():
		return
	var datos := datos_item as ArmaBlancaData
	var forma := BoxShape3D.new()
	forma.size = Vector3(datos.ancho_golpe, datos.alto_golpe, datos.alcance)
	var orientacion := portador.global_transform.basis.orthonormalized()
	var centro: Vector3 = portador.global_position + Vector3.UP * (datos.alto_golpe * 0.5) - orientacion.z * (datos.alcance * 0.5)
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.transform = Transform3D(orientacion, centro)
	consulta.collision_mask = datos.mascara_objetivos
	consulta.exclude = [portador.get_rid(), get_rid()]
	var espacio := get_world_3d().direct_space_state
	var objetivos_golpeados := {}
	for resultado in espacio.intersect_shape(consulta, 32):
		var objetivo := resultado.collider as Node3D
		if objetivo == null or objetivo == portador or objetivo.is_queued_for_deletion() or not objetivo.has_method("recibir_danio"):
			continue
		var identificador := objetivo.get_instance_id()
		if objetivos_golpeados.has(identificador):
			continue
		# Un obstáculo entre el jugador y el objetivo debe bloquear el golpe.
		var rayo := PhysicsRayQueryParameters3D.create(portador.global_position + Vector3.UP * (datos.alto_golpe * 0.5), objetivo.global_position + Vector3.UP * (datos.alto_golpe * 0.5))
		rayo.exclude = consulta.exclude
		var obstaculo := espacio.intersect_ray(rayo)
		if not obstaculo.is_empty() and obstaculo.collider != objetivo:
			continue
		objetivos_golpeados[identificador] = true
		var dano_realizado: Variant = objetivo.recibir_danio_desde(datos.danio, portador) if objetivo.has_method("recibir_danio_desde") else objetivo.recibir_danio(datos.danio)
		if dano_realizado is float or dano_realizado is int:
			mostrar_numero_danio(float(dano_realizado))
