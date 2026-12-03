extends SceneTree

var comprobaciones := 0
var fallos := 0
var mundo: Node3D
var jugador: CharacterBody3D
var audio: Node
var efectos: Array[StringName] = []
var transacciones := 0


func _initialize() -> void:
	ejecutar.call_deferred()


func comprobar(condicion: bool, detalle: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(detalle)


func pasos(cantidad: int = 4) -> void:
	for i in range(cantidad):
		await physics_frame
		await process_frame


func accion(nombre: StringName) -> void:
	var evento := InputEventAction.new()
	evento.action = nombre
	evento.pressed = true
	jugador._input(evento)


func vaciar() -> void:
	for i in range(23):
		jugador.inventario.quitar_item(i)


func operar(id: StringName, venta: bool = false, cantidad: int = 1) -> String:
	jugador.ui_comercio._solicitud += 1
	return jugador.comercio.operar(jugador.ui_comercio.comerciante, id, cantidad, venta, jugador.ui_comercio._solicitud)


func abrir(nombre: String) -> void:
	jugador.cerrar_interfaz()
	var comerciante := mundo.get_node(nombre) as Comerciante
	# Acercamiento desde el lado de la plaza, sin atravesar el puesto.
	jugador.global_position = comerciante.global_position + Vector3(-1.1 if nombre == "Granjero" else 1.1, 0.05, 0.6)
	jugador.velocity = Vector3.ZERO
	jugador._sincronizar_soporte_camara()
	await pasos()
	accion(&"ui_accionar")
	comprobar(jugador.interfaz_activa == jugador.ui_comercio and jugador.ui_comercio.comerciante == comerciante, "E abre " + nombre)


func instantanea() -> Array:
	return [jugador.dinero, jugador.inventario.items, jugador.inventario.peso_total, jugador.municion.reservas.duplicate()]


func sin_cambios(antes: Array, detalle: String) -> void:
	comprobar(antes == instantanea(), detalle)


func ejecutar() -> void:
	audio = root.get_node("AudioMundo")
	audio.efecto_reproducido.connect(func(id: StringName): efectos.append(id))
	mundo = (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	mundo.get_node("SpawnCriaturas").enabled = false
	root.add_child(mundo)
	current_scene = mundo
	jugador = mundo.get_node("Player")
	jugador.estadisticas.regeneracion_vida = 0
	await pasos(90)
	comprobar(jugador.is_on_floor(), "Jugador apoyado en el mapa real.")
	comprobar(ZonaSegura.protegida(self, jugador.global_position), "Inicio dentro de la zona segura.")
	jugador.comercio.transaccion_completada.connect(func(_venta: bool, _importe: int): transacciones += 1)
	await probar_economia()
	await probar_casa_seguridad()
	await probar_audio()
	await probar_muerte_recuperacion()
	await probar_paneles()
	jugador.cerrar_interfaz()
	mundo.free()
	await create_timer(1.5).timeout
	comprobar(not audio.ambiente.playing and not audio.musica.playing, "Al terminar la partida se detiene audio sin destruir el autoload.")
	var nuevo := (load("res://Mapa/main.tscn") as PackedScene).instantiate()
	nuevo.get_node("SpawnCriaturas").enabled = false
	root.add_child(nuevo)
	current_scene = nuevo
	await pasos(65)
	comprobar(root.get_node("AudioMundo") == audio and audio.ambiente.playing, "Nueva escena reutiliza un solo administrador y ambiente.")
	nuevo.free()
	await pasos()
	print("Fase 2: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)


func probar_economia() -> void:
	await abrir("Traficante")
	comprobar(not jugador.controles_juego_habilitados() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "El comercio usa bloqueo y cursor existentes.")
	var antes := instantanea()
	comprobar(not operar(&"pistola").is_empty(), "Rechazar saldo insuficiente.")
	sin_cambios(antes, "Saldo insuficiente conserva ejemplares, saldo, peso y reservas.")
	var observaciones: Array[bool] = []
	var monedas_antes := efectos.count(&"moneda")
	var observador := func(): observaciones.append(jugador.dinero == 75 and jugador.inventario.obtener_item(0).id_item == &"bat")
	jugador.inventario.contenido_cambiado.connect(observador)
	comprobar(operar(&"bat").is_empty(), "Compra de bate con saldo suficiente.")
	jugador.inventario.contenido_cambiado.disconnect(observador)
	comprobar(observaciones == [true] and transacciones == 1, "Un único aviso observa dinero e inventario ya confirmados.")
	comprobar(efectos.count(&"moneda") == monedas_antes + 1 and audio.EFECTOS[&"moneda"] == audio.EFECTOS[&"venta"], "Compra usa SonidoVenta una sola vez por indicación del propietario.")
	antes = instantanea()
	comprobar(not operar(&"bat").is_empty(), "Doble clic rápido rechazado.")
	sin_cambios(antes, "Doble clic no duplica ni cobra dos veces.")
	await create_timer(0.35).timeout
	var solicitud: int = jugador.ui_comercio._solicitud
	comprobar(not jugador.comercio.operar(jugador.ui_comercio.comerciante, &"bat", 1, false, solicitud).is_empty(), "Reenvío de solicitud procesada rechazado después de la espera.")
	sin_cambios(antes, "Reintentar la misma solicitud es idempotente.")
	jugador.dinero = 5000
	var reentrada: Array[String] = []
	var callback := func(): reentrada.append(operar(&"bat"))
	jugador.inventario.contenido_cambiado.connect(callback)
	comprobar(operar(&"katana").is_empty(), "Compra de katana.")
	jugador.inventario.contenido_cambiado.disconnect(callback)
	comprobar(reentrada.size() == 1 and not reentrada[0].is_empty() and jugador.dinero == 5000 - load("res://Objetos/Katana/item_katana.tres").precio, "Una señal reentrante no procesa otra compra.")
	await create_timer(0.35).timeout
	vaciar()
	var pollo := load("res://Objetos/Consumibles/item_pierna_pollo.tres") as ItemData
	for i in range(23):
		jugador.inventario.agregar_item(pollo)
	antes = instantanea()
	comprobar(not operar(&"bat").is_empty(), "Compra con inventario lleno rechazada.")
	sin_cambios(antes, "Inventario lleno conserva el estado exacto.")
	vaciar()
	var pesado := CatalogoRecursos.datos(0).duplicate(true) as ItemData
	pesado.peso = 30
	jugador.inventario.agregar_item(pesado)
	antes = instantanea()
	comprobar(not operar(&"bat").is_empty(), "Compra que excede peso rechazada.")
	sin_cambios(antes, "Exceso de peso no cobra ni entrega.")
	vaciar()
	var puesto: Comerciante = jugador.ui_comercio.comerciante
	var catalogo := puesto.catalogo
	var invalido := CatalogoComercial.new()
	var oferta_invalida := OfertaComercial.new()
	oferta_invalida.id = &"bat"
	oferta_invalida.item = catalogo.oferta(&"bat").item.duplicate(true)
	oferta_invalida.item.precio = -1
	invalido.compras.append(oferta_invalida)
	puesto.catalogo = invalido
	antes = instantanea()
	comprobar(not operar(&"bat").is_empty(), "Precio negativo rechazado.")
	sin_cambios(antes, "Precio inválido conserva el estado.")
	puesto.catalogo = catalogo
	for id in [&"pistola", &"escopeta", &"ak47", &"rifle"]:
		comprobar(operar(id).is_empty(), "Comprar arma del catálogo: " + str(id))
		await create_timer(0.35).timeout
	comprobar(jugador.inventario.obtener_item(0) is ArmaFuegoData and jugador.inventario.obtener_item(0).municion_actual == 0, "Arma comprada descargada con datos independientes.")
	for datos in [[&"municion_tirador", 0, 5], [&"municion_asalto", 1, 30], [&"municion_escopeta", 2, 6], [&"municion_pistola", 3, 8]]:
		var peso: float = jugador.inventario.peso_total
		comprobar(operar(datos[0]).is_empty() and jugador.municion.obtener(datos[1]) == datos[2], "Munición entra en su reserva: " + str(datos[0]))
		comprobar(jugador.inventario.peso_total == peso, "Comprar munición mantiene casillas y peso.")
		await create_timer(0.35).timeout
	jugador.municion.rellenar(3)
	antes = instantanea()
	comprobar(not operar(&"municion_pistola").is_empty(), "Paquete que no cabe completo rechazado.")
	sin_cambios(antes, "Reserva llena no descuenta dinero.")
	accion(&"ui_cancel")
	comprobar(jugador.controles_juego_habilitados(), "Escape cierra el comercio y restaura controles.")
	await abrir("Granjero")
	vaciar()
	for i in range(3):
		jugador.inventario.agregar_item(CatalogoRecursos.datos(0))
	var saldo: int = jugador.dinero
	var ventas_antes := efectos.count(&"venta")
	comprobar(operar(&"carne", true, 3).is_empty() and jugador.dinero == saldo + 24 and jugador.comercio.cantidad_recurso(&"carne") == 0, "Venta múltiple atómica de tres unidades.")
	comprobar(efectos.count(&"venta") == ventas_antes + 1, "Venta reproduce exactamente una confirmación.")
	await create_timer(0.35).timeout
	antes = instantanea()
	comprobar(not operar(&"carne", true).is_empty(), "Rechazar venta de recurso inexistente.")
	comprobar(not operar(&"carne", true, -1).is_empty(), "Rechazar cantidades negativas.")
	sin_cambios(antes, "Ventas inválidas conservan estado y no suenan.")
	comprobar(efectos.count(&"venta") == ventas_antes + 1, "Venta fallida no confirma audio.")
	jugador.inventario.agregar_item(CatalogoRecursos.datos(3))
	comprobar(jugador.dinero == antes[0] and jugador.comercio.cantidad_recurso(&"oro") == 1, "Oro físico no se convierte automáticamente en saldo.")
	saldo = jugador.dinero
	comprobar(operar(&"oro", true).is_empty() and jugador.dinero == saldo + 40, "El oro se vende expresamente al Granjero.")
	await create_timer(0.35).timeout
	comprobar(operar(&"pierna_pollo").is_empty(), "Compra de curación.")
	jugador.cerrar_interfaz()
	jugador.estadisticas.recibir_danio(40)
	jugador.usar_item_equipado()
	Input.action_press(&"ui_atacar")
	await pasos(70)
	Input.action_release(&"ui_atacar")
	comprobar(jugador.estadisticas.vida_actual == 85 and jugador.inventario.obtener_item_activo() == null, "Suministro comprado se consume y cura mediante el sistema existente.")


func probar_casa_seguridad() -> void:
	var casa: Node3D = mundo.get_node("Pueblo/CasaDelCazador")
	jugador.global_position = casa.global_position + Vector3(1, 0, 0)
	await pasos(6)
	accion(&"ui_accionar")
	comprobar(jugador.interfaz_activa == jugador.ui_casa and jugador.transform_inicial.origin.distance_to(casa.global_position) < 0.1, "Casa existente abre refugio y fija reaparición.")
	jugador.cerrar_interfaz()
	var zona: ZonaSegura = mundo.get_node("Pueblo/ZonaSegura")
	for punto in [Vector3(-160, 0, 340), mundo.get_node("Granjero").position, mundo.get_node("Traficante").position, casa.position]:
		comprobar(zona.contiene(punto), "Zona cubre inicio, puestos y casa: " + str(punto))
	comprobar(not zona.contiene(Vector3(-160, 0, 310)), "Campo exterior fuera del refugio.")
	var spawn: CreatureSpawnManager = mundo.get_node("SpawnCriaturas")
	for temporal in [false, true]:
		comprobar(not spawn._separado(casa.global_position, 1, temporal) and not spawn._separado(Vector3(-160, 0, 320), 5, temporal), "Spawn excluye pueblo y huella junto al límite (temporal: %s)." % temporal)
	for ruta in ["res://Enemigos/Arana/Arana.tscn", "res://Dinosaurios/Carnivoros/Rex/Rex.tscn", "res://Dinosaurios/Herviboros/Triceratops/Triceratops.tscn"]:
		var enemigo := (load(ruta) as PackedScene).instantiate() as Enemigo
		enemigo.position = Vector3(-160, 0.1, 322)
		mundo.add_child(enemigo)
		enemigo.set_physics_process(false)
		jugador.global_position = Vector3(-160, 0.05, 325)
		enemigo.objetivo = jugador
		enemigo._ataque_en_curso = true
		enemigo.estado = Enemigo.Estado.ATACANDO
		enemigo._physics_process(0.1)
		comprobar(enemigo.objetivo == null and not enemigo._ataque_en_curso and not enemigo._puede_perseguir(jugador), "Entrada corta persecución/ataque para " + ruta)
		var vida: float = jugador.estadisticas.vida_actual
		jugador.recibir_danio_desde(20, enemigo)
		comprobar(jugador.estadisticas.vida_actual == vida, "Impacto enemigo pendiente no daña dentro del pueblo.")
		jugador.global_position = Vector3(-160, 0.05, 321)
		comprobar(enemigo._puede_perseguir(jugador), "Fuera del refugio se conserva persecución normal.")
		enemigo.free()
	comprobar(ZonaSegura.bloquea_trayecto(self, Vector3(-160, 0, 323), Vector3(-160, 0, 325)), "Movimiento enemigo no cruza el límite abierto de seguridad.")
	jugador.global_position = Vector3(-160, 0.05, 325)
	var proyectil := (load("res://Enemigos/ProyectilEnemigo.tscn") as PackedScene).instantiate() as ProyectilEnemigo
	mundo.add_child(proyectil)
	proyectil.iniciar(jugador.global_position + Vector3(0, 0.8, -1), jugador.global_position + Vector3.UP * 0.8, null, 50)
	var vida: float = jugador.estadisticas.vida_actual
	await pasos(12)
	comprobar(jugador.estadisticas.vida_actual == vida, "Proyectil real no daña al jugador protegido.")


func probar_audio() -> void:
	jugador.global_position = Vector3(-160, 0.05, 340)
	audio._sincronizar_partida()
	await create_timer(1.3).timeout
	comprobar(audio.ambiente.playing and audio.ambiente.stream.loop and audio.musica.playing and audio.musica.stream.loop and audio._ruta_actual == audio.CASTILLO, "Ambiente continuo y castillo en bucle al entrar.")
	var reproduccion: float = audio.ambiente.get_playback_position()
	jugador.global_position = Vector3(-160, 0.05, 310)
	audio.actualizar_zona(jugador)
	await create_timer(1.3).timeout
	comprobar(audio.PISTAS.has(audio._ruta_actual) and not audio.musica.stream.loop, "Al salir reproduce una pista exterior completa sin bucle individual.")
	comprobar(audio.ambiente.playing and audio.ambiente.get_playback_position() > reproduccion, "Cambiar zona no reinicia ambiente del bosque.")
	var ultima := ""
	for vuelta in range(4):
		var usadas: Array[String] = []
		audio._bolsa.clear()
		for i in range(5):
			var pista: String = audio.siguiente_exterior()
			comprobar(pista != ultima and not usadas.has(pista) and ResourceLoader.exists(pista), "Bolsa exterior sin repetición y ruta existente.")
			usadas.append(pista)
			ultima = pista
	var anterior: String = audio._ruta_actual
	audio._ultima_exterior = anterior
	audio._bolsa.clear()
	audio.musica.finished.emit()
	await create_timer(1.3).timeout
	comprobar(audio._ruta_actual != anterior and audio.musica.playing, "Final de pista selecciona otra exterior.")
	for ruta in ["res://Objetos/Pistola/item_pistola.tres", "res://Objetos/Escopeta/item_escopeta.tres", "res://Objetos/AK-47/item_ak47.tres", "res://Objetos/Rifle/item_rifle.tres"]:
		vaciar()
		jugador.inventario.agregar_item(load(ruta))
		var arma: ArmaFuego = jugador.objeto_equipado_actual
		var datos: ArmaFuegoData = arma.datos_item
		var cantidad := efectos.size()
		jugador.usar_item_equipado()
		comprobar(efectos.size() == cantidad, "Arma descargada no suena: " + datos.nombre)
		jugador.municion.rellenar(datos.categoria_municion)
		arma.recargar()
		arma.recargar()
		comprobar(efectos.size() == cantidad + 1 and efectos[-1] == StringName("recarga_" + audio.TIPOS_ARMAS[datos.categoria_municion]), "Una recarga real, un sonido correcto: " + datos.nombre)
		datos.recarga_hasta_usec = Time.get_ticks_usec() - 1
		jugador.actualizar_hud_municion()
		var disparos_antes := efectos.count(StringName("disparo_" + audio.TIPOS_ARMAS[datos.categoria_municion]))
		jugador.usar_item_equipado()
		comprobar(efectos.count(StringName("disparo_" + audio.TIPOS_ARMAS[datos.categoria_municion])) == disparos_antes + 1 and datos.municion_actual == datos.capacidad_cargador - 1, "Disparo confirmado con audio propio, incluida recarga automática del rifle: " + datos.nombre)
		cantidad = efectos.size()
		jugador.usar_item_equipado()
		comprobar(efectos.size() == cantidad, "Cadencia bloqueada no dispara audio adicional.")
		datos.recarga_hasta_usec = 0
		arma.recargar()
		var sonido: AudioStreamPlayer = arma._audio_recarga
		jugador.cambiar_slot_activo(1)
		comprobar(not is_instance_valid(sonido) or not sonido.playing, "Cambiar arma detiene recarga audible sin cancelar sus datos.")
		jugador.cambiar_slot_activo(0)
		await pasos()
	vaciar()
	jugador.global_position = Vector3(-160, 0.05, 340)
	await pasos(8)
	var cuenta := efectos.count(&"paso")
	await pasos(25)
	comprobar(efectos.count(&"paso") == cuenta, "Quieto no genera pasos.")
	Input.action_press(&"ui_up")
	await pasos(55)
	Input.action_release(&"ui_up")
	comprobar(efectos.count(&"paso") > cuenta, "Desplazamiento real sobre suelo produce pasos.")
	jugador.global_position.y += 4
	await pasos()
	cuenta = efectos.count(&"paso")
	Input.action_press(&"ui_up")
	await pasos(12)
	Input.action_release(&"ui_up")
	comprobar(efectos.count(&"paso") == cuenta and not audio.pasos.playing, "Caída y movimiento en aire no producen pasos.")
	await pasos(65)
	comprobar(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("Ambient") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "Buses independientes registrados una vez.")
	comprobar(audio._efectos.size() == 16 and audio.musica.max_polyphony == 1, "Polifonía de efectos acotada y única pista musical.")


func probar_muerte_recuperacion() -> void:
	vaciar()
	jugador.global_position = Vector3(-160, 0.1, 340)
	await pasos(8)
	jugador.dinero = 100
	jugador.inventario.agregar_item(load("res://Objetos/Pistola/item_pistola.tres"))
	jugador.inventario.agregar_item(CatalogoRecursos.datos(3))
	var arma: ArmaFuegoData = jugador.inventario.obtener_item(0)
	arma.municion_actual = 3
	var reservas: Array = jugador.municion.reservas.duplicate()
	jugador.morir()
	jugador.morir()
	comprobar(jugador.dinero == 80, "Muerte descuenta 20 % una sola vez.")
	var mochila: MochilaMuerte
	var dinero: RecursoMundo
	for hijo in mundo.get_children():
		if hijo is MochilaMuerte:
			mochila = hijo
		elif hijo is RecursoMundo and hijo.tipo == CatalogoRecursos.Tipo.DINERO:
			dinero = hijo
	comprobar(mochila != null and mochila.inventario.obtener_item(0) == arma and dinero != null and dinero.cantidad == 20, "Mochila conserva ejemplar y dinero físico importe exacto.")
	await pasos(110)
	comprobar(not jugador.esta_muerto and jugador.global_position.distance_to(jugador.transform_inicial.origin) < 1, "Reaparece en la casa elegida.")
	comprobar(jugador.municion.reservas == reservas, "Reservas sobreviven a la muerte.")
	if dinero != null:
		dinero.freeze = true
		jugador.global_position = Vector3(-160, 0.05, 340)
		jugador._sincronizar_soporte_camara()
		dinero.global_position = jugador.camera_3d.global_position - jugador.camera_3d.global_basis.z * 1.2
		await pasos()
		jugador.camera_3d.look_at(dinero.get_node("CollisionShape3D").global_position)
		comprobar(jugador.interaccion.obtener_objetivo() == dinero, "Dinero se selecciona con el mismo rayo de recursos.")
		accion(&"ui_accionar")
		comprobar(jugador.dinero == 100 and dinero.is_queued_for_deletion() and not dinero.recoger(jugador), "E recupera dinero exacto una sola vez sin ocupar casillas.")
	if mochila != null:
		jugador.global_position = mochila.global_position + Vector3(0, 0, 1)
		jugador.camera_3d.look_at(mochila.global_position)
		await pasos()
		jugador.abrir_mochila_muerte(mochila)
		comprobar(mochila.recuperar(0, jugador) and jugador.inventario.obtener_item(0) == arma and arma.municion_actual == 3, "Recupera arma con cargador conservado.")
		comprobar(mochila.recuperar(3, jugador) and jugador.comercio.cantidad_recurso(&"oro") == 1, "Recupera oro físico del cofre.")
		jugador.cerrar_interfaz()
		await abrir("Granjero")
		comprobar(operar(&"oro", true).is_empty(), "Volver al pueblo y vender después de morir/recuperar.")
		await create_timer(0.35).timeout
		comprobar(operar(&"pierna_pollo").is_empty(), "Reequiparse después de recuperar y vender.")
		jugador.cerrar_interfaz()


func probar_paneles() -> void:
	await abrir("Traficante")
	for resolucion in [Vector2i(800, 600), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolucion
		await pasos()
		var panel: Control = jugador.ui_comercio
		comprobar(panel.size.x <= resolucion.x and panel.size.y <= resolucion.y and panel.lista.size.x <= resolucion.x - 40, "Panel comercial se adapta a " + str(resolucion))
		if "--capturas" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/fase2-comercio-%dx%d.png" % [resolucion.x, resolucion.y])
	accion(&"ui_inventario")
	comprobar(jugador.interfaz_activa == jugador.ui_inventario and not jugador.ui_comercio.visible, "Abrir inventario cierra comercio; una sola interfaz.")
	jugador.cerrar_interfaz()
	await abrir("Granjero")
	if "--capturas" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280, 720)
		await pasos()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/fase2-suministros.png")
	jugador.global_position += Vector3(10, 0, 0)
	await pasos(20)
	comprobar(jugador.interfaz_activa == null, "Alejarse cierra panel y restaura controles.")
	if "--capturas" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		var casa: Node3D = mundo.get_node("Pueblo/CasaDelCazador")
		jugador.global_position = casa.global_position + Vector3(1, 0, 0)
		await pasos()
		casa.abrir(jugador)
		await pasos()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/fase2-casa.png")
