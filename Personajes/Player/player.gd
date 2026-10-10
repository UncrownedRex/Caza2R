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

@onready var objetivo_camara: Node3D = $Personaje/RootNode/CharacterArmature/Skeleton3D/CameraCabeza/ObjetivoCamara
@onready var soporte_camara: Node3D = $SoporteCamara
@onready var pivote_camara: Node3D = $SoporteCamara/PivoteCamara
@onready var camera_3d: Camera3D = $SoporteCamara/PivoteCamara/Camera3D
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_player: AnimationPlayer = $Personaje/AnimationPlayer
@onready var state_machine: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")
@onready var menu_juego: Control = $CanvasLayer/MenuJuego
@onready var estadisticas: EstadisticasVitales = $EstadisticasVitales
@onready var inventario: Node = $Inventario
@onready var hud: Control = $CanvasLayer/HUD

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
		return inventario.items as Array[ItemData]

var slot_activo: int:
	get:
		return int(inventario.slot_activo)
	set(valor):
		inventario.cambiar_slot_activo(valor)

var objeto_equipado_actual: Node3D = null
var interfaz_activa: Control = null
var salto_solicitado: bool = false
var esta_muerto: bool = false
var carrera_agotada: bool = false
var transform_inicial: Transform3D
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
var dinero: int = 0:
	set(valor):
		dinero = maxi(valor, 0)
		if is_node_ready():
			hud.actualizar_dinero(dinero)


func _ready() -> void:
	add_to_group("Jugador")
	transform_inicial = global_transform
	inclinacion_camara = pivote_camara.rotation.x
	inclinacion_camara_inicial = inclinacion_camara
	transform_base_camara = global_transform.affine_inverse() * objetivo_camara.global_transform
	_sincronizar_soporte_camara()
	dinero = dinero_inicial
	estadisticas.murio.connect(_al_morir)
	inventario.contenido_cambiado.connect(actualizar_ui)
	inventario.slot_activo_cambiado.connect(_al_cambiar_slot_inventario)
	hud.vincular_estadisticas(estadisticas)
	hud.actualizar_dinero(dinero)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	$CanvasLayer/MenuJuego/Panel/VBoxContainer/Continuar.pressed.connect(cerrar_interfaz)
	actualizar_ui()


func _input(event: InputEvent) -> void:
	if esta_muerto:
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


func ocultar_mensaje(clave: StringName) -> void:
	hud.ocultar_mensaje(clave)


func _al_cambiar_slot_inventario(_nuevo_slot: int) -> void:
	actualizar_ui()
	equipar_item_actual()


# Inventario y tiendas podrán abrir sus propios Control mediante este método.
func abrir_interfaz(interfaz: Control) -> void:
	if esta_muerto or interfaz == null or interfaz == interfaz_activa:
		return
	if interfaz_activa != null:
		cerrar_interfaz()
	interfaz_activa = interfaz
	_cancelar_golpe()
	interfaz.show()
	interfaz.visibility_changed.connect(_al_cambiar_visibilidad_interfaz)
	interfaz.tree_exiting.connect(cerrar_interfaz)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	salto_solicitado = false
	velocity.x = 0.0
	velocity.z = 0.0


func cerrar_interfaz() -> void:
	if interfaz_activa == null:
		return
	var interfaz := interfaz_activa
	interfaz_activa = null
	interfaz.visibility_changed.disconnect(_al_cambiar_visibilidad_interfaz)
	interfaz.tree_exiting.disconnect(cerrar_interfaz)
	interfaz.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _al_cambiar_visibilidad_interfaz() -> void:
	if interfaz_activa != null and not interfaz_activa.is_visible_in_tree():
		cerrar_interfaz()


func _unhandled_input(event: InputEvent) -> void:
	if not controles_juego_habilitados():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_inclinar_camara(event.relative.y)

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
		
	# --- USAR EL OBJETO EQUIPADO EN LA MANO (ej. con el clic izquierdo o acción de atacar) ---
	if event.is_action_pressed("ui_atacar"): # O la acción que tengas mapeada para usar ítems
		usar_item_equipado()

func _inclinar_camara(desplazamiento_vertical: float) -> void:
	inclinacion_camara = clampf(inclinacion_camara - desplazamiento_vertical * mouse_sensitivity, deg_to_rad(-80), deg_to_rad(80))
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
	if esta_muerto:
		_tiempo_reaparicion -= delta
		if _tiempo_reaparicion <= 0.0:
			_reaparecer()
		return
	if global_position.y < transform_inicial.origin.y - profundidad_vacio:
		morir()
		return
	_espera_entre_golpes = maxf(_espera_entre_golpes - delta, 0.0)
	_actualizar_golpe(delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	var controles_habilitados := controles_juego_habilitados()
	if controles_habilitados and salto_solicitado and is_on_floor():
		velocity.y = jump_velocity
	salto_solicitado = false

	var current_speed := walk_speed
	var is_running := false

	var input_dir := Vector2.ZERO
	if controles_habilitados:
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

	var target_anim := "CharacterArmature|Idle"

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		target_anim = "CharacterArmature|Run" if is_running else "CharacterArmature|Walk"
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	if not golpe_en_curso and current_anim != target_anim:
		current_anim = target_anim
		state_machine.travel(current_anim)

	move_and_slide()
	if global_position.y < transform_inicial.origin.y - profundidad_vacio:
		morir()


func puede_iniciar_golpe(datos: ArmaBlancaData) -> bool:
	var estados := animation_tree.tree_root as AnimationNodeStateMachine
	return controles_juego_habilitados() and not golpe_en_curso and _espera_entre_golpes <= 0.0 and animation_player.has_animation(datos.animacion_golpe) and estados.has_node(datos.animacion_golpe)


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
		current_anim = "CharacterArmature|Idle"
		state_machine.start(current_anim, true)


func recibir_danio(cantidad: float) -> void:
	if not esta_muerto:
		estadisticas.recibir_danio(cantidad)


func morir() -> void:
	recibir_danio(estadisticas.vida_maxima)


func _al_morir() -> void:
	if esta_muerto:
		return
	esta_muerto = true
	_cancelar_golpe()
	_tiempo_reaparicion = maxf(demora_reaparicion, animation_player.get_animation(ANIMACION_MUERTE).length)
	velocity = Vector3.ZERO
	salto_solicitado = false
	carrera_agotada = false
	cerrar_interfaz()
	var perdida := mini(dinero, ceili(dinero * clampf(porcentaje_perdida_dinero, 0.0, 1.0)))
	dinero -= perdida
	mostrar_mensaje("Has muerto. Perdiste $%d. Reapareciendo..." % perdida)
	current_anim = ANIMACION_MUERTE
	state_machine.start(current_anim, true)


func _reaparecer() -> void:
	global_transform = transform_inicial
	_sincronizar_soporte_camara()
	inclinacion_camara = inclinacion_camara_inicial
	pivote_camara.rotation.x = inclinacion_camara
	velocity = Vector3.ZERO
	salto_solicitado = false
	carrera_agotada = false
	estadisticas.restaurar()
	esta_muerto = false
	_espera_entre_golpes = 0.0
	current_anim = "CharacterArmature|Idle"
	state_machine.start(current_anim, true)
	reset_physics_interpolation()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mostrar_mensaje("Volviste al punto inicial.")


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

func agregar_item(item: ItemData) -> bool:
	var indice: int = inventario.agregar_item(item)
	if indice < 0:
		print("Inventario lleno.")
		return false
	print("Recogido: ", item.nombre, " en slot ", indice)
	if indice == inventario.slot_activo:
		equipar_item_actual()
	return true


func cambiar_slot_activo(nuevo_slot: int) -> void:
	inventario.cambiar_slot_activo(nuevo_slot)


func _limpiar_mano() -> void:
	_cancelar_golpe()
	if objeto_equipado_actual != null:
		objeto_equipado_actual.queue_free()
		objeto_equipado_actual = null


func equipar_item_actual() -> void:
	_limpiar_mano()
		
	# 2. Revisamos si hay algo en el slot activo actual
	var item: ItemData = inventario.obtener_item_activo()
	if item == null:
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
			
		mano_jugador.add_child(objeto_equipado_actual)
		
		objeto_equipado_actual.position = item.posicion_mano
		objeto_equipado_actual.rotation_degrees = item.rotacion_mano_grados
		objeto_equipado_actual.scale = item.escala_mano


func tirar_objeto_activo() -> void:
	if not controles_juego_habilitados():
		return
	var item_a_tirar: ItemData = inventario.obtener_item_activo()
	if item_a_tirar == null or item_a_tirar.escena_mundo == null:
		print("El slot activo está vacío o no tiene escena de mundo.")
		return

	var objeto_instancia := item_a_tirar.escena_mundo.instantiate() as RigidBody3D
	if objeto_instancia == null:
		push_warning("La escena de '%s' debe tener un RigidBody3D como nodo raíz." % item_a_tirar.nombre)
		return

	_limpiar_mano()

	# Le devolvemos el recurso de datos al objeto tirado
	if "datos_item" in objeto_instancia:
		objeto_instancia.datos_item = item_a_tirar
	if objeto_instancia is ItemMundo:
		objeto_instancia.esta_equipado = false

	# Lo posicionamos enfrente del jugador y lo agregamos al mundo
	get_tree().current_scene.add_child(objeto_instancia)
	objeto_instancia.global_position = global_position + (-global_transform.basis.z * 1.5) + Vector3(0, 1, 0)

	# Impulso hacia adelante
	var direccion_lanzamiento := -global_transform.basis.z * 5.0 + Vector3(0, 2, 0)
	objeto_instancia.apply_impulse(direccion_lanzamiento)

	inventario.quitar_item_activo()
	print("Has tirado: ", item_a_tirar.nombre)
	actualizar_ui()


func actualizar_ui() -> void:
	for i in range(inventario.items.size()):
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
