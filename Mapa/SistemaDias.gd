class_name SistemaDias
extends Node

signal dia_cambiado(dia: int)
signal dia_cerrado(resumen: Dictionary)

@export_range(1, 3600) var amanecer: float = 60
@export_range(1, 3600) var luz_dia: float = 300
@export_range(1, 3600) var atardecer: float = 60
@export_range(1, 3600) var noche: float = 300
@onready var sol: DirectionalLight3D = get_node("../Mapa/DirectionalLight3D")
@onready var ambiente: Environment = get_node("../Mapa/Ambiente").environment
var hora: float = 0
var dia_actual: int = 1
var ultimo_resumen: Dictionary = {}
var _bajas: int = 0
var _botin: Dictionary[StringName, int] = {}
var _ingresos: int = 0
var _gastos: int = 0
var _recuperado: int = 0
var _cerrando: bool = false


func _ready() -> void:
	add_to_group("SistemaDias")
	var jugador := get_tree().get_first_node_in_group("Jugador")
	jugador.comercio.transaccion_completada.connect(_al_comerciar)
	var etiqueta := Label.new()
	etiqueta.name = "DiaActual"
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.position = Vector2(24, 18)
	etiqueta.text = "Día 1"
	jugador.hud.add_child(etiqueta)
	dia_cambiado.connect(func(dia: int): etiqueta.text = "Día %d" % dia)


func restaurar_jornada(jornada: Dictionary) -> void:
	dia_actual = jornada.dia
	_bajas = jornada.bajas
	_botin.assign(jornada.botin)
	_ingresos = jornada.ingresos
	_gastos = jornada.gastos
	_recuperado = jornada.recuperado
	ultimo_resumen.clear()
	dia_cambiado.emit(dia_actual)


func registrar_baja() -> void:
	_bajas += 1


func registrar_botin(id: StringName) -> void:
	_botin[id] = _botin.get(id, 0) + 1


func registrar_recuperacion(importe: int) -> void:
	# Devolver dinero perdido no constituye ingreso nuevo ni recompensa.
	_recuperado += maxi(importe, 0)


func _al_comerciar(venta: bool, importe: int) -> void:
	if venta:
		_ingresos += maxi(importe, 0)
	else:
		_gastos += maxi(importe, 0)


func estadisticas_actuales() -> Dictionary:
	return {"dia": dia_actual, "bajas": _bajas, "botin": _botin.duplicate(), "ingresos": _ingresos, "gastos": _gastos, "recuperado": _recuperado}


func descansar(jugador: Node3D, casa: Node3D, dia_esperado: int) -> Dictionary:
	if _cerrando or dia_esperado != dia_actual or not is_instance_valid(casa) or not casa.is_in_group("CasaFuncional"):
		return {}
	if jugador.esta_muerto or jugador.interfaz_activa != jugador.ui_casa or jugador.ui_casa.casa != casa or jugador.ui_casa.resumen_visible or not casa.esta_al_alcance(jugador):
		return {}
	_cerrando = true
	ultimo_resumen = estadisticas_actuales()
	hora = 0
	dia_actual += 1
	ultimo_resumen["nuevo_dia"] = dia_actual
	_bajas = 0
	_botin.clear()
	_ingresos = 0
	_gastos = 0
	_recuperado = 0
	get_parent().get_node("SpawnCriaturas").renovar_encuentros(dia_actual)
	# Los receptores reciben copias; no pueden alterar el historial ni el día.
	dia_cerrado.emit(ultimo_resumen.duplicate(true))
	dia_cambiado.emit(dia_actual)
	_cerrando = false
	return ultimo_resumen.duplicate(true)

func _process(delta: float) -> void:
	var total := amanecer + luz_dia + atardecer + noche
	hora = fposmod(hora + delta, total)
	var claridad := smoothstep(0, amanecer, hora) * (1.0 - smoothstep(amanecer + luz_dia, total - noche, hora))
	var calidez := sin(PI * claridad)
	var cielo := Color("#283854").lerp(Color("#83b9dc"), claridad)
	var horizonte := cielo.lightened(0.16).lerp(Color("#e6ae86"), calidez)
	var material := ambiente.sky.sky_material as ProceduralSkyMaterial
	material.sky_top_color = cielo
	material.sky_horizon_color = horizonte
	material.ground_horizon_color = horizonte
	var fase := TAU * hora / total
	sol.rotation = Vector3(-0.22 - 0.85 * pow(sin(fase), 2), fase, 0)
	sol.position = sol.basis.z * 200.0
	sol.shadow_opacity = lerpf(0.45, 0.85, claridad)
	sol.light_energy = lerpf(0.18, 1.15, claridad)
	sol.light_color = Color("#abbfe8").lerp(Color("#fff4da"), claridad).lerp(Color("#ffbb81"), calidez)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = cielo.lightened(0.2)
	ambiente.ambient_light_energy = lerpf(0.38, 1.1, claridad)
	ambiente.fog_enabled = true
	ambiente.fog_density = lerpf(0.003, 0.0014, claridad)
	ambiente.fog_light_color = horizonte
