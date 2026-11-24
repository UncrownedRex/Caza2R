extends Control

var jugador: CharacterBody3D
var casa: Node3D
var resumen_visible: bool = false
var texto: Label
var dormir: Button
var _dia_esperado: int = 0
var _alcance: Timer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.035, 0.045, 0.06, 1.0)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margen := MarginContainer.new()
	add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 32)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 20)
	margen.add_child(columna)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(scroll)
	texto = Label.new()
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(texto)
	dormir = Button.new()
	dormir.text = "Dormir y finalizar el día"
	dormir.custom_minimum_size.y = 48
	dormir.pressed.connect(descansar)
	columna.add_child(dormir)
	var guardar := Button.new()
	guardar.text = "Guardar partida…"
	guardar.custom_minimum_size.y = 42
	guardar.pressed.connect(func():
		if is_instance_valid(jugador) and is_instance_valid(casa) and casa.esta_al_alcance(jugador):
			jugador.abrir_interfaz(jugador.menu_juego)
			jugador.menu_juego.preguntar_guardado())
	columna.add_child(guardar)
	var boton := Button.new()
	boton.text = "Continuar — Escape"
	boton.custom_minimum_size.y = 48
	boton.pressed.connect(func(): get_parent().get_parent().cerrar_interfaz())
	columna.add_child(boton)
	_alcance = Timer.new()
	_alcance.wait_time = 0.25
	_alcance.timeout.connect(func():
		if is_instance_valid(jugador) and (not is_instance_valid(casa) or not casa.esta_al_alcance(jugador)):
			jugador.cerrar_interfaz()
	)
	add_child(_alcance)
	visibility_changed.connect(func():
		if visible:
			_alcance.start()
		else:
			_alcance.stop()
			casa = null
	)
	hide()


func configurar(portador: CharacterBody3D, refugio: Node3D) -> void:
	jugador = portador
	casa = refugio
	resumen_visible = false
	var dias := get_tree().get_first_node_in_group("SistemaDias")
	_dia_esperado = dias.dia_actual if dias != null else 0
	dormir.visible = dias != null
	dormir.disabled = false
	texto.text = "CASA DEL CAZADOR\n\nDía %d\n\nPunto de reaparición establecido en esta entrada.\n\nDormir finaliza el día y prepara nuevos encuentros. Tus pertenencias, saldo y reservas se conservan.\n\nLa regeneración de vida continúa como de costumbre. Para guardar en esta casa, cierra este panel y abre el menú con Escape." % _dia_esperado


func descansar() -> void:
	if resumen_visible or not is_instance_valid(jugador):
		return
	dormir.disabled = true
	var dias := get_tree().get_first_node_in_group("SistemaDias")
	if dias == null:
		return
	var resumen: Dictionary = dias.descansar(jugador, casa, _dia_esperado)
	if resumen.is_empty():
		dormir.disabled = false
		return
	resumen_visible = true
	dormir.hide()
	var recursos: Array[String] = []
	var ids: Array = resumen.botin.keys()
	ids.sort()
	for id in ids:
		recursos.append("%s × %d" % [String(id).capitalize(), resumen.botin[id]])
	texto.text = "RESUMEN DEL DÍA %d\n\nCriaturas eliminadas: %d\n\nBotín obtenido: %s\n\nDinero ganado: $%d\nDinero gastado: $%d\nDinero recuperado: $%d\n\nComienza el Día %d\n\nLos encuentros se renuevan gradualmente. Las mochilas y el botín siguen disponibles." % [resumen.dia, resumen.bajas, ", ".join(recursos) if not recursos.is_empty() else "Ninguno", resumen.ingresos, resumen.gastos, resumen.recuperado, resumen.nuevo_dia]
