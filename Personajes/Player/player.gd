extends CharacterBody3D

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

@export_group("Cámara")
@export_range(1.0, 30.0, 0.5) var suavizado_camara: float = 6.0
@export_range(0.0, 1.0, 0.05) var intensidad_movimiento_camara: float = 0.25

@export_group("Consumo de stamina")
@export_range(0.0, 1000.0, 0.5) var stamina_correr_por_segundo: float = 18.0
@export_range(0.0, 1000.0, 1.0) var stamina_para_volver_correr: float = 25.0

@export_group("Muerte y reaparición")
@export_range(0, 1000000, 1) var dinero_inicial: int = 100
@export_range(0.0, 1.0, 0.05) var porcentaje_perdida_dinero: float = 0.2
@export_range(0.0, 10.0, 0.1) var demora_reaparicion: float = 1.5
@export_range(1.0, 1000.0, 1.0) var profundidad_vacio: float = 25.0

const ACCIONES_SLOTS: Array[StringName] = [&"ui_slot1", &"ui_slot2", &"ui_slot3"]
const ANIMACION_MUERTE: StringName = &"CharacterArmature|Death"
const ESCENA_MOCHILA := preload("res://Objetos/Mochila/Mochila.tscn")

@onready var objetivo_camara: Node3D = $Personaje/RootNode/CharacterArmature/Skeleton3D/CameraCabeza/ObjetivoCamara
@onready var soporte_camara: Node3D = $SoporteCamara
@onready var pivote_camara: Node3D = $SoporteCamara/PivoteCamara
@onready var camera_3d: Camera3D = $SoporteCamara/PivoteCamara/Camera3D
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_player: AnimationPlayer = $Personaje/AnimationPlayer
@onready var state_machine: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")
@onready var menu_juego: Control = $CanvasLayer/MenuJuego
@onready var estadisticas: EstadisticasVitales = $EstadisticasVitales
@onready var inventario: Inventario = $Inventario
@onready var ui_inventario: Control = $CanvasLayer/UIInventario
@onready var ui_comercio: Control = $CanvasLayer/UIComercio
@onready var ui_casa: Control = $CanvasLayer/UICasa
@onready var comercio: Node = $ComercioJugador
@onready var interaccion: Node = $InteraccionRecursos
@onready var municion: MunicionJugador = $MunicionJugador
@onready var hud: Control = $CanvasLayer/HUD
@onready var mira_telescopica: Control = $CanvasLayer/HUD/MiraTelescopica

# Referencias visuales a los 3 slots del HUD
@onready var slots_ui: Array[Control] = [
	$CanvasLayer/HUD/HBoxContainer/Slot1,
	$CanvasLayer/HUD/HBoxContainer/Slot2,
	$CanvasLayer/HUD/HBoxContainer/Slot3
]

# IMPORTANTE: debe ser un BoneAttachment3D (hijo del Skeleton3D) con bone_name = hueso de la mano.
# Ajusta el nombre del nodo si el tuyo se llama diferente.
@onready var mano_jugador: Node3D = $Personaje/RootNode/CharacterArmature/Skeleton3D/BoneAttachment3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var current_anim: String = ""

# Atajos de compatibilidad: el estado pertenece al componente Inventario.
var barra_herramientas: Array[ItemData]:
	get:
		return inventario.items.slice(0, inventario.cantidad_slots)

var slot_activo: int:
	get:
		return int(inventario.slot_activo)
	set(valor):
		inventario.cambiar_slot_activo(valor)

var objeto_equipado_actual: Node3D = null
var interfaz_activa: Control = null
var _hud_antes_de_pausa := true
var salto_solicitado: bool = false
var esta_muerto: bool = false
var carrera_agotada: bool = false
var transform_inicial: Transform3D
var ultima_posicion_suelo: Vector3
var inclinacion_camara: float = 0.0
var inclinacion_camara_inicial: float = 0.0
var transform_base_camara: Transform3D
var _tiempo_reaparicion: float = 0.0
var golpe_en_curso: bool = false
var _arma_golpe: ArmaBlanca = null
var _duracion_golpe: float = 0.0
var _tiempo_golpe: float = 0.0
var _instante_impacto: float = 0.0
var _impacto_aplicado: bool = false
var _espera_entre_golpes: float = 0.0
var disparo_en_curso: bool = false
var _tiempo_disparo: float = 0.0
var _duracion_disparo: float = 0.0
var _espera_ruido: float = 0.0
var _distancia_pasos: float = 0.0
var dinero: int = 0:
	set(valor):
		dinero = maxi(valor, 0)
		if is_node_ready():
			hud.actualizar_dinero(dinero)


func _ready() -> void:
	add_to_group("Jugador")
	mira_telescopica.configurar(self)
	transform_inicial = global_transform
	ultima_posicion_suelo = global_position
	inclinacion_camara = pivote_camara.rotation.x
	inclinacion_camara_inicial = inclinacion_camara
	transform_base_camara = global_transform.affine_inverse() * objetivo_camara.global_transform
	_sincronizar_soporte_camara()
	dinero = dinero_inicial
	estadisticas.murio.connect(_al_morir)
	inventario.contenido_cambiado.connect(_al_cambiar_contenido)
	inventario.peso_cambiado.connect(hud.actualizar_peso)
	inventario.slot_activo_cambiado.connect(_al_cambiar_slot_inventario)
	municion.reserva_cambiada.connect(_al_cambiar_reserva)
	hud.vincular_estadisticas(estadisticas)
	hud.actualizar_dinero(dinero)
	hud.actualizar_peso(inventario.peso_total, inventario.capacidad_peso)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	menu_juego.configurar_pausa(self)
	actualizar_ui()
	actualizar_hud_municion()
	get_node("/root/AudioMundo").registrar_jugador(self)


func _input(event: InputEvent) -> void:
	if event.is_action_released("ui_apuntar"):
		mira_telescopica.cancelar()
	if esta_muerto or event.is_echo():
		return
	if event.is_action_pressed("ui_inventario"):
		if interfaz_activa == ui_inventario:
			cerrar_interfaz()
		else:
			cerrar_interfaz()
			ui_inventario.configurar(self)
			abrir_interfaz(ui_inventario)
		get_viewport().set_input_as_handled()
		return
	if interfaz_activa == ui_inventario and event.is_action_pressed("ui_tirar"):
		ui_inventario.tirar_bajo_cursor()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accionar") and interaccion.interactuar():
		get_viewport().set_input_as_handled()
		return
	# Se procesa antes del GUI para que Escape también cierre interfaces con foco.
	if event.is_action_pressed("ui_cancel"):
		if interfaz_activa != null:
			cerrar_interfaz()
		else:
			abrir_interfaz(menu_juego)
		get_viewport().set_input_as_handled()


func controles_juego_habilitados() -> bool:
	return interfaz_activa == null and not esta_muerto


func mostrar_mensaje(texto: String, clave: StringName = &"", persistente: bool = false) -> void:
	hud.mostrar_mensaje(texto, clave, persistente)
	if interfaz_activa == ui_inventario and not persistente:
		ui_inventario.mostrar_aviso(texto)


func mostrar_numero_danio(dano_confirmado: float) -> void:
	hud.mostrar_numero_danio(dano_confirmado)


func ocultar_mensaje(clave: StringName) -> void:
	hud.ocultar_mensaje(clave)


func _al_cambiar_slot_inventario(_nuevo_slot: int) -> void:
	actualizar_ui()
	equipar_item_actual()


func _al_cambiar_reserva(_categoria: int, _cantidad: int) -> void:
	actualizar_hud_municion()


func _al_cambiar_contenido() -> void:
	actualizar_ui()
	var activo := inventario.obtener_item_activo()
	var equipado: ItemData = objeto_equipado_actual.datos_item if objeto_equipado_actual is ItemMundo else null
	if not esta_muerto and activo != equipado:
		equipar_item_actual()


func abrir_mochila_muerte(mochila: MochilaMuerte) -> void:
	cerrar_interfaz()
	ui_inventario.configurar(self, mochila)
	abrir_interfaz(ui_inventario)


# Inventario y tiendas podrán abrir sus propios Control mediante este método.
func abrir_interfaz(interfaz: Control) -> void:
	if esta_muerto or interfaz == null or interfaz == interfaz_activa:
		return
	if interfaz_activa != null:
		cerrar_interfaz()
	interfaz_activa = interfaz
	mira_telescopica.cancelar()
	if objeto_equipado_actual is Consumible:
		objeto_equipado_actual.cancelar_consumo()
	_cancelar_golpe()
	_cancelar_disparo()
	interfaz.show()
	if interfaz == menu_juego:
		_hud_antes_de_pausa = hud.visible
		hud.hide()
		get_node("/root/Sesion").pausar(true)
	interfaz.visibility_changed.connect(_al_cambiar_visibilidad_interfaz)
	interfaz.tree_exiting.connect(cerrar_interfaz)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	salto_solicitado = false
	velocity.x = 0.0
	velocity.z = 0.0
	interaccion.actualizar_mensaje()


func cerrar_interfaz() -> void:
	if interfaz_activa == null:
		return
	var interfaz := interfaz_activa
	interfaz_activa = null
	interfaz.visibility_changed.disconnect(_al_cambiar_visibilidad_interfaz)
	interfaz.tree_exiting.disconnect(cerrar_interfaz)
	interfaz.hide()
	if interfaz == menu_juego:
		hud.visible = _hud_antes_de_pausa
		get_node("/root/Sesion").pausar(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _al_cambiar_visibilidad_interfaz() -> void:
	if interfaz_activa != null and not interfaz_activa.is_visible_in_tree():
		cerrar_interfaz()


func _unhandled_input(event: InputEvent) -> void:
	if not controles_juego_habilitados():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity * mira_telescopica.multiplicador_sensibilidad())
		_inclinar_camara(event.relative.y)

	if event.is_action_pressed("ui_apuntar"):
		mira_telescopica.establecer_apuntado(true)
		get_viewport().set_input_as_handled()
		return

	for i in range(ACCIONES_SLOTS.size()):
		if event.is_action_pressed(ACCIONES_SLOTS[i]):
			cambiar_slot_activo(i)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_accept"):
		salto_solicitado = true
		get_viewport().set_input_as_handled()
		return

	# --- TIRAR OBJETO AL SUELO CON LA TECLA Q (ui_tirar) ---
	if event.is_action_pressed("ui_tirar"):
		tirar_objeto_activo()
		return

	if event.is_action_pressed("ui_recargar"):
		if objeto_equipado_actual is ArmaFuego:
			(objeto_equipado_actual as ArmaFuego).recargar()
		get_viewport().set_input_as_handled()
		return
		
	# --- USAR EL OBJETO EQUIPADO EN LA MANO (ej. con el clic izquierdo o acción de atacar) ---
	if event.is_action_pressed("ui_atacar"): # O la acción que tengas mapeada para usar ítems
		usar_item_equipado()

func _inclinar_camara(desplazamiento_vertical: float) -> void:
	inclinacion_camara = clampf(inclinacion_camara - desplazamiento_vertical * mouse_sensitivity * mira_telescopica.multiplicador_sensibilidad(), deg_to_rad(-80), deg_to_rad(80))
	pivote_camara.rotation.x = inclinacion_camara


func _process(delta: float) -> void:
	var destino_local := _obtener_destino_camara()
	var factor_suavizado := 1.0 - exp(-suavizado_camara * delta)
	soporte_camara.transform = soporte_camara.transform.interpolate_with(destino_local, factor_suavizado)


func _sincronizar_soporte_camara() -> void:
	soporte_camara.transform = _obtener_destino_camara()


func _obtener_destino_camara() -> Transform3D:
	var objetivo_local := global_transform.affine_inverse() * objetivo_camara.global_transform
	return transform_base_camara.interpolate_with(objetivo_local, intensidad_movimiento_camara)


func _physics_process(delta: float) -> void:
	interaccion.actualizar_mensaje()
	if esta_muerto:
		_tiempo_reaparicion -= delta
		if _tiempo_reaparicion <= 0.0:
			_reaparecer()
		return
	if global_position.y < transform_inicial.origin.y - profundidad_vacio:
		morir()
		return
	_espera_entre_golpes = maxf(_espera_entre_golpes - delta, 0.0)
	_espera_ruido = maxf(_espera_ruido - delta, 0.0)
	_actualizar_golpe(delta)
	_actualizar_disparo(delta)
	if objeto_equipado_actual is ArmaFuego:
		var datos_arma := (objeto_equipado_actual as ArmaFuego).datos_item as ArmaFuegoData
		if datos_arma != null and datos_arma.actualizar_recarga():
			actualizar_hud_municion()

	if not is_on_floor():
		velocity.y -= gravity * delta

	var controles_habilitados := controles_juego_habilitados()
	var factor_peso := inventario.multiplicador_movimiento()
	if controles_habilitados and factor_peso > 0.0 and salto_solicitado and is_on_floor():
		velocity.y = jump_velocity
	salto_solicitado = false

	var current_speed := walk_speed
	var is_running := false

	var input_dir := Vector2.ZERO
	if controles_habilitados and factor_peso > 0.0:
		input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if carrera_agotada and estadisticas.stamina_actual >= minf(stamina_para_volver_correr, estadisticas.stamina_maxima):
		carrera_agotada = false
	if direction and Input.is_action_pressed("ui_correr") and not carrera_agotada:
		if estadisticas.consumir_stamina(stamina_correr_por_segundo * delta):
			current_speed = run_speed
			is_running = true
		else:
			carrera_agotada = true
	estadisticas.actualizar(delta, not is_running)
	current_speed *= factor_peso

	var target_anim := _animacion_reposo()

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		target_anim = "CharacterArmature|Run" if is_running else "CharacterArmature|Walk"
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	if not golpe_en_curso and not disparo_en_curso and current_anim != target_anim:
		current_anim = target_anim
		state_machine.travel(current_anim)

	var posicion_antes := global_position
	move_and_slide()
	_actualizar_pasos(posicion_antes, is_running)
	if is_on_floor():
		ultima_posicion_suelo = global_position
	_emitir_ruido_movimiento(is_running)
	if global_position.y < transform_inicial.origin.y - profundidad_vacio:
		morir()


func _emitir_ruido_movimiento(corriendo: bool) -> void:
	if _espera_ruido > 0.0 or Vector2(velocity.x, velocity.z).length() < 0.1:
		return
	# Correr se oye más lejos; el pulso evita emitir un evento por cada frame.
	SistemaRuido.emitir(self, 16.0 if corriendo else 8.0)
	_espera_ruido = 0.3


func _actualizar_pasos(anterior: Vector3, corriendo: bool) -> void:
	var distancia := Vector2(global_position.x - anterior.x, global_position.z - anterior.z).length()
	if not controles_juego_habilitados() or not is_on_floor() or distancia < 0.001:
		_distancia_pasos = 0.0
		get_node("/root/AudioMundo").pasos.stop()
		return
	_distancia_pasos += distancia
	if _distancia_pasos >= (1.9 if corriendo else 1.45):
		_distancia_pasos = 0.0
		get_node("/root/AudioMundo").paso()


func _animacion_reposo() -> String:
	if objeto_equipado_actual is ArmaBlanca:
		return "CharacterArmature|Idle_Sword"
	if objeto_equipado_actual is ArmaFuego or objeto_equipado_actual is Consumible:
		return "CharacterArmature|Idle_Gun_Pointing"
	return "CharacterArmature|Idle"


func puede_iniciar_disparo(datos: ArmaFuegoData) -> bool:
	var estados := animation_tree.tree_root as AnimationNodeStateMachine
	return controles_juego_habilitados() and not golpe_en_curso and animation_player.has_animation(datos.animacion_disparo) and estados.has_node(datos.animacion_disparo)


func iniciar_disparo(arma: ArmaFuego, datos: ArmaFuegoData) -> bool:
	if arma != objeto_equipado_actual or not puede_iniciar_disparo(datos):
		return false
	_duracion_disparo = animation_player.get_animation(datos.animacion_disparo).length
	_tiempo_disparo = 0.0
	disparo_en_curso = true
	current_anim = datos.animacion_disparo
	state_machine.start(current_anim, true)
	return true


func _actualizar_disparo(delta: float) -> void:
	if not disparo_en_curso:
		return
	_tiempo_disparo += delta
	if _tiempo_disparo >= _duracion_disparo:
		_cancelar_disparo()


func _cancelar_disparo() -> void:
	if not disparo_en_curso:
		return
	disparo_en_curso = false
	if not esta_muerto:
		current_anim = _animacion_reposo()
		state_machine.start(current_anim, true)


func puede_iniciar_golpe(datos: ArmaBlancaData) -> bool:
	var estados := animation_tree.tree_root as AnimationNodeStateMachine
	return controles_juego_habilitados() and not golpe_en_curso and not disparo_en_curso and _espera_entre_golpes <= 0.0 and animation_player.has_animation(datos.animacion_golpe) and estados.has_node(datos.animacion_golpe)


func iniciar_golpe(arma: ArmaBlanca, datos: ArmaBlancaData) -> void:
	if arma != objeto_equipado_actual or not puede_iniciar_golpe(datos):
		return
	_arma_golpe = arma
	_duracion_golpe = animation_player.get_animation(datos.animacion_golpe).length
	_tiempo_golpe = 0.0
	_instante_impacto = _duracion_golpe * datos.fraccion_impacto
	_impacto_aplicado = false
	_espera_entre_golpes = maxf(_duracion_golpe, datos.tiempo_entre_golpes)
	golpe_en_curso = true
	current_anim = datos.animacion_golpe
	state_machine.start(current_anim, true)


func _actualizar_golpe(delta: float) -> void:
	if not golpe_en_curso:
		return
	if not is_instance_valid(_arma_golpe) or _arma_golpe != objeto_equipado_actual or _arma_golpe.is_queued_for_deletion():
		_cancelar_golpe()
		return
	_tiempo_golpe += delta
	if not _impacto_aplicado and _tiempo_golpe >= _instante_impacto:
		_impacto_aplicado = true
		_arma_golpe.aplicar_danio()
	if _tiempo_golpe >= _duracion_golpe:
		_cancelar_golpe()


func _cancelar_golpe() -> void:
	if not golpe_en_curso:
		return
	golpe_en_curso = false
	_arma_golpe = null
	if not esta_muerto:
		current_anim = _animacion_reposo()
		state_machine.start(current_anim, true)


func recibir_danio(cantidad: float) -> void:
	if not esta_muerto:
		estadisticas.recibir_danio(cantidad)


func recibir_danio_desde(cantidad: float, _atacante: Node3D) -> void:
	if not ZonaSegura.protegida(get_tree(), global_position):
		recibir_danio(cantidad)


func morir() -> void:
	recibir_danio(estadisticas.vida_maxima)


func _al_morir() -> void:
	if esta_muerto:
		return
	esta_muerto = true
	mira_telescopica.cancelar()
	_cancelar_golpe()
	_cancelar_disparo()
	_tiempo_reaparicion = maxf(demora_reaparicion, animation_player.get_animation(ANIMACION_MUERTE).length)
	velocity = Vector3.ZERO
	salto_solicitado = false
	carrera_agotada = false
	cerrar_interfaz()
	var perdida := mini(dinero, ceili(dinero * clampf(porcentaje_perdida_dinero, 0.0, 1.0)))
	dinero -= perdida
	_soltar_pertenencias(perdida)
	mostrar_mensaje("Has muerto. Perdiste $%d. Reapareciendo..." % perdida)
	current_anim = ANIMACION_MUERTE
	state_machine.start(current_anim, true)


func _soltar_pertenencias(perdida: int) -> void:
	var contenedor: Node = get_tree().current_scene
	if contenedor == null:
		contenedor = get_parent()
	# Si la muerte fue por caída al vacío, usar el último suelo para que el botín sea recuperable.
	var origen := ultima_posicion_suelo if global_position.y < transform_inicial.origin.y - profundidad_vacio else global_position
	var mochila := ESCENA_MOCHILA.instantiate() as MochilaMuerte
	contenedor.add_child(mochila)
	mochila.global_position = _posicion_mochila_en_suelo(origen)
	_limpiar_mano()
	mochila.guardar_inventario(inventario)
	if perdida > 0:
		var dinero_suelto := GeneradorObjetos.dispersar(CatalogoRecursos.escena(CatalogoRecursos.Tipo.DINERO), contenedor, origen, 0.5, 0.7, 1.2) as RecursoMundo
		if dinero_suelto != null:
			dinero_suelto.cantidad = perdida
	actualizar_hud_municion()


func _posicion_mochila_en_suelo(origen: Vector3) -> Vector3:
	var consulta := PhysicsRayQueryParameters3D.create(origen + Vector3.UP * 2.0, origen - Vector3.UP * 8.0)
	consulta.exclude = [get_rid()]
	var impacto := get_world_3d().direct_space_state.intersect_ray(consulta)
	return (impacto.position if not impacto.is_empty() else origen) + Vector3.UP * 0.15


func _reaparecer() -> void:
	global_transform = transform_inicial
	_sincronizar_soporte_camara()
	inclinacion_camara = inclinacion_camara_inicial
	pivote_camara.rotation.x = inclinacion_camara
	velocity = Vector3.ZERO
	salto_solicitado = false
	carrera_agotada = false
	estadisticas.restaurar()
	ultima_posicion_suelo = global_position
	esta_muerto = false
	_espera_entre_golpes = 0.0
	current_anim = _animacion_reposo()
	state_machine.start(current_anim, true)
	reset_physics_interpolation()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mostrar_mensaje("Volviste al punto inicial.")
	actualizar_hud_municion()


# --- FUNCIONES DE INVENTARIO ---

func usar_item_equipado() -> void:
	if not controles_juego_habilitados():
		return
	# Verificamos si tenemos un objeto equipado en la mano actualmente
	if objeto_equipado_actual != null:
		# Verificamos si ese objeto tiene el método "ejecutar_accion"
		if objeto_equipado_actual.has_method("ejecutar_accion"):
			if objeto_equipado_actual.has_method("puede_ejecutar_accion") and not objeto_equipado_actual.puede_ejecutar_accion():
				return
			var item: ItemData = inventario.obtener_item_activo()
			var costo: float = item.costo_stamina if item != null else 0.0
			if not estadisticas.consumir_stamina(costo):
				mostrar_mensaje("Stamina insuficiente.")
				return
			objeto_equipado_actual.ejecutar_accion()
		else:
			print("El objeto equipado no tiene acciones especiales.")
	else:
		print("No tienes nada equipado en la mano para usar.")


func consumir_item_equipado(consumible: Consumible) -> bool:
	if not controles_juego_habilitados() or consumible != objeto_equipado_actual:
		return false
	var datos := inventario.obtener_item_activo() as ConsumibleData
	if datos == null or datos != consumible.datos_item or estadisticas.vida_actual >= estadisticas.vida_maxima:
		return false
	var curacion := minf(datos.curacion, estadisticas.vida_maxima - estadisticas.vida_actual)
	inventario.quitar_item_activo()
	estadisticas.curar(curacion)
	mostrar_mensaje("Recuperaste %s puntos de vida." % Inventario.formatear_peso(curacion))
	return true

func agregar_item(item: ItemData) -> bool:
	var indice: int = inventario.agregar_item(item)
	if indice < 0:
		mostrar_mensaje(inventario.mensaje_rechazo(item))
		return false
	print("Recogido: ", item.nombre, " en slot ", indice)
	return true


func cambiar_slot_activo(nuevo_slot: int) -> void:
	inventario.cambiar_slot_activo(nuevo_slot)


func _limpiar_mano() -> void:
	mira_telescopica.cancelar()
	if objeto_equipado_actual is ArmaFuego:
		objeto_equipado_actual.detener_audio_recarga()
	if objeto_equipado_actual is Consumible:
		objeto_equipado_actual.cancelar_consumo()
	_cancelar_golpe()
	_cancelar_disparo()
	if objeto_equipado_actual != null:
		objeto_equipado_actual.queue_free()
		objeto_equipado_actual = null


func actualizar_hud_municion() -> void:
	var datos := inventario.obtener_item_activo() as ArmaFuegoData
	if datos != null:
		datos.actualizar_recarga()
	hud.actualizar_municion(datos, municion.obtener(datos.categoria_municion) if datos != null else 0)


func equipar_item_actual() -> void:
	_limpiar_mano()
		
	# 2. Revisamos si hay algo en el slot activo actual
	var item: ItemData = inventario.obtener_item_activo()
	if item == null:
		actualizar_hud_municion()
		return
		
	# 3. Si tiene escena de mundo, la instanciamos en la mano
	if item.escena_mundo and mano_jugador:
		objeto_equipado_actual = item.escena_mundo.instantiate()
		# Configurar antes de add_child: _ready() ya debe verlo como equipado.
		if objeto_equipado_actual is ItemMundo:
			objeto_equipado_actual.datos_item = item
			objeto_equipado_actual.esta_equipado = true
			objeto_equipado_actual.portador = self
			objeto_equipado_actual.jugador_en_rango = null
		
		# Si es un RigidBody, lo congelamos y DESACTIVAMOS sus colisiones para que no interfieran
		if objeto_equipado_actual is RigidBody3D:
			objeto_equipado_actual.freeze = true
			objeto_equipado_actual.collision_layer = 0
			objeto_equipado_actual.collision_mask = 0
			# Desactivamos sus formas de colisión para que no choquen con el personaje
			for hijo in objeto_equipado_actual.get_children():
				if hijo is CollisionShape3D:
					hijo.disabled = true
				elif hijo is Area3D:
					hijo.monitoring = false
					hijo.monitorable = false
					hijo.collision_layer = 0
					hijo.collision_mask = 0
			
		mano_jugador.add_child(objeto_equipado_actual)
		
		objeto_equipado_actual.position = item.posicion_mano
		objeto_equipado_actual.rotation_degrees = item.rotacion_mano_grados
		objeto_equipado_actual.scale = item.escala_mano
	if not golpe_en_curso and not disparo_en_curso and Vector2(velocity.x, velocity.z).length() < 0.1:
		current_anim = _animacion_reposo()
		state_machine.travel(current_anim)
	actualizar_hud_municion()


func tirar_objeto_activo() -> void:
	if not controles_juego_habilitados():
		return
	tirar_objeto(inventario.slot_activo)


func tirar_objeto(indice: int) -> bool:
	if esta_muerto or (interfaz_activa != null and interfaz_activa != ui_inventario):
		return false
	var item_a_tirar := inventario.obtener_item(indice)
	if item_a_tirar == null or item_a_tirar.escena_mundo == null:
		return false

	var posicion: Variant = _posicion_para_soltar()
	if posicion == null:
		mostrar_mensaje("No hay espacio cerca para soltar el objeto.")
		return false
	var direccion: Vector3 = (posicion - global_position) * Vector3(1, 0, 1)
	var impulso := direccion.normalized() * 1.2 + Vector3.UP * 0.8
	var contenedor: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	var objeto_instancia := GeneradorObjetos.crear(item_a_tirar.escena_mundo, contenedor, posicion, impulso, item_a_tirar)
	if objeto_instancia == null:
		push_warning("La escena de '%s' debe tener un RigidBody3D como nodo raíz." % item_a_tirar.nombre)
		return false

	inventario.quitar_item(indice)
	print("Has tirado: ", item_a_tirar.nombre)
	actualizar_hud_municion()
	return true


func _posicion_para_soltar() -> Variant:
	var origen := global_position + Vector3.UP * 1.1
	var espacio := get_world_3d().direct_space_state
	var esfera := SphereShape3D.new()
	esfera.radius = 0.55
	for direccion in [-global_basis.z, global_basis.x, -global_basis.x, global_basis.z]:
		var posicion: Vector3 = origen + direccion * 1.3
		var rayo := PhysicsRayQueryParameters3D.create(origen, posicion)
		rayo.exclude = [get_rid()]
		if not espacio.intersect_ray(rayo).is_empty():
			continue
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = esfera
		consulta.transform.origin = posicion
		consulta.exclude = [get_rid()]
		if espacio.intersect_shape(consulta, 1).is_empty():
			return posicion
	return null


func actualizar_ui() -> void:
	for i in range(inventario.cantidad_slots):
		var slot := slots_ui[i]
		var icono_rect := slot.get_node_or_null("TextureRect") as TextureRect

		# Resaltamos el slot activo
		slot.modulate = Color(1.3, 1.3, 1.0) if i == inventario.slot_activo else Color(1, 1, 1)

		var item_datos: ItemData = inventario.items[i]
		if item_datos != null:
			if icono_rect:
				icono_rect.texture = item_datos.icono
				icono_rect.visible = true
			slot.self_modulate = Color.GREEN
		else:
			if icono_rect:
				icono_rect.texture = null
				icono_rect.visible = false
			slot.self_modulate = Color.GRAY
