class_name CajaMunicion
extends StaticBody3D

@export var categoria: ArmaFuegoData.CategoriaMunicion = ArmaFuegoData.CategoriaMunicion.PISTOLA

var jugador_en_rango: Node3D = null


func _ready() -> void:
	$Area3D.body_entered.connect(_al_entrar)
	$Area3D.body_exited.connect(_al_salir)


func _al_entrar(cuerpo: Node3D) -> void:
	if cuerpo.is_in_group("Jugador"):
		jugador_en_rango = cuerpo
		cuerpo.mostrar_mensaje("Presiona E para rellenar munición de %s" % _nombre_categoria(), _clave_mensaje(), true)


func _al_salir(cuerpo: Node3D) -> void:
	if cuerpo == jugador_en_rango:
		cuerpo.ocultar_mensaje(_clave_mensaje())
		jugador_en_rango = null


func _unhandled_input(evento: InputEvent) -> void:
	if jugador_en_rango == null or not is_instance_valid(jugador_en_rango) or not jugador_en_rango.controles_juego_habilitados():
		return
	if evento.is_action_pressed("ui_accionar"):
		var agregadas: int = jugador_en_rango.municion.rellenar(categoria)
		jugador_en_rango.mostrar_mensaje("Munición de %s: +%d" % [_nombre_categoria(), agregadas])
		get_viewport().set_input_as_handled()


func _nombre_categoria() -> String:
	return ["tirador", "asalto", "escopeta", "pistola"][categoria]


func _clave_mensaje() -> StringName:
	return StringName("caja_municion_%s" % get_instance_id())
