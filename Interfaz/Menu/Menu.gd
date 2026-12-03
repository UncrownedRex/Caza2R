extends Control

const MARFIL := Color("#f4ead7")
const ORO := Color("#d2ad6d")
const VIAJE := "Al cargar, regresarás al pueblo con tus mochilas de muerte y su dinero. Los encuentros se renuevan y los objetos sueltos del campo desaparecen."
@export var es_pausa := false
@onready var sesion = get_node("/root/Sesion")
@onready var audio = get_node("/root/AudioMundo")
var jugador: CharacterBody3D
var pagina := ""
var fichas: Array = []
var continuar: Button
var panel: MarginContainer
var columna: VBoxContainer
var opciones: VBoxContainer
var titulo: Label
var logo: TextureRect
var aviso: Label
var ornamento: Control
var fuente := SystemFont.new()
var transicion: Tween
var al_regresar: Callable
var _confirmar_desde := 0
var _volumen_editado := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	fuente.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "DejaVu Serif", "serif"])
	var fondo := TextureRect.new()
	var degradado := Gradient.new()
	degradado.offsets = PackedFloat32Array([0, 0.31, 0.64, 1])
	degradado.colors = PackedColorArray([Color(0.033,0.047,0.052,0.96), Color(0.042,0.053,0.055,0.87), Color(0.03,0.045,0.046,0.15), Color(0.02,0.03,0.035,0.06)])
	var textura := GradientTexture2D.new()
	textura.gradient = degradado
	textura.fill_to = Vector2.RIGHT
	fondo.texture = textura
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel = MarginContainer.new()
	add_child(panel)
	panel.anchor_bottom = 1
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	columna = VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", 13)
	scroll.add_child(columna)
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 12)
	columna.add_child(cabecera)
	logo = TextureRect.new()
	logo.texture = preload("res://icon.svg")
	logo.custom_minimum_size = Vector2(64, 64)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.hide()
	cabecera.add_child(logo)
	titulo = _etiqueta("", 54)
	titulo.add_theme_font_override("font", fuente)
	cabecera.add_child(titulo)
	ornamento = Control.new()
	ornamento.custom_minimum_size.y = 20
	ornamento.draw.connect(_dibujar_ornamento)
	columna.add_child(ornamento)
	opciones = VBoxContainer.new()
	columna.add_child(opciones)
	opciones.add_theme_constant_override("separation", 5)
	aviso = _etiqueta("", 16)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(aviso)
	resized.connect(_ajustar)
	_ajustar()
	sesion.transicion_fallida.connect(_error_transicion)
	if es_pausa:
		visibility_changed.connect(func():
			if visible and is_inside_tree(): inicio()
		)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		audio.presentar_menu()
		inicio()
		_mensaje(sesion.aviso)
		sesion.aviso = ""

func _exit_tree() -> void:
	if _volumen_editado and is_instance_valid(audio):
		audio.guardar_preferencias()

func configurar_pausa(p: CharacterBody3D) -> void:
	jugador = p

func _ajustar() -> void:
	var escala := clampf(minf(size.x / 1280.0, size.y / 720.0), 0.78, 1.8)
	fuente.oversampling = maxf(1.0, escala)
	panel.scale = Vector2.ONE * escala
	panel.anchor_bottom = 0
	panel.size = Vector2(minf(size.x / escala, 595), size.y / escala)
	panel.add_theme_constant_override("margin_left", roundi(minf(size.x / escala * 0.06, 84)))
	panel.add_theme_constant_override("margin_right", 24)
	panel.add_theme_constant_override("margin_top", 18)
	panel.add_theme_constant_override("margin_bottom", 18)

func _dibujar_ornamento() -> void:
	var largo := minf(ornamento.size.x, 303.0)
	ornamento.draw_line(Vector2(1,7), Vector2(largo,7), Color(ORO,0.56), 1.0, true)
	for x in [6.0, largo]:
		ornamento.draw_colored_polygon(PackedVector2Array([Vector2(x-4,7),Vector2(x,3),Vector2(x+4,7),Vector2(x,11)]), ORO)

func _etiqueta(texto: String, tamano: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", MARFIL)
	return l

func _pagina(id: String, nombre: String) -> void:
	pagina = id
	for nodo in opciones.get_children():
		opciones.remove_child(nodo)
		nodo.queue_free()
	titulo.text = nombre
	logo.visible = id == "inicio" and not es_pausa
	titulo.add_theme_font_size_override("font_size", 72 if id == "inicio" and not es_pausa else 43)
	_mensaje("")
	if transicion != null:
		transicion.kill()
	opciones.modulate.a = 0.5
	transicion = create_tween()
	transicion.tween_property(opciones, "modulate:a", 1.0, 0.16)

func _mensaje(texto: String) -> void:
	aviso.text = texto
	aviso.visible = not texto.is_empty()

func _boton(texto: String, accion: Callable, disponible: bool = true, tarjeta: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.disabled = not disponible
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", fuente)
	b.add_theme_font_size_override("font_size", 18 if tarjeta else 22)
	b.add_theme_color_override("font_color", MARFIL)
	b.add_theme_color_override("font_hover_color", ORO)
	b.add_theme_color_override("font_focus_color", ORO)
	b.add_theme_color_override("font_disabled_color", Color("#aaaba4"))
	b.custom_minimum_size.y = 65 if tarjeta else 41
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08,0.09,0.08,0.65 if tarjeta else 0.0)
	normal.content_margin_left = 15
	normal.content_margin_right = 10
	normal.border_color = Color(ORO,0.38)
	normal.set_border_width_all(1 if tarjeta else 0)
	var resalte := normal.duplicate() as StyleBoxFlat
	resalte.border_width_left = 2
	resalte.border_color = ORO
	resalte.bg_color = Color(0.65,0.49,0.25,0.12)
	for estilo in ["normal", "disabled"]:
		b.add_theme_stylebox_override(estilo, normal)
	for estilo in ["hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(estilo, resalte)
	b.mouse_entered.connect(func():
		if not b.disabled:
			audio.sonido_interfaz()
			b.create_tween().tween_property(b, "self_modulate", Color(1,0.94,0.81), 0.12))
	b.mouse_exited.connect(func(): b.create_tween().tween_property(b, "self_modulate", Color.WHITE, 0.12))
	b.pressed.connect(func():
		if not sesion.ocupado and not b.disabled and b.is_inside_tree():
			audio.sonido_interfaz()
			accion.call())
	opciones.add_child(b)
	return b

func _leer_fichas() -> void:
	fichas = []
	for n in range(1,4):
		fichas.append(sesion.ficha_menu(n))

func inicio() -> void:
	_pagina("inicio", "Pausa" if es_pausa else ProjectSettings.get_setting("application/config/name"))
	if es_pausa:
		continuar = _boton("Continuar partida", _continuar)
		_boton("Guardar partida", preguntar_guardado)
	else:
		_leer_fichas()
		_boton("Nueva partida", ranuras.bind(true))
		var reciente: int = sesion.mas_reciente(fichas)
		continuar = _boton("Continuar", _seleccionar.bind(reciente, false), reciente > 0)
	_boton("Cargar partida", ranuras.bind(false))
	_boton("Configuración", configuracion)
	if es_pausa:
		_boton("Volver al menú principal", abandonar.bind(false))
	_boton("Salir del juego" if es_pausa else "Salir", abandonar.bind(true))

func _continuar() -> void:
	if jugador != null:
		jugador.cerrar_interfaz()

func preguntar_guardado() -> void:
	if not sesion.puede_guardar():
		_mensaje("Solamente puedes guardar tu partida dentro del pueblo o en tu casa.")
		return
	confirmar("Guardar partida", "Se actualizará la ranura %d. %s" % [sesion.ranura_actual, VIAJE], "Guardar", _guardar, inicio)

func _guardar() -> void:
	var error: String = sesion.guardar()
	inicio()
	_mensaje("Partida guardada en la ranura %d." % sesion.ranura_actual if error.is_empty() else error)

func ranuras(nueva: bool) -> void:
	_leer_fichas()
	_pagina("ranuras", "Nueva partida" if nueva else "Cargar partida")
	for i in fichas.size():
		var f: Dictionary = fichas[i]
		var respaldo := f.has("copia")
		var detalle: String = f.mensaje
		if f.estado == "válida" or respaldo:
			var d: Dictionary = f.copia if respaldo else f
			var fecha := Time.get_datetime_string_from_unix_time(int(d.fecha_ms / 1000), true).left(16)
			detalle = "Día %d   ·   %s UTC" % [d.dia, fecha]
		var estado: String = "Respaldo disponible" if respaldo else ("Guardada" if f.estado == "válida" else String(f.estado).capitalize())
		_boton("Ranura %d  ·  %s\n%s" % [i + 1, estado, detalle], _seleccionar.bind(i+1, nueva), (nueva and f.estado != "error") or respaldo or f.estado == "válida", true)
	_boton("Volver", inicio)

func _seleccionar(n: int, nueva: bool) -> void:
	if n < 1 or n > fichas.size():
		return
	var f: Dictionary = fichas[n-1]
	var volver := ranuras.bind(nueva)
	if nueva:
		var crear := func(): _transicion(sesion.nueva(n, f.sello))
		if f.estado == "vacía" and not f.has("copia"):
			crear.call()
		else:
			confirmar("Sobrescribir partida", "La ranura %d se reemplazará por una partida de Día 1." % n, "Sobrescribir", crear, volver)
	else:
		var respaldo := f.has("copia")
		var sello: String = f.copia.sello if respaldo else f.sello
		var detalle := "El archivo principal no es válido. Recuperar el respaldo puede perder el progreso más reciente. " if respaldo else ""
		if es_pausa and sesion.hay_cambios():
			detalle += "El progreso que no hayas guardado se perderá. "
		confirmar("Recuperar respaldo" if respaldo else "Cargar partida", detalle + VIAJE, "Recuperar" if respaldo else "Cargar", func(): _transicion(sesion.cargar(n, sello, respaldo)), volver)

func confirmar(nombre: String, detalle: String, aceptar: String, accion: Callable, volver: Callable) -> void:
	_pagina("confirmar", nombre)
	al_regresar = volver
	var l := _etiqueta(detalle, 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opciones.add_child(l)
	_confirmar_desde = Time.get_ticks_msec() + 250
	_boton(aceptar, func():
		if Time.get_ticks_msec() >= _confirmar_desde: accion.call())
	_boton("Cancelar", volver).grab_focus()

func configuracion() -> void:
	_pagina("configuracion", "Configuración")
	for par in [["Master","General"], ["Music","Música"], ["Ambient","Ambiente"], ["SFX","Efectos"]]:
		var fila := HBoxContainer.new()
		opciones.add_child(fila)
		var l := _etiqueta(par[1], 18)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(l)
		var numero := _etiqueta("%d %%" % roundi(audio.niveles[par[0]]*100.0), 16)
		fila.add_child(numero)
		var slider := HSlider.new()
		slider.step = 1
		slider.value = audio.niveles[par[0]] * 100.0
		slider.custom_minimum_size.y = 24
		opciones.add_child(slider)
		slider.value_changed.connect(func(valor: float):
			audio.nivel(par[0], valor / 100.0)
			numero.text = "%d %%" % roundi(valor)
			_volumen_editado = true)
	_boton("Volver", _cerrar_configuracion)

func _cerrar_configuracion() -> void:
	if _volumen_editado and audio.guardar_preferencias() != OK:
		_mensaje("No se pudieron guardar las preferencias de audio.")
		return
	_volumen_editado = false
	inicio()

func abandonar(salir: bool) -> void:
	if _volumen_editado:
		audio.guardar_preferencias()
	var accion := func():
		if salir: sesion.salir()
		else: _transicion(sesion.volver_menu())
	if es_pausa and sesion.hay_cambios():
		confirmar("Salir del juego" if salir else "Volver al menú", "El progreso que no hayas guardado se perderá. ¿Deseas continuar?", "Salir" if salir else "Volver al menú", accion, inicio)
	else:
		accion.call()

func solicitar_salida_por_ventana() -> void:
	# Durante la muerte, Escape no abre interfaces de juego, pero el cierre del SO sí necesita confirmación.
	show()
	sesion.pausar(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	confirmar("Salir del juego", "El progreso que no hayas guardado se perderá. ¿Deseas continuar?", "Salir", func(): sesion.salir(), func():
		hide()
		sesion.pausar(false)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)

func _transicion(error: String) -> void:
	if not error.is_empty():
		_error_transicion(error)
		return
	_pagina("transicion", "Cargando…")

func _error_transicion(error: String) -> void:
	inicio()
	_mensaje(error)

func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree() or evento.is_echo():
		return
	if evento is InputEventMouseButton and evento.double_click and evento.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if sesion.ocupado: return
		match pagina:
			"confirmar": al_regresar.call()
			"configuracion": _cerrar_configuracion()
			"inicio":
				if es_pausa: _continuar()
			_: inicio()
	elif (evento.is_action_pressed("ui_down") or evento.is_action_pressed("ui_up")) and get_viewport().gui_get_focus_owner() == null:
		for boton in opciones.get_children():
			if boton is Button and not boton.disabled:
				boton.grab_focus()
				get_viewport().set_input_as_handled()
				break
