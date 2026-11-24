extends "res://Enemigos/Enemigo.gd"

## Base de presas: no atacan; al oír al jugador o sufrir daño, huyen.
@export_group("Huida")
@export_range(0.1, 100.0, 0.1) var velocidad_huida: float = 8.0
@export_range(0.1, 100.0, 0.1) var distancia_huida: float = 18.0
@export_range(0.1, 30.0, 0.1) var duracion_huida: float = 4.0
@export_range(0.0, 1.0, 0.05) var probabilidad_comer: float = 0.45
@export_range(0.1, 30.0, 0.1) var comer_minimo: float = 1.5
@export_range(0.1, 30.0, 0.1) var comer_maximo: float = 4.0
@export var animacion_huir: StringName
@export var animacion_comer: StringName

var _tiempo_huida: float = 0.0
var _tiempo_comiendo: float = 0.0
var _amenaza: Node3D = null


func _ready() -> void:
	add_to_group("CriaturaPasiva")
	add_to_group("Presa")
	if not SistemaRuido.ruido_emitido.is_connected(_al_escuchar_ruido):
		SistemaRuido.ruido_emitido.connect(_al_escuchar_ruido)
	super()
	for nombre in [animacion_huir, animacion_comer]:
		_configurar_bucle(nombre, Animation.LOOP_LINEAR)


func _exit_tree() -> void:
	if SistemaRuido.ruido_emitido.is_connected(_al_escuchar_ruido):
		SistemaRuido.ruido_emitido.disconnect(_al_escuchar_ruido)


func _al_cambiar_actividad(activa: bool) -> void:
	if activa and not SistemaRuido.ruido_emitido.is_connected(_al_escuchar_ruido):
		SistemaRuido.ruido_emitido.connect(_al_escuchar_ruido)
	elif not activa and SistemaRuido.ruido_emitido.is_connected(_al_escuchar_ruido):
		SistemaRuido.ruido_emitido.disconnect(_al_escuchar_ruido)


func recibir_danio(cantidad: float) -> float:
	return recibir_danio_desde(cantidad, _obtener_jugador())


func recibir_danio_desde(cantidad: float, atacante: Node3D) -> float:
	var dano: float = super.recibir_danio_desde(cantidad, atacante)
	if dano > 0.0 and estado != Estado.MUERTO:
		_huir_de(atacante)
	return dano


func _actualizar_objetivo(delta: float) -> void:
	if _tiempo_huida > 0.0:
		_tiempo_huida = maxf(_tiempo_huida - delta, 0.0)
	if _tiempo_huida <= 0.0 or not is_instance_valid(_amenaza):
		_amenaza = null
	objetivo = _amenaza


func _actualizar_comportamiento(delta: float = 0.016) -> void:
	if _amenaza != null and is_instance_valid(_amenaza) and _tiempo_huida > 0.0:
		_tiempo_comiendo = 0.0
		var direccion := global_position - _amenaza.global_position
		direccion.y = 0.0
		if direccion.length_squared() < 0.001:
			direccion = -global_transform.basis.z
		var destino := global_position + direccion.normalized() * distancia_huida
		estado = Estado.PERSIGUIENDO
		_mover_huyendo(destino, delta)
		return
	_actualizar_deambulacion_pasiva(delta)


func _actualizar_deambulacion_pasiva(delta: float) -> void:
	if _tiempo_comiendo > 0.0:
		_tiempo_comiendo = maxf(_tiempo_comiendo - delta, 0.0)
		estado = Estado.INACTIVO
		_detener_movimiento()
		_reproducir_animacion(animacion_comer if not animacion_comer.is_empty() else animacion_quieto)
		return
	var estaba_deambulando := _en_deambulacion
	if _en_deambulacion:
		if _distancia_plana(global_position, _destino_deambulacion) <= distancia_llegada:
			_en_deambulacion = false
			_espera_deambulacion_restante = randf_range(espera_minima_deambulacion, maxf(espera_minima_deambulacion, espera_maxima_deambulacion))
		else:
			estado = Estado.DEAMBULANDO
			_mover_hacia(_destino_deambulacion, delta)
			return
	_espera_deambulacion_restante = maxf(_espera_deambulacion_restante - delta, 0.0)
	if _espera_deambulacion_restante <= 0.0:
		_destino_deambulacion = _obtener_destino_deambulacion()
		_en_deambulacion = true
		estado = Estado.DEAMBULANDO
		_mover_hacia(_destino_deambulacion, delta)
		return
	estado = Estado.INACTIVO
	_detener_movimiento()
	_reproducir_animacion(animacion_quieto)
	if estaba_deambulando and not _en_deambulacion and _espera_deambulacion_restante > 0.0 and randf() <= probabilidad_comer:
		_tiempo_comiendo = randf_range(comer_minimo, maxf(comer_minimo, comer_maximo))


func _mover_huyendo(destino: Vector3, delta: float) -> void:
	var direccion := destino - global_position
	direccion.y = 0.0
	if direccion.length_squared() <= 0.001:
		return
	_girar_hacia(direccion, delta)
	var deseada := direccion.normalized() * velocidad_huida
	var actual := Vector3(velocity.x, 0.0, velocity.z)
	var movimiento := actual.move_toward(deseada, aceleracion_movimiento * delta)
	velocity.x = movimiento.x
	velocity.z = movimiento.z
	_reproducir_animacion(animacion_huir if not animacion_huir.is_empty() else animacion_caminar)


func _al_escuchar_ruido(origen: Node3D, radio: float) -> void:
	if congelada_por_distancia or estado == Estado.MUERTO or origen == self or not is_instance_valid(origen):
		return
	if _distancia_plana(global_position, origen.global_position) <= radio:
		_huir_de(origen)


func _huir_de(origen: Node3D) -> void:
	if origen == null or not is_instance_valid(origen):
		return
	_amenaza = origen
	_tiempo_huida = duracion_huida
