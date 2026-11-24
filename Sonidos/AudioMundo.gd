extends Node

signal efecto_reproducido(id: StringName)
signal musica_cambiada(ruta: String)

const BOSQUE := "res://Sonidos/AmbienteBosque.ogg"
const CASTILLO := "res://Sonidos/MusicaCastillo.ogg"
const ALERTA := "res://Sonidos/MusicaAlerta.ogg"
const PISTAS: Array[String] = [
	"res://Sonidos/MusicaAmbiental1.ogg", "res://Sonidos/MusicaAmbiental2.ogg",
	"res://Sonidos/MusicaAmbiental3.ogg", "res://Sonidos/MusicaAmbiental4.ogg",
	"res://Sonidos/MusicaAmbiental5.ogg",
]
const EFECTOS := {
	&"paso": "res://Sonidos/SonidoPasos.ogg",
	&"venta": "res://Sonidos/SonidoVenta.ogg",
	&"moneda": "res://Sonidos/SonidoVenta.ogg",
}
const TIPOS_ARMAS: Array[String] = ["Rifle", "Asalto", "Escopeta", "Pistola"]

const MEZCLA := {"Master": 0.0, "Music": -16.0, "Ambient": -25.0, "SFX": -6.0}
var niveles: Dictionary = {}
var ruta_preferencias := "user://audio.cfg"
var _atenuacion: Tween
var ambiente: AudioStreamPlayer
var musica: AudioStreamPlayer
var pasos: AudioStreamPlayer
var interfaz: AudioStreamPlayer
var _sondeo: Timer
var _efectos: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _bolsa: Array[String] = []
var _ultima_exterior: String = ""
var _ruta_actual: String = ""
var _ruta_deseada: String = ""
var _dentro: bool = false
var _en_partida: bool = false
var _transicion: Tween
var _corte_paso: Timer
# API preparada para una fase que defina persecución musical. No hay sondeo de IA.
var _amenazas: Dictionary = {}


func _ready() -> void:
	# También protege frente a una instancia accidental del script en otra escena.
	var principal := get_node_or_null("/root/AudioMundo")
	if (principal != null and principal != self) or get_tree().get_first_node_in_group("AudioMundo") != null:
		queue_free()
		return
	add_to_group("AudioMundo")
	process_mode = PROCESS_MODE_ALWAYS
	for datos in [["Music", -16.0], ["Ambient", -25.0], ["SFX", -6.0]]:
		var indice := AudioServer.get_bus_index(datos[0])
		if indice < 0:
			AudioServer.add_bus()
			indice = AudioServer.bus_count - 1
			AudioServer.set_bus_name(indice, datos[0])
			AudioServer.set_bus_send(indice, "Master")
			AudioServer.set_bus_volume_db(indice, datos[1])
	cargar_preferencias()
	ambiente = _reproductor("Ambiente", &"Ambient")
	ambiente.stream = _stream(BOSQUE, true)
	musica = _reproductor("Musica", &"Music")
	musica.finished.connect(_al_terminar_musica)
	interfaz = _reproductor("Interfaz", &"SFX")
	interfaz.process_mode = PROCESS_MODE_ALWAYS
	pasos = _reproductor("Pasos", &"SFX")
	pasos.stream = _stream(EFECTOS[&"paso"])
	pasos.volume_db = -12.0
	_corte_paso = Timer.new()
	_corte_paso.process_mode = PROCESS_MODE_PAUSABLE
	_corte_paso.one_shot = true
	_corte_paso.wait_time = 0.26
	_corte_paso.timeout.connect(pasos.stop)
	add_child(_corte_paso)
	for i in range(16):
		_efectos.append(_reproductor("Efecto%d" % i, &"SFX"))
	# Solo detecta inicio/fin de partida y escenas nuevas. Las zonas emiten eventos.
	_sondeo = Timer.new()
	_sondeo.process_mode = PROCESS_MODE_PAUSABLE
	_sondeo.wait_time = 0.5
	_sondeo.timeout.connect(_sincronizar_partida)
	add_child(_sondeo)


func _exit_tree() -> void:
	if _transicion != null and _transicion.is_valid():
		_transicion.kill()
	for reproductor in _efectos + [ambiente, musica, pasos, interfaz]:
		if is_instance_valid(reproductor):
			reproductor.stop()
			reproductor.stream = null
	_cache.clear()


func _reproductor(nombre: String, bus: StringName) -> AudioStreamPlayer:
	var reproductor := AudioStreamPlayer.new()
	reproductor.name = nombre
	reproductor.bus = bus
	if bus == &"SFX":
		reproductor.process_mode = PROCESS_MODE_PAUSABLE
	reproductor.max_polyphony = 1
	reproductor.autoplay = false
	add_child(reproductor)
	return reproductor


func _stream(ruta: String, bucle: bool = false) -> AudioStream:
	var clave := ruta + str(bucle)
	if not _cache.has(clave):
		if not ResourceLoader.exists(ruta):
			return null
		var sonido := (load(ruta) as AudioStream).duplicate() as AudioStream
		if sonido is AudioStreamOggVorbis:
			sonido.loop = bucle
		_cache[clave] = sonido
	return _cache[clave]


func _sincronizar_partida() -> void:
	var jugador := get_tree().get_first_node_in_group("Jugador") as Node3D
	if jugador != null:
		if not jugador.tree_exiting.is_connected(_al_salir_jugador):
			jugador.tree_exiting.connect(_al_salir_jugador, CONNECT_ONE_SHOT)
		if not _en_partida:
			_en_partida = true
			if not ambiente.playing:
				ambiente.play()
		actualizar_zona(jugador)
	elif _en_partida:
		_en_partida = false
		ambiente.stop()
		pasos.stop()
		for reproductor in _efectos:
			reproductor.stop()
		_amenazas.clear()
		if _transicion != null and _transicion.is_valid():
			_transicion.kill()
		musica.stop()
		_ruta_actual = ""
		_ruta_deseada = ""


func preparar_cierre() -> void:
	_al_salir_jugador()
	interfaz.stop()
	for voz in _efectos + [interfaz, ambiente, musica, pasos]:
		voz.stream = null


func presentar_menu() -> void:
	# La presentación sin pantalla ni salida sonora no necesita voces Ogg en bucle.
	if DisplayServer.get_name() == "headless" and AudioServer.get_driver_name() == "Dummy":
		return
	if not ambiente.playing:
		ambiente.play()
	_solicitar_musica(CASTILLO)


func sonido_interfaz() -> void:
	if interfaz.stream == null:
		interfaz.stream = _stream("res://Sonidos/SonidoMenuAccion.ogg")
	if not interfaz.playing:
		interfaz.play()


func registrar_jugador(jugador: Node3D) -> void:
	_sondeo.start()
	# Conectar de inmediato, incluso si una escena/prueba dura menos de 0.5 s.
	if not jugador.tree_exiting.is_connected(_al_salir_jugador):
		jugador.tree_exiting.connect(_al_salir_jugador, CONNECT_ONE_SHOT)
	call_deferred("_sincronizar_partida")


func _al_salir_jugador() -> void:
	_sondeo.stop()
	# Soltar las voces antes de que termine la escena, también con queue_free.
	# El temporizador detecta la siguiente partida; nunca crea otro reproductor.
	if _transicion != null and _transicion.is_valid():
		_transicion.kill()
	for reproductor in _efectos + [ambiente, musica, pasos]:
		reproductor.stop()
	_en_partida = false
	_ruta_actual = ""
	_ruta_deseada = ""
	_amenazas.clear()


func actualizar_zona(jugador: Node3D) -> void:
	_dentro = false
	for zona in get_tree().get_nodes_in_group("ZonaSegura"):
		if zona.contiene(jugador.global_position):
			_dentro = true
			break
	_actualizar_prioridad()


func establecer_amenaza(emisor: Node, activa: bool) -> void:
	if activa:
		_amenazas[emisor.get_instance_id()] = weakref(emisor)
	else:
		_amenazas.erase(emisor.get_instance_id())
	_actualizar_prioridad()


func _actualizar_prioridad() -> void:
	if not _en_partida:
		return
	for id in _amenazas.keys():
		if _amenazas[id].get_ref() == null:
			_amenazas.erase(id)
	if not _amenazas.is_empty() and not _dentro:
		_solicitar_musica(ALERTA)
	elif _dentro:
		_solicitar_musica(CASTILLO)
	elif not PISTAS.has(_ruta_deseada):
		_solicitar_musica(siguiente_exterior())


func siguiente_exterior() -> String:
	if _bolsa.is_empty():
		_bolsa.assign(PISTAS)
		_bolsa.shuffle()
		if _bolsa[-1] == _ultima_exterior:
			var primera := _bolsa[0]
			_bolsa[0] = _bolsa[-1]
			_bolsa[-1] = primera
	_ultima_exterior = _bolsa.pop_back()
	return _ultima_exterior


func _solicitar_musica(ruta: String) -> void:
	if ruta == _ruta_deseada:
		return
	_ruta_deseada = ruta
	if _transicion != null and _transicion.is_valid():
		_transicion.kill()
	_transicion = create_tween()
	if musica.playing:
		_transicion.tween_property(musica, "volume_db", -60.0, 0.45)
	_transicion.tween_callback(_cambiar_pista)
	_transicion.tween_property(musica, "volume_db", 0.0, 0.7)


func _cambiar_pista() -> void:
	musica.stop()
	# Desvincular explícitamente la reproducción anterior antes de asignar otra.
	musica.stream = null
	_ruta_actual = _ruta_deseada
	if _ruta_actual.is_empty():
		return
	musica.stream = _stream(_ruta_actual, _ruta_actual == CASTILLO or _ruta_actual == ALERTA)
	musica.volume_db = -60.0
	musica.play()
	musica_cambiada.emit(_ruta_actual)


func _al_terminar_musica() -> void:
	if _en_partida and PISTAS.has(_ruta_actual):
		_solicitar_musica(siguiente_exterior())


func ajustar_volumen(bus: StringName, decibelios: float) -> void:
	var indice := AudioServer.get_bus_index(bus)
	if indice >= 0:
		AudioServer.set_bus_volume_db(indice, clampf(decibelios, -60.0, 6.0))


func cargar_preferencias() -> void:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(ruta_preferencias):
		cfg.load(ruta_preferencias)
	for bus in MEZCLA:
		var valor: Variant = cfg.get_value("volumen", bus, 1.0)
		nivel(bus, float(valor) if (valor is float or valor is int) and is_finite(float(valor)) else 1.0)


func nivel(bus: String, valor: float) -> void:
	if not MEZCLA.has(bus):
		return
	niveles[bus] = clampf(valor, 0.0, 1.0)
	var indice := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(indice, niveles[bus] == 0.0)
	var db := float(MEZCLA[bus]) + linear_to_db(maxf(0.001, niveles[bus]))
	ajustar_volumen(bus, db - (6.0 if bus == "Music" and get_tree().paused else 0.0))


func guardar_preferencias() -> Error:
	var cfg := ConfigFile.new()
	for bus in niveles:
		cfg.set_value("volumen", bus, niveles[bus])
	return cfg.save(ruta_preferencias)


func atenuar_pausa(pausado: bool) -> void:
	if _atenuacion != null:
		_atenuacion.kill()
	var destino := float(MEZCLA.Music) + linear_to_db(maxf(0.001, niveles.Music)) - (6.0 if pausado else 0.0)
	var indice := AudioServer.get_bus_index("Music")
	_atenuacion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_atenuacion.tween_method(func(db: float): ajustar_volumen(&"Music", db), AudioServer.get_bus_volume_db(indice), destino, 0.18)


func efecto(id: StringName) -> AudioStreamPlayer:
	return _efecto_ruta(id, EFECTOS.get(id, ""))


func disparo_arma(categoria: int) -> AudioStreamPlayer:
	if categoria < 0 or categoria >= TIPOS_ARMAS.size():
		return null
	var id := StringName("disparo_" + TIPOS_ARMAS[categoria])
	var ruta := "res://Sonidos/SonidoDisparo%s.ogg" % TIPOS_ARMAS[categoria]
	return _efecto_ruta(id, ruta)


func recarga_arma(categoria: int, propietario: Node) -> AudioStreamPlayer:
	if categoria < 0 or categoria >= TIPOS_ARMAS.size():
		return null
	var sonido := _stream("res://Sonidos/SonidoRecarga%s.ogg" % TIPOS_ARMAS[categoria])
	if sonido == null:
		return null
	var reproductor := AudioStreamPlayer.new()
	reproductor.bus = &"SFX"
	reproductor.stream = sonido
	reproductor.volume_db = -5.0
	propietario.add_child(reproductor)
	reproductor.finished.connect(reproductor.queue_free)
	reproductor.play()
	efecto_reproducido.emit(StringName("recarga_" + TIPOS_ARMAS[categoria]))
	return reproductor


func _efecto_ruta(id: StringName, ruta: String, volumen: float = 0.0) -> AudioStreamPlayer:
	# La música y el ambiente nunca pueden entrar en las voces simultáneas de SFX.
	if ruta.is_empty() or ruta == BOSQUE or ruta == CASTILLO or ruta == ALERTA or PISTAS.has(ruta):
		return null
	var sonido := _stream(ruta)
	if sonido == null:
		return null
	var reproductor: AudioStreamPlayer = null
	for candidato in _efectos:
		if not candidato.playing:
			reproductor = candidato
			break
	if reproductor == null:
		# Límite fijo: no crear nodos ilimitados durante fuego automático.
		reproductor = _efectos.pop_front()
		_efectos.append(reproductor)
	reproductor.stop()
	reproductor.stream = sonido
	reproductor.volume_db = volumen
	reproductor.play()
	efecto_reproducido.emit(id)
	return reproductor


func paso() -> void:
	pasos.stop()
	pasos.play()
	_corte_paso.start()
	efecto_reproducido.emit(&"paso")
