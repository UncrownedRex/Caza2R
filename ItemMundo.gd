class_name ItemMundo
extends RigidBody3D

@export var datos_item: ItemData

var jugador_en_rango: Node3D = null
var esta_equipado: bool = false # Bandera para saber si está en la mano o en el suelo

func _ready() -> void:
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

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("Jugador"):
		jugador_en_rango = null

func _unhandled_input(event: InputEvent) -> void:
	# Si está equipado en la mano, el input de recoger (E) no debe hacer nada aquí
	if esta_equipado:
		return

	if jugador_en_rango and event.is_action_pressed("ui_accionar"):
		if datos_item != null and jugador_en_rango.has_method("agregar_item"):
			var exito = jugador_en_rango.agregar_item(datos_item)
			if exito:
				queue_free()

# --- ACCIÓN EXCLUSIVA CUANDO ESTÁ EQUIPADO EN LA MANO ---
func ejecutar_accion() -> void:
	print("¡Bam! Usando la acción exclusiva de: ", datos_item.nombre if datos_item else "Objeto")
	
	# AQUÍ PROGRAMAS LO QUE HACE EL BATE:
	# 1. Reproducir una animación de golpe si tienes un AnimationPlayer en la escena del bate:
	# if has_node("AnimationPlayer"):
	#     $AnimationPlayer.play("golpe")
	
	# 2. Reproducir un sonido de impacto, etc.
