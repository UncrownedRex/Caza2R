class_name ItemMundo
extends RigidBody3D

@export var datos_item: ItemData
@export var suministro_id: StringName = &""

var jugador_en_rango: Node3D = null
var esta_equipado: bool = false # Bandera para saber si está en la mano o en el suelo
var portador: Node3D = null

func _ready() -> void:
	if suministro_id != &"":
		add_to_group("SuministroInicial")
	$Area3D.body_entered.connect(_on_body_entered)
	$Area3D.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if esta_equipado: return # Si está en la mano, ignoramos las áreas del suelo
	
	if datos_item == null:
		print("¡ERROR CRÍTICO: El objeto en el mundo no tiene un ItemData válido asignado!")
		return

	if body.is_in_group("Jugador"):
		jugador_en_rango = body
		print("¡Presiona E para recoger: ", datos_item.nombre, "!")
		if jugador_en_rango.has_method("mostrar_mensaje"):
			jugador_en_rango.mostrar_mensaje("Presiona E para recoger: %s" % datos_item.nombre, _clave_mensaje_recogida(), true)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("Jugador"):
		if body.has_method("ocultar_mensaje"):
			body.ocultar_mensaje(_clave_mensaje_recogida())
		jugador_en_rango = null

func _unhandled_input(event: InputEvent) -> void:
	# Si está equipado en la mano, el input de recoger (E) no debe hacer nada aquí
	if esta_equipado:
		return
	if jugador_en_rango == null or is_queued_for_deletion():
		return
	if not jugador_en_rango.controles_juego_habilitados():
		return

	if jugador_en_rango and event.is_action_pressed("ui_accionar"):
		if datos_item != null and jugador_en_rango.has_method("agregar_item"):
			var exito = jugador_en_rango.agregar_item(datos_item)
			if exito:
				if jugador_en_rango.has_method("ocultar_mensaje"):
					jugador_en_rango.ocultar_mensaje(_clave_mensaje_recogida())
				get_viewport().set_input_as_handled()
				queue_free()


func _clave_mensaje_recogida() -> StringName:
	return StringName("recoger_%s" % get_instance_id())

# Las categorías de objetos sobrescriben este método con su acción concreta.
func ejecutar_accion() -> void:
	print("El objeto no tiene una acción de uso: ", datos_item.nombre if datos_item else "Objeto")


func mostrar_numero_danio(dano_confirmado: float) -> void:
	if dano_confirmado > 0.0 and is_instance_valid(portador) and portador.has_method("mostrar_numero_danio"):
		portador.mostrar_numero_danio(dano_confirmado)
