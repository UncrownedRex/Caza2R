extends Control

const MAXIMO_MENSAJES: int = 10

@onready var barra_vida: ProgressBar = $Estadisticas/BarraVida
@onready var barra_stamina: ProgressBar = $Estadisticas/BarraStamina
@onready var barra_peso: ProgressBar = $Estadisticas/BarraPeso
@onready var texto_peso: Label = $Estadisticas/TextoPeso
@onready var estado_peso: Label = $Estadisticas/EstadoPeso
@onready var texto_vida: Label = $Estadisticas/TextoVida
@onready var texto_stamina: Label = $Estadisticas/TextoStamina
@onready var texto_dinero: Label = $Estadisticas/Dinero
@onready var panel_municion: Panel = $PanelMunicion
@onready var texto_municion: Label = $PanelMunicion/TextoMunicion
@onready var numeros_danio: Control = $NumerosDanio
@onready var mensajes: VBoxContainer = $Mensajes
@onready var barra_consumo: ProgressBar = $BarraConsumo
@onready var texto_accion: Label = $BarraConsumo/TextoAccion

var _mensajes_por_clave: Dictionary = {}
var _arma_mostrada: ArmaFuegoData
var _consumo_visible := false


func _process(_delta: float) -> void:
	if _consumo_visible:
		return
	if _arma_mostrada != null and _arma_mostrada.recarga_hasta_usec > ArmaFuegoData.RELOJ.ahora():
		texto_accion.text = "Recargando..."
		barra_consumo.value = clampf(1.0 - float(_arma_mostrada.recarga_hasta_usec - ArmaFuegoData.RELOJ.ahora()) / (_arma_mostrada.tiempo_recarga * 1000000.0), 0.0, 1.0)
		barra_consumo.show()
	else:
		barra_consumo.hide()


func actualizar_consumo(progreso: float) -> void:
	_consumo_visible = true
	texto_accion.text = "Consumiendo..."
	barra_consumo.value = clampf(progreso, 0.0, 1.0)
	barra_consumo.show()


func ocultar_consumo() -> void:
	_consumo_visible = false
	barra_consumo.hide()
	barra_consumo.value = 0.0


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


func actualizar_peso(actual: float, maximo: float) -> void:
	barra_peso.max_value = maximo
	barra_peso.value = actual
	texto_peso.text = "Peso: %s / %s kg" % [Inventario.formatear_peso(actual), Inventario.formatear_peso(maximo)]
	estado_peso.text = "Carga máxima: suelta objetos con I y Q." if actual >= maximo else "Carga pesada: velocidad reducida."
	estado_peso.visible = actual >= maximo * 0.8


func actualizar_municion(datos: ArmaFuegoData, reserva: int) -> void:
	_arma_mostrada = datos
	if not _consumo_visible:
		barra_consumo.hide()
	panel_municion.visible = datos != null
	if datos == null:
		return
	texto_municion.text = "Recargando... %d / %d | Reserva: %d" % [datos.municion_actual, datos.capacidad_cargador, reserva] if datos.esta_recargando() else "Balas: %d / %d | Reserva: %d" % [datos.municion_actual, datos.capacidad_cargador, reserva]


func mostrar_numero_danio(dano_confirmado: float) -> void:
	if dano_confirmado <= 0.0:
		return
	var etiqueta := Label.new()
	etiqueta.text = str(roundi(dano_confirmado))
	etiqueta.position = Vector2(0, mini(numeros_danio.get_child_count(), 3) * 24)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.add_theme_font_size_override("font_size", 24)
	etiqueta.add_theme_color_override("font_color", Color.WHITE)
	etiqueta.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.0))
	etiqueta.add_theme_constant_override("outline_size", 5)
	etiqueta.set_meta("dano", dano_confirmado)
	etiqueta.add_to_group(&"NumerosDanio")
	numeros_danio.add_child(etiqueta)
	var animacion := create_tween()
	animacion.tween_property(etiqueta, "position", etiqueta.position + Vector2(0, -18), 0.85)
	animacion.parallel().tween_property(etiqueta, "modulate:a", 0.0, 0.85)
	animacion.tween_callback(etiqueta.queue_free)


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
	if clave == &"zona_peligro":
		var fade := mensaje.create_tween()
		fade.tween_interval(3.0)
		fade.tween_property(mensaje, "modulate:a", 0.0, 1.0)
		fade.tween_callback(_eliminar_mensaje.bind(mensaje))
	elif not persistente:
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
	if mensaje.has_meta("clave_mensaje") and _mensajes_por_clave.get(mensaje.get_meta("clave_mensaje")) == mensaje:
		_mensajes_por_clave.erase(mensaje.get_meta("clave_mensaje") as StringName)
	if mensaje.get_parent() != null:
		mensaje.get_parent().remove_child(mensaje)
	mensaje.queue_free()
