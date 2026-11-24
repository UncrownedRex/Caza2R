class_name ArmaFuego
extends ItemMundo

const ESCENA_BALA := preload("res://Objetos/Bala.tscn")
var _audio_recarga: AudioStreamPlayer


func _ready() -> void:
	# Cada objeto del suelo conserva su propia munición aunque comparta la definición .tres.
	if not esta_equipado and datos_item is ArmaFuegoData:
		datos_item = datos_item.duplicate(true)
		datos_item.municion_actual = clampi(datos_item.municion_actual, 0, datos_item.capacidad_cargador)
	super._ready()
	# Las armas del suelo no orientan cañón ni comprueban fuego automático.
	set_process(esta_equipado)
	set_physics_process(esta_equipado)


func _process(_delta: float) -> void:
	_actualizar_orientacion()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(_audio_recarga) and (not is_instance_valid(portador) or portador.esta_muerto or not datos_item.esta_recargando()):
		detener_audio_recarga()
	if esta_equipado and datos_item is ArmaFuegoData and datos_item.automatico and Input.is_action_pressed("ui_atacar"):
		if is_instance_valid(portador):
			portador.usar_item_equipado()


func _actualizar_orientacion() -> void:
	if not esta_equipado or not is_instance_valid(portador) or not datos_item is ArmaFuegoData:
		return
	var camara := portador.camera_3d as Camera3D
	var mano := portador.mano_jugador as Node3D
	if camara == null or mano == null:
		return
	# La empuñadura permanece sobre la mano mientras el cañón sigue la mira.
	var datos := datos_item as ArmaFuegoData
	var ajuste := Basis.from_euler(datos.rotacion_apuntado_grados * PI / 180.0)
	var base := Basis.looking_at(direccion_apuntado(), camara.global_basis.y.normalized())
	var orientacion := (base * ajuste).scaled(global_transform.basis.get_scale())
	var origen := mano.global_position + camara.global_basis.orthonormalized() * datos.desplazamiento_camara - orientacion * datos.punto_empunadura
	global_transform = Transform3D(orientacion, origen)


func punto_apuntado_pantalla() -> Vector2:
	var desplazamiento := Vector2.ZERO
	if portador.mira_telescopica.visible and portador.mira_telescopica.arma == self:
		desplazamiento = (datos_item as ArmaFuegoData).desplazamiento_mira
	return portador.camera_3d.get_viewport().get_visible_rect().size * (Vector2(0.5, 0.5) + desplazamiento)


func direccion_apuntado() -> Vector3:
	return portador.camera_3d.project_ray_normal(punto_apuntado_pantalla()).normalized()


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
	get_node("/root/AudioMundo").disparo_arma(datos.categoria_municion)
	if datos.municion_actual == 0 and datos.iniciar_recarga(portador.municion):
		_reproducir_recarga(datos)
	_disparar_rayo(datos)
	portador.actualizar_hud_municion()


func recargar() -> void:
	if esta_equipado and is_instance_valid(portador) and portador.controles_juego_habilitados() and datos_item is ArmaFuegoData:
		if datos_item.iniciar_recarga(portador.municion):
			_reproducir_recarga(datos_item)
			portador.actualizar_hud_municion()


func _reproducir_recarga(datos: ArmaFuegoData) -> void:
	detener_audio_recarga()
	_audio_recarga = get_node("/root/AudioMundo").recarga_arma(datos.categoria_municion, self)


func detener_audio_recarga() -> void:
	if is_instance_valid(_audio_recarga):
		_audio_recarga.stop()
		_audio_recarga.queue_free()
	_audio_recarga = null


func _disparar_rayo(datos: ArmaFuegoData) -> void:
	var camara := portador.camera_3d as Camera3D
	var origen := camara.global_position
	var danos: Dictionary = {}
	for indice in range(datos.perdigones):
		var direccion := direccion_apuntado()
		if indice > 0 and datos.dispersion_grados > 0.0:
			var angulo := randf() * TAU
			var radio := tan(deg_to_rad(datos.dispersion_grados)) * sqrt(randf())
			direccion = (direccion + camara.global_basis.x * cos(angulo) * radio + camara.global_basis.y * sin(angulo) * radio).normalized()
		_disparar_perdigon(origen, origen + direccion * datos.alcance, datos, danos)
	for objetivo in danos:
		mostrar_numero_danio(float(danos[objetivo]))


func _disparar_perdigon(origen: Vector3, destino: Vector3, datos: ArmaFuegoData, danos: Dictionary) -> void:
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
				var identificador := objetivo.get_instance_id()
				danos[identificador] = float(danos.get(identificador, 0.0)) + float(dano_realizado)
	_mostrar_bala(destino)


func _mostrar_bala(destino: Vector3) -> void:
	var bala := ESCENA_BALA.instantiate() as Bala
	var contenedor: Node = get_tree().current_scene
	if contenedor == null:
		contenedor = get_tree().root
	contenedor.add_child(bala)
	bala.iniciar(($BocaCanon as Marker3D).global_position, destino)
