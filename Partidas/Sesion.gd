extends Node

signal transicion_fallida(mensaje: String)
const MENU := "res://Interfaz/Menu/MenuPrincipal.tscn"
const MUNDO := "res://Mapa/main.tscn"
const RELOJ := preload("res://Partidas/RelojJuego.gd")
const ARCHIVO := preload("res://Partidas/ArchivoRanuras.cs")
var archivo = ARCHIVO.new()
var modelo := preload("res://Partidas/EstadoPartida.gd").new()
var ranura_actual := 0
var aviso := ""
var _sello_actual := ""
var _guardado := {}
var _destino := ""
var _operacion := {}
var _saliendo := false
var ocupado: bool:
	get: return _saliendo or not _destino.is_empty()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	get_tree().auto_accept_quit = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and not ocupado:
		var p = get_tree().get_first_node_in_group("Jugador")
		if p == null:
			salir()
		else:
			if p.esta_muerto:
				# La secuencia de muerte ya transfirió las pertenencias.
				p.menu_juego.solicitar_salida_por_ventana()
			else:
				p.abrir_interfaz(p.menu_juego)
				p.menu_juego.abandonar(true)

func salir(codigo: int = 0) -> void:
	if _saliendo:
		return
	_saliendo = true
	var arbol := get_tree()
	var sonido = get_node("/root/AudioMundo")
	var p = arbol.get_first_node_in_group("Jugador")
	if p != null and p.objeto_equipado_actual is ArmaFuego:
		p.objeto_equipado_actual.detener_audio_recarga()
	pausar(true)
	sonido.preparar_cierre()
	# El mezclador retira reproducciones Ogg detenidas en sus siguientes bloques.
	var bloque := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	# Con FPS fijos el árbol puede avanzar varios fotogramas entre dos mezclas reales.
	var espera := clampf(AudioServer.get_output_latency() + 4.0 * bloque, 0.04, 1.0)
	var fin := Time.get_ticks_usec() + ceili(espera * 1000000)
	while Time.get_ticks_usec() < fin:
		await arbol.process_frame
	arbol.quit(codigo)

func pausar(valor: bool) -> void:
	if valor:
		RELOJ.pausar()
	else:
		RELOJ.continuar()
	if get_tree().paused != valor:
		get_tree().paused = valor
		get_node("/root/AudioMundo").atenuar_pausa(valor)

func inspeccionar(ranura: int) -> Dictionary:
	var principal: Dictionary = archivo.Inspeccionar(ranura, false, modelo.validar)
	if principal.estado != "válida":
		var copia: Dictionary = archivo.Inspeccionar(ranura, true, modelo.validar)
		if copia.estado == "válida":
			principal["copia"] = copia
	return principal

func ficha_menu(ranura: int) -> Dictionary:
	var ficha := inspeccionar(ranura)
	var lectura: Dictionary = ficha.get("copia", ficha)
	if lectura.estado == "válida":
		lectura["fecha_ms"] = lectura.datos.fecha_ms
		lectura["dia"] = lectura.datos.estado.jornada.dia
		lectura.erase("datos")
	return ficha

func mas_reciente(fichas: Array) -> int:
	var fecha := -1
	var elegida := 0
	for i in fichas.size():
		var ficha: Dictionary = fichas[i]
		if ficha.estado == "válida" and ficha.fecha_ms > fecha:
			elegida = i + 1
			fecha = ficha.fecha_ms
	return elegida

func _envolver(estado: Dictionary, ranura: int) -> Dictionary:
	return {"ranura": ranura, "fecha_ms": roundi(Time.get_unix_time_from_system() * 1000), "estado": estado}

func puede_guardar() -> bool:
	var p = get_tree().get_first_node_in_group("Jugador")
	return is_instance_valid(p) and not p.esta_muerto and ZonaSegura.protegida(get_tree(), p.global_position)

func _escribir_actual(sello: String) -> String:
	if not puede_guardar():
		return "Solamente puedes guardar tu partida dentro del pueblo o en tu casa."
	if not ranura_actual in [1, 2, 3]:
		return "Elige una ranura desde Nueva partida."
	var estado := modelo.capturar(get_tree().current_scene)
	var error: String = archivo.Escribir(ranura_actual, _envolver(estado, ranura_actual), sello, modelo.validar)
	if error.is_empty():
		_guardado = estado
		_sello_actual = archivo.UltimoSello
	return error

func guardar() -> String:
	return _escribir_actual(_sello_actual)

func hay_cambios() -> bool:
	var mundo := get_tree().current_scene
	return mundo != null and mundo.has_node("SistemaDias") and (_guardado.is_empty() or modelo.capturar(mundo) != _guardado)

func nueva(ranura: int, sello: String) -> String:
	var ficha := inspeccionar(ranura)
	if ficha.sello != sello or ficha.estado == "error" or not ranura in [1, 2, 3]:
		return "No se puede crear la partida. Revisa la ranura."
	return _cambiar(MUNDO, {"ranura": ranura, "sello": sello})

func cargar(ranura: int, sello: String, respaldo: bool = false) -> String:
	if ocupado:
		return "Ya hay una transición en curso."
	var ficha := inspeccionar(ranura)
	var lectura: Dictionary = ficha.get("copia", {}) if respaldo else ficha
	if lectura.get("estado") != "válida" or lectura.sello != sello:
		return "La partida cambió o no se puede leer. Revisa la ranura."
	var sello_destino: String = ficha.sello
	if respaldo:
		var error: String = archivo.Escribir(ranura, lectura.datos, ficha.sello, modelo.validar)
		if not error.is_empty():
			return error
		sello_destino = archivo.UltimoSello
	return _cambiar(MUNDO, {"ranura": ranura, "sello": sello_destino, "estado": lectura.datos.estado})

func volver_menu() -> String:
	return _cambiar(MENU, {})

func _cambiar(destino: String, operacion: Dictionary) -> String:
	if ocupado:
		return "Ya hay una transición en curso."
	if ResourceLoader.load_threaded_request(destino, "PackedScene") != OK:
		return "No se pudo preparar la escena."
	_destino = destino
	_operacion = operacion
	set_process(true)
	return ""

func _process(_delta: float) -> void:
	var estado := ResourceLoader.load_threaded_get_status(_destino)
	if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	set_process(false)
	if estado == ResourceLoader.THREAD_LOAD_LOADED:
		var escena := ResourceLoader.load_threaded_get(_destino) as PackedScene
		if escena != null and get_tree().change_scene_to_packed(escena) == OK:
			get_tree().scene_changed.connect(_al_instalar, CONNECT_ONE_SHOT)
			return
	_destino = ""
	_operacion = {}
	transicion_fallida.emit("No se pudo abrir la escena. Puedes volver a intentarlo.")

func _al_instalar() -> void:
	var destino := _destino
	_destino = ""
	pausar(false)
	ranura_actual = int(_operacion.get("ranura", 0))
	_sello_actual = _operacion.get("sello", "")
	_guardado = {}
	if destino == MUNDO:
		if _operacion.has("estado"):
			_guardado = _operacion.estado
			modelo.aplicar(get_tree().current_scene, _guardado)
		else:
			var error := _escribir_actual(_sello_actual)
			if not error.is_empty():
				aviso = error
				volver_menu()
				return
			var jugador = get_tree().get_first_node_in_group("Jugador")
			jugador.mostrar_mensaje("E — Recoge un arma y sal a cazar.", &"objetivo_inicial")
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_operacion = {}
