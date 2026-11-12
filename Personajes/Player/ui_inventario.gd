extends Control

@onready var panel_jugador: VBoxContainer = $Margen/Scroll/Centro/Panel/Margen/Contenido/Columnas/Jugador
@onready var panel_cofre: VBoxContainer = $Margen/Scroll/Centro/Panel/Margen/Contenido/Columnas/Cofre
@onready var descripcion: Label = $Margen/Scroll/Centro/Panel/Margen/Contenido/Descripcion
@onready var peso: Label = $Margen/Scroll/Centro/Panel/Margen/Contenido/Peso

var jugador: CharacterBody3D
var mochila: MochilaMuerte
var seleccionado: int = -1
var casillas: Array[Button] = []
var casillas_cofre: Array[Button] = []


func _ready() -> void:
	_crear_casillas(panel_jugador, casillas, false)
	_crear_casillas(panel_cofre, casillas_cofre, true)
	visibility_changed.connect(_al_cambiar_visibilidad)
	$Aviso.timeout.connect(actualizar)
	$Margen/Scroll/Centro/Panel/Margen/Contenido/Cerrar.pressed.connect(func(): jugador.cerrar_interfaz())


func _crear_casillas(panel: VBoxContainer, lista: Array[Button], es_cofre: bool) -> void:
	lista.resize(23)
	for indice in range(23):
		var boton := Button.new()
		boton.name = "Casilla%d" % indice
		boton.custom_minimum_size = Vector2(64, 64)
		boton.focus_mode = Control.FOCUS_NONE
		var icono := TextureRect.new()
		icono.name = "Icono"
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boton.add_child(icono)
		icono.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icono.offset_left = 7
		icono.offset_top = 7
		icono.offset_right = -7
		icono.offset_bottom = -7
		if indice < 3:
			var numero := Label.new()
			numero.text = str(indice + 1)
			numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
			boton.add_child(numero)
			panel.get_node("BarraRapida").add_child(boton)
		else:
			panel.get_node("Mochila").add_child(boton)
		boton.pressed.connect(_pulsar_casilla.bind(indice, es_cofre))
		lista[indice] = boton


func configurar(portador: CharacterBody3D, cofre: MochilaMuerte = null) -> void:
	_desvincular_cofre()
	jugador = portador
	mochila = cofre
	seleccionado = -1
	if not jugador.inventario.contenido_cambiado.is_connected(actualizar):
		jugador.inventario.contenido_cambiado.connect(actualizar)
		jugador.inventario.slot_activo_cambiado.connect(_al_cambiar_slot)
	if is_instance_valid(mochila):
		mochila.inventario.contenido_cambiado.connect(actualizar)
	actualizar()


func _al_cambiar_slot(_indice: int) -> void:
	actualizar()


func mostrar_aviso(texto: String) -> void:
	descripcion.text = texto
	$Aviso.start()


func _al_cambiar_visibilidad() -> void:
	if not visible:
		seleccionado = -1
		_desvincular_cofre()


func _desvincular_cofre() -> void:
	if is_instance_valid(mochila) and mochila.inventario.contenido_cambiado.is_connected(actualizar):
		mochila.inventario.contenido_cambiado.disconnect(actualizar)
	mochila = null


func _physics_process(_delta: float) -> void:
	if visible and panel_cofre.visible and (not is_instance_valid(mochila) or not mochila.esta_al_alcance(jugador)):
		jugador.cerrar_interfaz()


func _pulsar_casilla(indice: int, es_cofre: bool) -> void:
	if not visible or jugador.esta_muerto:
		return
	if es_cofre:
		if is_instance_valid(mochila):
			mochila.recuperar(indice, jugador)
		return
	if seleccionado == indice:
		seleccionado = -1
	elif seleccionado >= 0:
		if not jugador.inventario.mover_item(seleccionado, indice):
			jugador.mostrar_mensaje("La barra rápida solo admite armas y objetos utilizables.")
		seleccionado = -1
	elif jugador.inventario.obtener_item(indice) != null:
		seleccionado = indice
	actualizar()


func tirar_bajo_cursor() -> void:
	if not visible:
		return
	var cursor := get_global_mouse_position()
	for indice in range(casillas.size()):
		if casillas[indice].get_global_rect().has_point(cursor):
			jugador.tirar_objeto(indice)
			seleccionado = -1
			actualizar()
			return


func actualizar() -> void:
	if not is_instance_valid(jugador):
		return
	_actualizar_casillas(casillas, jugador.inventario, false)
	panel_cofre.visible = is_instance_valid(mochila)
	if panel_cofre.visible:
		_actualizar_casillas(casillas_cofre, mochila.inventario, true)
	peso.text = "Peso: %s / %s kg" % [Inventario.formatear_peso(jugador.inventario.peso_total), Inventario.formatear_peso(jugador.inventario.capacidad_peso)]
	var item: ItemData = jugador.inventario.obtener_item(seleccionado)
	descripcion.text = "%s · %s kg — Elige la casilla de destino." % [item.nombre, str(item.peso)] if item != null else "Clic en un objeto y luego en otra casilla para moverlo."


func _actualizar_casillas(lista: Array[Button], inventario: Inventario, es_cofre: bool) -> void:
	for indice in range(lista.size()):
		var boton := lista[indice]
		var item := inventario.obtener_item(indice)
		(boton.get_node("Icono") as TextureRect).texture = item.icono if item != null else null
		boton.tooltip_text = "%s · %s kg" % [item.nombre, str(item.peso)] if item != null else "Casilla vacía"
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color(0.19, 0.25, 0.22) if item != null else Color(0.10, 0.13, 0.16)
		estilo.set_border_width_all(2)
		estilo.border_color = Color(0.38, 0.44, 0.48)
		if not es_cofre and indice == inventario.slot_activo:
			estilo.border_color = Color(0.82, 0.74, 0.4)
		if not es_cofre and indice == seleccionado:
			estilo.border_color = Color(0.4, 0.9, 1.0)
		boton.add_theme_stylebox_override("normal", estilo)
		var hover := estilo.duplicate() as StyleBoxFlat
		hover.bg_color = estilo.bg_color.lightened(0.2)
		boton.add_theme_stylebox_override("hover", hover)
