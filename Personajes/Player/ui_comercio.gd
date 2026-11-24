extends Control

var jugador: CharacterBody3D
var comerciante: Comerciante
var _solicitud: int = 0
var titulo: Label
var estado: Label
var aviso: Label
var lista: VBoxContainer
var _botones: Array[Button] = []
var _espera: Timer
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
		margen.add_theme_constant_override("margin_" + lado, 24)
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 12)
	margen.add_child(panel)
	titulo = Label.new()
	titulo.add_theme_font_size_override("font_size", 26)
	panel.add_child(titulo)
	estado = Label.new()
	estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(estado)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 10)
	scroll.add_child(lista)
	aviso = Label.new()
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.custom_minimum_size.y = 44
	panel.add_child(aviso)
	var cerrar := Button.new()
	cerrar.text = "Cerrar — Escape"
	cerrar.custom_minimum_size.y = 44
	cerrar.pressed.connect(func(): jugador.cerrar_interfaz())
	panel.add_child(cerrar)
	_espera = Timer.new()
	_espera.one_shot = true
	_espera.wait_time = 0.32
	_espera.timeout.connect(actualizar)
	add_child(_espera)
	_alcance = Timer.new()
	_alcance.wait_time = 0.2
	_alcance.timeout.connect(_validar_alcance)
	add_child(_alcance)
	visibility_changed.connect(func():
		if visible:
			_alcance.start()
		else:
			_alcance.stop()
			comerciante = null
	)
	hide()


func configurar(portador: CharacterBody3D, puesto: Comerciante) -> void:
	jugador = portador
	comerciante = puesto
	aviso.text = "Existencias ilimitadas en este puesto. Una unidad por casilla. La munición utiliza tus reservas sin peso."
	if puesto.catalogo.compras.is_empty():
		aviso.text = "Elige cuántas barras quieres vender."
	actualizar()


func _validar_alcance() -> void:
	if visible and is_instance_valid(jugador) and (not is_instance_valid(comerciante) or not comerciante.esta_al_alcance(jugador)):
		jugador.cerrar_interfaz()


func actualizar() -> void:
	if not is_instance_valid(comerciante):
		return
	titulo.text = comerciante.catalogo.titulo
	estado.text = "Saldo: $%d   |   Carga: %s / %s kg" % [jugador.dinero, Inventario.formatear_peso(jugador.inventario.peso_total), Inventario.formatear_peso(jugador.inventario.capacidad_peso)]
	for hijo in lista.get_children():
		lista.remove_child(hijo)
		hijo.queue_free()
	_botones.clear()
	for oferta in comerciante.catalogo.compras:
		var detalle := "%s — $%d" % [oferta.nombre(), oferta.precio()]
		if oferta.es_municion():
			detalle += "\n%d cartuchos · Reserva %d / %d" % [oferta.cantidad_municion, jugador.municion.obtener(oferta.categoria_municion), jugador.municion.maximo(oferta.categoria_municion)]
		elif oferta.item != null:
			detalle += "\n%s kg · %s" % [Inventario.formatear_peso(oferta.item.peso), oferta.item.descripcion]
		_agregar_fila(detalle, "Comprar 1", oferta.id, false)
	for recurso in comerciante.catalogo.ventas:
		var cantidad: int = jugador.comercio.cantidad_recurso(recurso.id_item)
		_agregar_fila("%s — $%d por unidad\nEn tu mochila: %d" % [recurso.nombre, comerciante.catalogo.precio_venta(recurso), cantidad], "Vender", recurso.id_item, true, cantidad)
	for boton in _botones:
		boton.disabled = not _espera.is_stopped() or boton.get_meta("sin_recursos", false)


func _agregar_fila(texto: String, accion: String, id: StringName, venta: bool, disponibles: int = 1) -> void:
	if venta and id == &"oro" and comerciante.catalogo.compras.is_empty():
		for todas in [false, true]:
			var unidades := disponibles if todas else 1
			var vender := Button.new()
			vender.text = ("%s · $%d" % ["Vender todas (%d)" % disponibles if todas else "Vender una", unidades * comerciante.catalogo.precio_venta(comerciante.catalogo.recurso_vendible(id))])
			vender.set_meta("sin_recursos", disponibles == 0)
			lista.add_child(vender)
			_botones.append(vender)
			vender.pressed.connect(_operar.bind(id, unidades, true))
		return
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	lista.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(etiqueta)
	var cantidad := SpinBox.new()
	if venta:
		cantidad.min_value = 1
		cantidad.max_value = maxi(disponibles, 1)
		cantidad.value = 1
		cantidad.custom_minimum_size.x = 76
		fila.add_child(cantidad)
	else:
		cantidad.free()
		cantidad = null
	var boton := Button.new()
	boton.text = accion
	boton.custom_minimum_size = Vector2(104, 52)
	boton.set_meta("sin_recursos", venta and disponibles == 0)
	fila.add_child(boton)
	_botones.append(boton)
	boton.pressed.connect(func(): _operar(id, int(cantidad.value) if venta else 1, venta))


func _operar(id: StringName, cantidad: int, venta: bool) -> void:
	if not visible or not _espera.is_stopped():
		return
	_solicitud += 1
	var error: String = jugador.comercio.operar(comerciante, id, cantidad, venta, _solicitud)
	aviso.text = error if not error.is_empty() else ("Venta completada." if venta else "Compra completada.")
	if error.is_empty():
		_espera.start()
	actualizar()
