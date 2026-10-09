extends CharacterBody3D

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

@onready var camera_3d: Camera3D = $Camera3D
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")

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

# --- SISTEMA DE INVENTARIO (BARRA DE HERRAMIENTAS DE 3 SLOTS) ---
var barra_herramientas: Array[ItemData] = [null, null, null]
var slot_activo: int = 0
var objeto_equipado_actual: Node3D = null


func _ready() -> void:
	add_to_group("Jugador")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	actualizar_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_3d.rotate_x(-event.relative.y * mouse_sensitivity)
		camera_3d.rotation.x = clamp(camera_3d.rotation.x, deg_to_rad(-80), deg_to_rad(80))

	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# --- SELECCIÓN DE SLOTS CON LAS TECLAS 1, 2 Y 3 ---
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: cambiar_slot_activo(0)
			KEY_2: cambiar_slot_activo(1)
			KEY_3: cambiar_slot_activo(2)

	# --- TIRAR OBJETO AL SUELO CON LA TECLA Q (ui_tirar) ---
	if event.is_action_pressed("ui_tirar"):
		tirar_objeto_activo()
		
	# --- USAR EL OBJETO EQUIPADO EN LA MANO (ej. con el clic izquierdo o acción de atacar) ---
	if event.is_action_pressed("ui_atacar"): # O la acción que tengas mapeada para usar ítems
		usar_item_equipado()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	var current_speed := walk_speed
	var is_running := false
	if Input.is_action_pressed("ui_correr"):
		current_speed = run_speed
		is_running = true

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	var target_anim := "CharacterArmature|Idle"

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		target_anim = "CharacterArmature|Run" if is_running else "CharacterArmature|Walk"
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	if current_anim != target_anim:
		current_anim = target_anim
		state_machine.travel(current_anim)

	move_and_slide()


# --- FUNCIONES DE INVENTARIO ---

func usar_item_equipado() -> void:
	# Verificamos si tenemos un objeto equipado en la mano actualmente
	if objeto_equipado_actual != null:
		# Verificamos si ese objeto tiene el método "ejecutar_accion"
		if objeto_equipado_actual.has_method("ejecutar_accion"):
			objeto_equipado_actual.ejecutar_accion()
		else:
			print("El objeto equipado no tiene acciones especiales.")
	else:
		print("No tienes nada equipado en la mano para usar.")

func agregar_item(item: ItemData) -> bool:
	for i in range(barra_herramientas.size()):
		if barra_herramientas[i] == null:
			barra_herramientas[i] = item
			print("Recogido: ", item.nombre, " en slot ", i)
			actualizar_ui()

			# Si lo recogimos en el slot seleccionado, lo equipamos de inmediato
			if i == slot_activo:
				equipar_item_actual()

			return true
	print("¡Inventario lleno!")
	return false


func cambiar_slot_activo(nuevo_slot: int) -> void:
	if nuevo_slot == slot_activo:
		return
	slot_activo = nuevo_slot
	actualizar_ui()
	equipar_item_actual()


func _limpiar_mano() -> void:
	if objeto_equipado_actual != null:
		objeto_equipado_actual.queue_free()
		objeto_equipado_actual = null


func equipar_item_actual() -> void:
	# 1. Limpiamos el objeto que teníamos antes en la mano visualmente
	if objeto_equipado_actual != null:
		objeto_equipado_actual.queue_free()
		objeto_equipado_actual = null
		
	# 2. Revisamos si hay algo en el slot activo actual
	var item = barra_herramientas[slot_activo]
	if item == null:
		return
		
	# 3. Si tiene escena de mundo, la instanciamos en la mano
	if item.escena_mundo and mano_jugador:
		objeto_equipado_actual = item.escena_mundo.instantiate()
		
		# Si es un RigidBody, lo congelamos y DESACTIVAMOS sus colisiones para que no interfieran
		if objeto_equipado_actual is RigidBody3D:
			objeto_equipado_actual.freeze = true
			# Desactivamos sus formas de colisión para que no choquen con el personaje
			for hijo in objeto_equipado_actual.get_children():
				if hijo is CollisionShape3D:
					hijo.disabled = true
				elif hijo is Area3D:
					hijo.monitoring = false
					hijo.monitorable = false
			
		mano_jugador.add_child(objeto_equipado_actual)
		
		# Reseteamos posición, rotación y FORZAMOS la escala a 1 (evita que se vuelva invisible)
		objeto_equipado_actual.position = Vector3(-0.005, 0.001, -0.0001) # Ejemplo de desplazamiento
		objeto_equipado_actual.rotation = Vector3(deg_to_rad(0), deg_to_rad(0), deg_to_rad(90)) # Ejemplo de giro
		objeto_equipado_actual.scale = Vector3(0.01, 0.01, 0.01)


func tirar_objeto_activo() -> void:
	var item_a_tirar := barra_herramientas[slot_activo]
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

	# Lo posicionamos enfrente del jugador y lo agregamos al mundo
	get_tree().current_scene.add_child(objeto_instancia)
	objeto_instancia.global_position = global_position + (-global_transform.basis.z * 1.5) + Vector3(0, 1, 0)

	# Impulso hacia adelante
	var direccion_lanzamiento := -global_transform.basis.z * 5.0 + Vector3(0, 2, 0)
	objeto_instancia.apply_impulse(direccion_lanzamiento)

	barra_herramientas[slot_activo] = null
	print("Has tirado: ", item_a_tirar.nombre)
	actualizar_ui()


func actualizar_ui() -> void:
	for i in range(barra_herramientas.size()):
		var slot := slots_ui[i]
		var icono_rect := slot.get_node_or_null("TextureRect") as TextureRect

		# Resaltamos el slot activo
		slot.modulate = Color(1.3, 1.3, 1.0) if i == slot_activo else Color(1, 1, 1)

		var item_datos := barra_herramientas[i]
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
