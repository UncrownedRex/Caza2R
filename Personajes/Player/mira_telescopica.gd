extends Control

var jugador: CharacterBody3D
var arma: ArmaFuego
var _fov_original: float = 75.0
var _arma_visible: bool = true


func configurar(portador: CharacterBody3D) -> void:
	jugador = portador
	get_window().focus_exited.connect(cancelar)
	resized.connect(queue_redraw)


func establecer_apuntado(apuntar: bool) -> void:
	if not apuntar:
		cancelar()
		return
	if visible or not jugador.controles_juego_habilitados():
		return
	var equipada := jugador.objeto_equipado_actual as ArmaFuego
	if equipada == null or not equipada.datos_item is ArmaFuegoData:
		return
	var datos := equipada.datos_item as ArmaFuegoData
	if not datos.mira_telescopica:
		return
	arma = equipada
	_fov_original = jugador.camera_3d.fov
	_arma_visible = arma.visible
	jugador.camera_3d.fov = datos.fov_mira
	arma.hide()
	jugador.hud.get_node("Mira").hide()
	show()
	queue_redraw()


func cancelar() -> void:
	if not visible:
		return
	jugador.camera_3d.fov = _fov_original
	jugador.hud.get_node("Mira").show()
	if is_instance_valid(arma):
		arma.visible = _arma_visible
	arma = null
	hide()


func multiplicador_sensibilidad() -> float:
	if not visible:
		return 1.0
	return tan(deg_to_rad(jugador.camera_3d.fov * 0.5)) / tan(deg_to_rad(_fov_original * 0.5))


func _process(_delta: float) -> void:
	if visible and (not jugador.controles_juego_habilitados() or not is_instance_valid(arma) or arma != jugador.objeto_equipado_actual):
		cancelar()


func _draw() -> void:
	var centro := size * 0.5
	if is_instance_valid(arma):
		centro += size * (arma.datos_item as ArmaFuegoData).desplazamiento_mira
	var radio := minf(size.x, size.y) * 0.43
	# Franjas entre el borde del visor y el rectángulo de la pantalla.
	var pasos := 128
	for i in range(pasos):
		var a := TAU * float(i) / pasos
		var b := TAU * float(i + 1) / pasos
		var dir_a := Vector2(cos(a), sin(a))
		var dir_b := Vector2(cos(b), sin(b))
		var exterior := size.length()
		draw_colored_polygon(PackedVector2Array([centro + dir_a * radio, centro + dir_a * exterior, centro + dir_b * exterior, centro + dir_b * radio]), Color.BLACK)
	draw_arc(centro, radio, 0.0, TAU, 128, Color(0.2, 0.22, 0.2), 4.0, true)
	draw_line(centro - Vector2(radio, 0), centro + Vector2(radio, 0), Color.BLACK, 1.5, true)
	draw_line(centro - Vector2(0, radio), centro + Vector2(0, radio), Color.BLACK, 1.5, true)
	for i in range(-4, 5):
		if i == 0:
			continue
		var distancia := radio * float(i) / 6.0
		draw_line(centro + Vector2(distancia, -5), centro + Vector2(distancia, 5), Color.BLACK, 1.5, true)
		draw_line(centro + Vector2(-5, distancia), centro + Vector2(5, distancia), Color.BLACK, 1.5, true)
	draw_circle(centro, 2.0, Color(0.75, 0.08, 0.06))
