extends RefCounted

const RELOJ := preload("res://Partidas/RelojJuego.gd")
const CATALOGO := {
	"ak47": "res://Objetos/AK-47/item_ak47.tres", "bat": "res://Objetos/Bat/item_bat.tres",
	"katana": "res://Objetos/Katana/item_katana.tres", "pistola": "res://Objetos/Pistola/item_pistola.tres",
	"escopeta": "res://Objetos/Escopeta/item_escopeta.tres", "rifle": "res://Objetos/Rifle/item_rifle.tres",
	"pierna_pollo": "res://Objetos/Consumibles/item_pierna_pollo.tres", "oro": "res://Objetos/Recursos/item_oro.tres",
	"carne": "res://Objetos/Recursos/item_carne.tres", "piel": "res://Objetos/Recursos/item_piel.tres",
	"hueso": "res://Objetos/Recursos/item_hueso.tres"
}
const SUMINISTROS := ["inicio_bat", "inicio_katana", "inicio_pistola", "inicio_pierna", "inicio_ak47", "inicio_escopeta", "inicio_rifle"]
const MONEDAS := "DineroRecuperable"
const MOCHILAS := "MochilasRecuperables"

# Estos componentes sin árbol proporcionan las reglas vigentes del mismo juego.
var casillas_rapidas: int
var total_casillas: int
var capacidad_peso: float
var vida_maxima: float
var stamina_maxima: float
var reservas_maximas := {}

func _init() -> void:
	var inventario := Inventario.new()
	casillas_rapidas = inventario.cantidad_slots
	total_casillas = casillas_rapidas + inventario.cantidad_mochila
	capacidad_peso = inventario.capacidad_peso
	inventario.free()
	var vitales := EstadisticasVitales.new()
	vida_maxima = vitales.vida_maxima
	stamina_maxima = vitales.stamina_maxima
	vitales.free()
	var municion := MunicionJugador.new()
	for categoria in ArmaFuegoData.CategoriaMunicion:
		reservas_maximas[categoria] = municion.maximo(ArmaFuegoData.CategoriaMunicion[categoria])
	municion.free()

func inventario_a_datos(inv: Inventario) -> Array:
	var casillas := []
	var ahora := RELOJ.ahora()
	for item in inv.items:
		if item == null:
			casillas.append(null)
			continue
		var dato := {"id": String(item.id_item), "cantidad": 1, "contado": bool(item.get_meta(&"botin_contabilizado", false))}
		if item is ArmaFuegoData:
			item.actualizar_recarga()
			dato["cargador"] = item.municion_actual
			dato["apartados"] = item.cartuchos_recargando
			dato["recarga_us"] = maxi(0, item.recarga_hasta_usec - ahora)
			dato["cadencia_us"] = maxi(0, item.proximo_disparo_usec - ahora)
		casillas.append(dato)
	return casillas

func capturar(mundo: Node) -> Dictionary:
	var p = mundo.get_node("Player")
	var casa = mundo.get_node("Pueblo/CasaDelCazador")
	var datos := {
		"hora": mundo.get_node("SistemaDias").hora,
		"jornada": mundo.get_node("SistemaDias").estadisticas_actuales(),
		"vida": p.estadisticas.vida_actual, "stamina": p.estadisticas.stamina_actual,
		"agotado": p.carrera_agotada, "dinero": p.dinero, "activo": p.slot_activo,
		"reaparicion": "casa" if p.transform_inicial.is_equal_approx(casa.punto_reaparicion.global_transform) else "pueblo",
		"inventario": inventario_a_datos(p.inventario), "reservas": {},
		"suministros": [], "mochilas": [], "monedas": []
	}
	for categoria in ArmaFuegoData.CategoriaMunicion:
		datos.reservas[categoria] = p.municion.obtener(ArmaFuegoData.CategoriaMunicion[categoria])
	for objeto in mundo.get_tree().get_nodes_in_group("SuministroInicial"):
		if not objeto.is_queued_for_deletion():
			datos.suministros.append(String(objeto.suministro_id))
	datos.suministros.sort()
	for mochila in mundo.get_tree().get_nodes_in_group(MOCHILAS):
		if not mochila.is_queued_for_deletion():
			datos.mochilas.append({"pos": mochila.global_position, "casillas": inventario_a_datos(mochila.inventario), "activo": mochila.inventario.slot_activo})
	for moneda in mundo.get_tree().get_nodes_in_group(MONEDAS):
		if moneda.puede_recogerse():
			datos.monedas.append({"pos": moneda.global_position, "importe": moneda.cantidad})
	return datos

func _entero(valor: Variant, minimo: int = 0, maximo: int = 9223372036854775807) -> bool:
	return valor is int and valor >= minimo and valor <= maximo

func _real(valor: Variant, maximo: float) -> bool:
	return valor is float and is_finite(valor) and valor >= 0 and valor <= maximo

func _posicion(valor: Variant) -> bool:
	return valor is Vector3 and valor.is_finite() and valor.abs().length() < 1000000.0

func _inventario_valido(casillas: Variant, catalogo: Dictionary) -> bool:
	if not casillas is Array or casillas.size() != total_casillas:
		return false
	var peso := 0.0
	for i in casillas.size():
		var dato: Variant = casillas[i]
		if dato == null:
			continue
		if not dato is Dictionary or not dato.get("id") is String or not CATALOGO.has(dato.id) or not _entero(dato.get("cantidad"), 1, 1) or not dato.get("contado") is bool:
			return false
		if not catalogo.has(dato.id):
			catalogo[dato.id] = load(CATALOGO[dato.id])
		var item := catalogo[dato.id] as ItemData
		if item == null or item.id_item != dato.id or (i < casillas_rapidas and not item.admite_barra_rapida()):
			return false
		peso += item.peso
		if item is ArmaFuegoData:
			if not _entero(dato.get("cargador"), 0, item.capacidad_cargador) or not _entero(dato.get("apartados"), 0, item.capacidad_cargador - dato.cargador):
				return false
			if not _entero(dato.get("recarga_us"), 0, ceili(item.tiempo_recarga * 1000000)) or not _entero(dato.get("cadencia_us"), 0, ceili(item.tiempo_entre_disparos * 1000000)):
				return false
			if (dato.recarga_us > 0) != (dato.apartados > 0):
				return false
	return peso <= capacidad_peso

func validar(datos: Dictionary, ranura: int) -> String:
	if not _entero(datos.get("ranura"), ranura, ranura) or not _entero(datos.get("fecha_ms"), 1, 253402300799999):
		return "Metadatos de la ranura inválidos."
	var e: Variant = datos.get("estado")
	if not e is Dictionary or not _entero(e.get("dinero")) or not _real(e.get("vida"), vida_maxima) or e.vida <= 0 or not _real(e.get("stamina"), stamina_maxima):
		return "Estado del jugador inválido."
	if not e.get("agotado") is bool or not e.get("reaparicion") in ["pueblo", "casa"] or not _entero(e.get("activo"), 0, casillas_rapidas - 1):
		return "Equipamiento o punto de retorno inválido."
	var hora: Variant = e.get("hora", 0.0)
	if typeof(hora) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(hora)) or hora < 0:
		return "Hora del mundo inválida."
	var j: Variant = e.get("jornada")
	if not j is Dictionary or not _entero(j.get("dia"), 1, 9223372036854775806) or not j.get("botin") is Dictionary:
		return "Progreso diario inválido."
	for campo in ["bajas", "ingresos", "gastos", "recuperado"]:
		if not _entero(j.get(campo)):
			return "Contador diario inválido."
	for id in j.botin:
		if not id in [&"oro", &"carne", &"piel", &"hueso"] or not _entero(j.botin[id], 1):
			return "Botín diario desconocido."
	if not e.get("reservas") is Dictionary or e.reservas.size() != ArmaFuegoData.CategoriaMunicion.size():
		return "Reservas incompletas."
	for categoria in ArmaFuegoData.CategoriaMunicion:
		if not _entero(e.reservas.get(categoria), 0, reservas_maximas[categoria]):
			return "Reserva de munición inválida."
	var catalogo := {}
	if not _inventario_valido(e.get("inventario"), catalogo):
		return "Casillas, peso o munición del inventario inválidos."
	if not e.get("suministros") is Array or not e.get("mochilas") is Array or not e.get("monedas") is Array:
		return "Faltan las pertenencias del mundo."
	var vistos := {}
	for id in e.suministros:
		if not id in SUMINISTROS or vistos.has(id):
			return "Suministro inicial desconocido o duplicado."
		vistos[id] = true
	for m in e.mochilas:
		if not m is Dictionary or not _posicion(m.get("pos")) or not _entero(m.get("activo"), 0, casillas_rapidas - 1) or not _inventario_valido(m.get("casillas"), catalogo):
			return "Mochila recuperable inválida."
	for moneda in e.monedas:
		if not moneda is Dictionary or not _posicion(moneda.get("pos")) or not _entero(moneda.get("importe"), 1):
			return "Dinero recuperable inválido."
	return ""

func _reconstruir(casillas: Array) -> Array[ItemData]:
	var items: Array[ItemData] = []
	var ahora := RELOJ.ahora()
	for dato in casillas:
		if dato == null:
			items.append(null)
			continue
		var item := (load(CATALOGO[dato.id]) as ItemData).duplicate(true) as ItemData
		item.set_meta(&"botin_contabilizado", dato.contado)
		if item is ArmaFuegoData:
			item.municion_actual = dato.cargador
			item.cartuchos_recargando = dato.apartados
			item.recarga_hasta_usec = ahora + dato.recarga_us if dato.recarga_us > 0 else 0
			item.proximo_disparo_usec = ahora + dato.cadencia_us if dato.cadencia_us > 0 else 0
		items.append(item)
	return items

# Solo se aplica una instantánea validada a una escena de juego recién inicializada.
func aplicar(mundo: Node, e: Dictionary) -> void:
	var p = mundo.get_node("Player")
	for objeto in mundo.get_tree().get_nodes_in_group("SuministroInicial"):
		if not String(objeto.suministro_id) in e.suministros:
			objeto.queue_free()
	for m in e.mochilas:
		var mochila: MochilaMuerte = p.ESCENA_MOCHILA.instantiate()
		mundo.add_child(mochila)
		mochila.global_position = m.pos
		mochila.inventario.restaurar_casillas(_reconstruir(m.casillas), m.activo)
	for moneda in e.monedas:
		var cuerpo := GeneradorObjetos.crear(CatalogoRecursos.escena(CatalogoRecursos.Tipo.DINERO), mundo, moneda.pos) as RecursoMundo
		cuerpo.cantidad = moneda.importe
	p.dinero = e.dinero
	p.carrera_agotada = e.agotado
	p.estadisticas.restaurar_partida(e.vida, e.stamina)
	for categoria in ArmaFuegoData.CategoriaMunicion:
		p.municion.agregar(ArmaFuegoData.CategoriaMunicion[categoria], e.reservas[categoria])
	p.inventario.restaurar_casillas(_reconstruir(e.inventario), e.activo)
	if e.reaparicion == "casa":
		p.transform_inicial = mundo.get_node("Pueblo/CasaDelCazador").punto_reaparicion.global_transform
	p.global_transform = p.transform_inicial
	p.ultima_posicion_suelo = p.global_position
	p._sincronizar_soporte_camara()
	mundo.get_node("SistemaDias").hora = float(e.get("hora", 0.0))
	mundo.get_node("SistemaDias").restaurar_jornada(e.jornada)
	mundo.get_node("SpawnCriaturas").renovar_encuentros(e.jornada.dia)
