class_name ArmaFuego
extends ItemMundo

const ESCENA_BALA := preload("res://Objetos/Bala.tscn")


func _ready() -> void:
	# Cada objeto del suelo conserva su propia munición aunque comparta la definición .tres.
	if not esta_equipado and datos_item is ArmaFuegoData:
		datos_item = datos_item.duplicate(true)
		datos_item.municion_actual = clampi(datos_item.municion_actual, 0, datos_item.capacidad_cargador)
	super._ready()


func _process(_delta: float) -> void:
	_actualizar_orientacion()


func _actualizar_orientacion() -> void:
	if not esta_equipado or not is_instance_valid(portador) or not datos_item is ArmaFuegoData:
		return
	var camara := portador.camera_3d as Camera3D
	var mano := portador.mano_jugador as Node3D
	if camara == null or mano == null:
		return
	# La empuñadura permanece sobre la mano mientras el cañón sigue la mira.
	var orientacion := camara.global_transform.basis.orthonormalized().scaled(global_transform.basis.get_scale())
	var origen := mano.global_position - orientacion * (datos_item as ArmaFuegoData).punto_empunadura
	global_transform = Transform3D(orientacion, origen)


func puede_ejecutar_accion() -> bool:
	return esta_equipado and not is_queued_for_deletion() and is_instance_valid(portador) and datos_item is ArmaFuegoData and datos_item.puede_disparar() and portador.puede_iniciar_disparo(datos_item)


func ejecutar_accion() -> void:
	if not puede_ejecutar_accion():
		return
	_actualizar_orientacion()
	var datos := datos_item as ArmaFuegoData
	if not portador.iniciar_disparo(self, datos):
		return
	datos.registrar_disparo()
	if datos.municion_actual == 0:
		datos.iniciar_recarga(portador.municion)
	_disparar_rayo(datos)
	portador.actualizar_hud_municion()


func recargar() -> void:
	if esta_equipado and is_instance_valid(portador) and portador.controles_juego_habilitados() and datos_item is ArmaFuegoData:
		if datos_item.iniciar_recarga(portador.municion):
			portador.actualizar_hud_municion()


func _disparar_rayo(datos: ArmaFuegoData) -> void:
	var camara := portador.camera_3d as Camera3D
	var origen := camara.global_position
	var destino := origen - camara.global_transform.basis.z.normalized() * datos.alcance
	var consulta := PhysicsRayQueryParameters3D.create(origen, destino, datos.mascara_impacto)
	consulta.exclude = [portador.get_rid(), get_rid()]
	var impacto := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not impacto.is_empty():
		destino = impacto.position
		var objetivo := impacto.collider as Node
		if objetivo != null and not objetivo.is_queued_for_deletion():
			var dano_realizado: Variant = null
			if objetivo.has_method("recibir_danio_desde"):
				dano_realizado = objetivo.recibir_danio_desde(datos.danio, portador)
			elif objetivo.has_method("recibir_danio"):
				dano_realizado = objetivo.recibir_danio(datos.danio)
			if dano_realizado is float or dano_realizado is int:
				mostrar_numero_danio(float(dano_realizado))
	_mostrar_bala(destino)


func _mostrar_bala(destino: Vector3) -> void:
	var bala := ESCENA_BALA.instantiate() as Bala
	var contenedor: Node = get_tree().current_scene
	if contenedor == null:
		contenedor = get_tree().root
	contenedor.add_child(bala)
	bala.iniciar(($BocaCanon as Marker3D).global_position, destino)
