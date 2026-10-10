extends Control

const MAXIMO_MENSAJES: int = 10

@onready var barra_vida: ProgressBar = $Estadisticas/BarraVida
@onready var barra_stamina: ProgressBar = $Estadisticas/BarraStamina
@onready var texto_vida: Label = $Estadisticas/TextoVida
@onready var texto_stamina: Label = $Estadisticas/TextoStamina
@onready var texto_dinero: Label = $Estadisticas/Dinero
@onready var mensajes: VBoxContainer = $Mensajes

var _mensajes_por_clave: Dictionary = {}


func vincular_estadisticas(estadisticas: EstadisticasVitales) -> void:
	estadisticas.vida_cambiada.connect(_actualizar_vida)
	estadisticas.stamina_cambiada.connect(_actualizar_stamina)
	_actualizar_vida(estadisticas.vida_actual, estadisticas.vida_maxima)
	_actualizar_stamina(estadisticas.stamina_actual, estadisticas.stamina_maxima)


func _actualizar_vida(actual: float, maxima: float) -> void:
	barra_vida.max_value = maxima
	barra_vida.value = actual
	texto_vida.text = "Vida: %.0f / %.0f" % [actual, maxima]


func _actualizar_stamina(actual: float, maxima: float) -> void:
	barra_stamina.max_value = maxima
	barra_stamina.value = actual
	texto_stamina.text = "Stamina: %.0f / %.0f" % [actual, maxima]


func actualizar_dinero(cantidad: int) -> void:
	texto_dinero.text = "Dinero: $%d" % cantidad


func mostrar_mensaje(texto: String, clave: StringName = &"", persistente: bool = false) -> void:
	if clave != &"" and _mensajes_por_clave.has(clave):
		var mensaje_existente := _mensajes_por_clave[clave] as Label
		if is_instance_valid(mensaje_existente):
			mensaje_existente.text = texto
			return
		_mensajes_por_clave.erase(clave)

	while mensajes.get_child_count() >= MAXIMO_MENSAJES:
		_eliminar_mensaje(mensajes.get_child(0) as Label)

	var mensaje := Label.new()
	mensaje.text = texto
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensaje.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mensaje.add_theme_color_override("font_shadow_color", Color.BLACK)
	mensaje.add_theme_constant_override("shadow_offset_x", 1)
	mensaje.add_theme_constant_override("shadow_offset_y", 1)
	mensajes.add_child(mensaje)

	if clave != &"":
		mensaje.set_meta("clave_mensaje", clave)
		_mensajes_por_clave[clave] = mensaje
	if not persistente:
		var temporizador := Timer.new()
		temporizador.wait_time = 4.0
		temporizador.one_shot = true
		mensaje.add_child(temporizador)
		temporizador.timeout.connect(_eliminar_mensaje.bind(mensaje))
		temporizador.start()


func ocultar_mensaje(clave: StringName) -> void:
	if _mensajes_por_clave.has(clave):
		_eliminar_mensaje(_mensajes_por_clave[clave] as Label)


func tiene_mensaje(texto: String) -> bool:
	for mensaje in mensajes.get_children():
		if mensaje is Label and mensaje.text == texto:
			return true
	return false


func limpiar_mensajes() -> void:
	for mensaje in mensajes.get_children():
		_eliminar_mensaje(mensaje as Label)


func _eliminar_mensaje(mensaje: Label) -> void:
	if not is_instance_valid(mensaje):
		return
	if mensaje.has_meta("clave_mensaje"):
		_mensajes_por_clave.erase(mensaje.get_meta("clave_mensaje") as StringName)
	if mensaje.get_parent() != null:
		mensaje.get_parent().remove_child(mensaje)
	mensaje.queue_free()
