extends SceneTree

var sesion
var audio
var menu
var jugador
var carpeta := ""
var pruebas := 0
var fallos := 0
var solicitud := 0
var ciclo_completo := false

func _initialize() -> void:
	ejecutar.call_deferred()

func comprobar(valor: bool, detalle: String) -> void:
	pruebas += 1
	if not valor:
		fallos += 1
		push_error(detalle)

func esperar_escena() -> void:
	var limite := Time.get_ticks_msec() + 90000
	while sesion.ocupado and Time.get_ticks_msec() < limite:
		await process_frame
	comprobar(not sesion.ocupado and current_scene != null, "Transición terminada.")
	if current_scene.has_node("Player"):
		jugador = current_scene.get_node("Player")
		menu = jugador.menu_juego
	else:
		jugador = null
		menu = current_scene.get_node("Lienzo/Menu")

func boton(texto: String) -> Button:
	for b in menu.opciones.get_children():
		if b is Button and b.text.begins_with(texto):
			return b
	return null

func pulsar(texto: String) -> void:
	var b := boton(texto)
	comprobar(b != null and not b.disabled,"Opción disponible: "+texto)
	if b != null and not b.disabled:
		b.pressed.emit()

func confirmar(texto: String) -> void:
	var fin := Time.get_ticks_msec() + 320
	while Time.get_ticks_msec() < fin:
		await process_frame
	var inicio_us := Time.get_ticks_usec()
	pulsar(texto)
	if texto == "Guardar":
		print("GUARDADO tiempo_ms=", (Time.get_ticks_usec()-inicio_us)/1000.0, " bytes=", FileAccess.get_file_as_bytes(carpeta+"/ranura-1.sav").size())

func comerciar(puesto: String, id: StringName, venta: bool, cantidad: int = 1) -> void:
	jugador.cerrar_interfaz()
	var npc = current_scene.get_node(puesto)
	jugador.global_position = npc.position + Vector3(-1.1 if puesto == "Granjero" else 1.1, 0.05, 0.6)
	npc.abrir(jugador)
	await create_timer(0.34).timeout
	solicitud += 1
	var error: String = jugador.comercio.operar(npc,id,cantidad,venta,solicitud)
	comprobar(error.is_empty(), "Transacción real de %s: %s" % [id,error])

func ejecutar() -> void:
	sesion = root.get_node("Sesion")
	audio = root.get_node("AudioMundo")
	var serie := str(OS.get_process_id())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--serie=") and arg.trim_prefix("--serie=").is_valid_int():
			serie = arg.trim_prefix("--serie=")
	carpeta = "user://pruebas-fase4/" + serie
	sesion.archivo.Carpeta = carpeta
	change_scene_to_file(sesion.MENU)
	await scene_changed
	menu = current_scene.get_node("Lienzo/Menu")
	if "--reabrir" in OS.get_cmdline_user_args():
		comprobar(not menu.continuar.disabled, "Otro proceso reconoce los datos persistidos.")
		menu.ranuras(false)
		pulsar("Ranura 1")
		await confirmar("Cargar")
		await esperar_escena()
		comprobar(jugador != null and sesion.ranura_actual == 1 and current_scene.get_node("SistemaDias").dia_actual == 2, "Otro proceso carga el día correcto.")
		comprobar(jugador.slot_activo == 2 and jugador.inventario.obtener_item(2).id_item == &"pistola" and jugador.municion.obtener(3) == 0, "Arma, posición y reserva tras reiniciar.")
		var estado: Dictionary = sesion.inspeccionar(1).datos.estado
		var actual: Dictionary = sesion.modelo.capturar(current_scene)
		for campo in ["dinero", "vida", "stamina", "reservas", "jornada", "activo"]:
			comprobar(actual[campo] == estado[campo], "Reapertura conserva " + campo)
		for i in estado.inventario.size():
			var guardado: Variant = estado.inventario[i]
			var cargado: Variant = actual.inventario[i]
			if guardado is Dictionary and guardado.has("recarga_us") and cargado is Dictionary:
				cargado = cargado.duplicate()
				for reloj in ["recarga_us", "cadencia_us"]:
					comprobar(cargado[reloj] <= guardado[reloj], "El reloj del arma continúa tras reabrir.")
					cargado[reloj] = guardado[reloj]
			comprobar(cargado == guardado, "Contenido de la casilla %d tras reabrir." % i)
		comprobar(get_nodes_in_group("MochilasRecuperables").size() == 1, "Una mochila tras reiniciar.")
	else:
		await flujo()
		comprobar(ciclo_completo, "El recorrido alcanzó la comprobación final.")
	print("Fase 4: %d comprobaciones, %d fallos." % [pruebas,fallos])
	sesion.salir(1 if fallos else 0)

func flujo() -> void:
	comprobar(menu.continuar.disabled and menu.fichas.size() == 3, "Primera ejecución con tres ranuras vacías.")
	pulsar("Nueva partida")
	pulsar("Ranura 1")
	await esperar_escena()
	comprobar(sesion.ranura_actual == 1 and sesion.inspeccionar(1).estado == "válida" and sesion.inspeccionar(2).estado == "vacía","Nueva partida crea solo su ranura.")
	comprobar(jugador.hud.tiene_mensaje("E — Recoge un arma y sal a cazar."), "Una partida nueva muestra el primer objetivo.")
	comprobar(jugador.dinero == 100 and jugador.inventario.peso_total == 0 and jugador.municion.reservas == [0,0,0,0],"Valores iniciales del proyecto.")
	var mundo := current_scene
	var dias: SistemaDias = mundo.get_node("SistemaDias")
	var casa = mundo.get_node("Pueblo/CasaDelCazador")
	var inicio: Transform3D = jugador.transform_inicial
	jugador.position = Vector3(10,5,10)
	jugador.abrir_interfaz(menu)
	comprobar(paused and not sesion.guardar().is_empty() and not sesion.puede_guardar(),"Guardar en bosque se rechaza desde el servicio.")
	pulsar("Guardar partida")
	comprobar(menu.aviso.text.contains("pueblo"), "El rechazo se comunica en pausa.")
	pulsar("Continuar partida")
	jugador.position = casa.global_position + Vector3(1,0,0)
	casa.abrir(jugador)
	jugador.ui_casa.descansar()
	var guardar_casa: Button
	for control in jugador.ui_casa.find_children("*", "Button", true, false):
		if control.text.begins_with("Guardar"): guardar_casa = control
	comprobar(guardar_casa != null, "Guardar desde el refugio.")
	guardar_casa.pressed.emit()
	comprobar(paused and menu.pagina == "confirmar", "Casa abre la misma confirmación de guardado.")
	pulsar("Cancelar")
	comprobar(dias.dia_actual == 2,"El descanso previo cierra el día.")
	jugador.cerrar_interfaz()
	for i in 2:
		jugador.agregar_item(CatalogoRecursos.datos(CatalogoRecursos.Tipo.ORO))
		dias.registrar_botin(&"oro")
	await comerciar("Granjero",&"oro",true,2)
	await comerciar("Traficante",&"pistola",false)
	await comerciar("Traficante",&"municion_pistola",false)
	jugador.cerrar_interfaz()
	comprobar(jugador.dinero == 22 and dias.estadisticas_actuales().gastos == 158 and dias.estadisticas_actuales().ingresos == 80,"Saldo y jornada de operaciones reales.")
	var mochila: MochilaMuerte = jugador.ESCENA_MOCHILA.instantiate()
	mundo.add_child(mochila)
	mochila.global_position = inicio.origin + Vector3(1,0.2,0)
	mochila.inventario.agregar_item(load("res://Objetos/Rifle/item_rifle.tres"),11)
	var moneda := GeneradorObjetos.crear(CatalogoRecursos.escena(CatalogoRecursos.Tipo.DINERO),mundo,mochila.position+Vector3.UP) as RecursoMundo
	moneda.cantidad = 9
	moneda.freeze = true
	var bat = mundo.get_node("Bat")
	comprobar(jugador.agregar_item(bat.datos_item), "Suministro inicial adquirido.")
	bat.queue_free()
	jugador.inventario.mover_item(0,2)
	jugador.cambiar_slot_activo(2)
	jugador.global_position = inicio.origin
	var arma: ArmaFuegoData = jugador.inventario.obtener_item(2)
	comprobar(arma.iniciar_recarga(jugador.municion), "Carga con munición adquirida.")
	arma.recarga_hasta_usec = arma.RELOJ.ahora() - 1
	arma.actualizar_recarga()
	jugador.usar_item_equipado()
	comprobar(arma.municion_actual == 7, "Disparo con la pistola comprada.")
	jugador.municion.agregar(3,1)
	comprobar(arma.iniciar_recarga(jugador.municion) and arma.cartuchos_recargando == 1,"Un cartucho apartado sin duplicar.")
	jugador.estadisticas.recibir_danio(25)
	jugador.estadisticas.consumir_stamina(30)
	var stamina_guardada: float = jugador.estadisticas.stamina_actual
	var efecto: AudioStreamPlayer = audio.disparo_arma(3)
	jugador.abrir_interfaz(menu)
	var gestor = mundo.get_node("SpawnCriaturas")
	var reloj: float = gestor._reloj
	var posicion: Vector3 = jugador.position
	var reloj_arma: int = arma.RELOJ.ahora()
	var temporizador := Timer.new()
	mundo.add_child(temporizador)
	temporizador.start(3)
	var actor := (load("res://Enemigos/Arana/Arana.tscn") as PackedScene).instantiate() as Enemigo
	mundo.add_child(actor)
	actor.position = posicion + Vector3(5,0,0)
	var pos_actor := actor.position
	await create_timer(1.4).timeout
	comprobar(paused and jugador.position == posicion and gestor._reloj == reloj and temporizador.time_left > 2.99 and actor.position == pos_actor,"Mundo, criatura, temporizador y spawn detenidos.")
	comprobar(arma.RELOJ.ahora() == reloj_arma and arma.esta_recargando() and not arma.puede_disparar() and efecto.stream_paused,"Recarga y ataque detenidos durante una espera real.")
	pulsar("Guardar partida")
	await confirmar("Guardar")
	var guardado: Dictionary = sesion.inspeccionar(1)
	var persistido: bool = guardado.estado == "válida" and guardado.datos.estado.dinero == 22 and FileAccess.file_exists(carpeta+"/ranura-1.sav.bak")
	comprobar(persistido, "Guardado verificado con respaldo. " + menu.aviso.text)
	if not persistido:
		return
	comprobar(not sesion.hay_cambios(), "La pausa no ensucia el guardado.")
	jugador.dinero += 1
	pulsar("Volver al menú")
	comprobar(menu.pagina == "confirmar","Advertencia de progreso sin guardar.")
	pulsar("Cancelar")
	comprobar(paused and jugador.dinero == 23, "Cancelar conserva la sesión.")
	pulsar("Volver al menú")
	await confirmar("Volver al menú")
	await esperar_escena()
	comprobar(not paused and get_nodes_in_group("Jugador").is_empty(), "Cambio de escena libera jugador y pausa.")
	pulsar("Continuar")
	await confirmar("Cargar")
	await esperar_escena()
	if jugador == null:
		comprobar(false, "Continuar no cargó: " + menu.pagina + " / " + menu.aviso.text)
		return
	comprobar(absf(current_scene.get_node("SistemaDias").hora - guardado.datos.estado.hora) < 2.0, "Hora del mundo restaurada.")
	comprobar(not jugador.hud.tiene_mensaje("E — Recoge un arma y sal a cazar."), "Continuar conserva el progreso sin repetir el primer objetivo.")
	comprobar(jugador.dinero == 22 and jugador.estadisticas.vida_actual == 75 and is_equal_approx(jugador.estadisticas.stamina_actual, stamina_guardada), "Restauración de dinero, vida y stamina.")
	comprobar(jugador.slot_activo == 2 and jugador.objeto_equipado_actual.datos_item == jugador.inventario.obtener_item(2) and jugador.inventario.items.count(null) == 21, "Casillas y equipamiento exactos.")
	arma = jugador.inventario.obtener_item(2)
	comprobar(arma.municion_actual == 7 and arma.cartuchos_recargando == 1 and arma.esta_recargando() and jugador.municion.obtener(3) == 0,"Recarga pendiente restaurada sin gasto adicional.")
	comprobar(ZonaSegura.protegida(self,jugador.global_position) and jugador.position.distance_to(current_scene.get_node("Pueblo/CasaDelCazador").punto_reaparicion.global_position) < 0.2,"Ubicación segura en la casa establecida.")
	comprobar(current_scene.get_node("SistemaDias").estadisticas_actuales() == guardado.datos.estado.jornada and current_scene.get_node("SistemaDias").ultimo_resumen.is_empty(),"Día y contadores restaurados sin repetir resumen.")
	comprobar(get_nodes_in_group("MochilasRecuperables").size() == 1 and get_nodes_in_group("MochilasRecuperables")[0].inventario.obtener_item(11).id_item == &"rifle" and get_nodes_in_group("DineroRecuperable").size() == 1 and get_nodes_in_group("DineroRecuperable")[0].cantidad == 9,"Cofre y dinero exactos.")
	await process_frame
	comprobar(not current_scene.has_node("Bat") and current_scene.has_node("Katana"),"Los suministros recogidos no reaparecen.")
	await create_timer(1.4).timeout
	comprobar(not arma.esta_recargando() and arma.municion_actual == 8 and jugador.municion.obtener(3) == 0, "La recarga acaba una vez después de continuar.")
	await validar_archivos(guardado)
	comprobar(sesion.volver_menu().is_empty(),"Regreso al menú.")
	await esperar_escena()
	for n in [2,3]:
		menu.ranuras(true)
		pulsar("Ranura %d" % n)
		await esperar_escena()
		comprobar(sesion.ranura_actual == n and jugador.dinero == 100 and current_scene.get_node("SistemaDias").dia_actual == 1 and jugador.inventario.peso_total == 0, "Nueva ranura independiente %d." % n)
		sesion.volver_menu()
		await esperar_escena()
	menu.ranuras(true)
	pulsar("Ranura 2")
	comprobar(menu.pagina == "confirmar","Sobrescritura requiere confirmación.")
	var sello: String = sesion.inspeccionar(2).sello
	pulsar("Cancelar")
	comprobar(sesion.inspeccionar(2).sello == sello, "Cancelar no toca el archivo.")
	pulsar("Ranura 2")
	await confirmar("Sobrescribir")
	await esperar_escena()
	comprobar(sesion.inspeccionar(2).sello != sello and sesion.inspeccionar(1).datos.estado.dinero == 22, "Sobrescritura confirmada aislada.")
	sesion.volver_menu()
	await esperar_escena()
	comprobar(sesion.mas_reciente(menu.fichas) == 2, "Continuar elige la ranura más reciente.")
	for n in [2,3]:
		var ficha: Dictionary = sesion.inspeccionar(n)
		comprobar(sesion.cargar(n,ficha.sello).is_empty(), "Carga independiente de la ranura %d." % n)
		await esperar_escena()
		comprobar(sesion.ranura_actual == n and jugador.dinero == 100 and jugador.inventario.peso_total == 0 and current_scene.get_node("SistemaDias").dia_actual == 1, "Valores propios de la ranura %d." % n)
		sesion.volver_menu()
		await esperar_escena()
	ciclo_completo = true

func escribir_bytes(ruta: String, bytes: PackedByteArray) -> void:
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_buffer(bytes)
	archivo.close()

func contenido_con_huella(cabecera: PackedByteArray, contenido: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(contenido)
	return cabecera.slice(0, 12) + hash.finish() + contenido

func validar_archivos(original: Dictionary) -> void:
	var ruta := carpeta+"/ranura-1.sav"
	var bueno := FileAccess.get_file_as_bytes(ruta)
	var malo := bueno.duplicate()
	malo[8] = 99
	escribir_bytes(ruta,malo)
	comprobar(sesion.inspeccionar(1).estado == "incompatible", "Se explica la versión incompatible.")
	var invalida: Dictionary = original.datos.duplicate(true)
	invalida.estado.inventario[2].id = "desconocido"
	var contenido := var_to_bytes(invalida)
	escribir_bytes(ruta, contenido_con_huella(bueno, contenido))
	comprobar(sesion.inspeccionar(1).estado == "dañada" and not sesion.cargar(1, original.sello).is_empty(), "Un archivo íntegro con ID inválido se rechaza antes de cambiar la escena.")
	malo = bueno.duplicate()
	malo[-1] ^= 1
	escribir_bytes(ruta,malo)
	comprobar(sesion.inspeccionar(1).mensaje.contains("dañado"), "Una alteración de un bit invalida la huella.")
	var respaldo := FileAccess.get_file_as_bytes(ruta + ".bak")
	for bytes: PackedByteArray in [var_to_bytes(42), bueno.slice(44, bueno.size() - 4)]:
		escribir_bytes(ruta, contenido_con_huella(bueno, bytes))
		var ficha: Dictionary = sesion.inspeccionar(1)
		comprobar(ficha.estado == "dañada" and not ficha.sello.is_empty() and ficha.has("copia"), "Variant inválido con huella correcta permite recuperar el respaldo.")
		comprobar(not sesion.cargar(1, ficha.sello).is_empty() and not sesion.ocupado and current_scene.get_node("Player") == jugador, "El rechazo conserva la sesión activa.")
		comprobar(FileAccess.get_file_as_bytes(ruta + ".bak") == respaldo, "Inspeccionar y rechazar el Variant conserva el respaldo.")
	escribir_bytes(ruta,PackedByteArray([1,2,3]))
	var f: Dictionary = sesion.inspeccionar(1)
	comprobar(f.estado == "dañada" and f.has("copia") and sesion.cargar(1,original.sello) != "", "Se detecta archivo incompleto sin modificar la partida activa.")
	escribir_bytes(ruta+".bak",bueno)
	f = sesion.inspeccionar(1)
	jugador.abrir_interfaz(menu)
	menu.ranuras(false)
	pulsar("Ranura 1")
	comprobar(menu.pagina == "confirmar" and menu.titulo.text == "Recuperar respaldo", "La interfaz ofrece recuperación explícita.")
	pulsar("Cancelar")
	comprobar(sesion.inspeccionar(1).estado == "dañada", "Cancelar conserva principal y copia.")
	pulsar("Ranura 1")
	await confirmar("Recuperar")
	await esperar_escena()
	comprobar(sesion.inspeccionar(1).estado == "válida" and FileAccess.get_file_as_bytes(ruta+".bak") == bueno, "La reparación conserva el respaldo válido.")
	escribir_bytes(ruta+".bak",PackedByteArray([4]))
	escribir_bytes(ruta,PackedByteArray([5]))
	comprobar(not sesion.inspeccionar(1).has("copia") and sesion.inspeccionar(1).estado == "dañada", "Dos archivos dañados son recuperables desde el menú como nueva partida.")
	escribir_bytes(ruta,bueno)
	escribir_bytes(ruta+".bak",bueno)
	for alteracion in ["importe","reserva","casilla","id","recarga","tipo","peso"]:
		var datos: Dictionary = original.datos.duplicate(true)
		match alteracion:
			"importe": datos.estado.dinero = -1
			"reserva": datos.estado.reservas.ASALTO = 201
			"casilla": datos.estado.inventario[0] = {"id":"oro","cantidad":1,"contado":true}
			"id": datos.estado.inventario[2].id = "../desconocido"
			"recarga": datos.estado.inventario[2].apartados = 8
			"tipo": datos.estado.vida = "75"
			"peso":
				for i in range(3,23): datos.estado.inventario[i] = {"id":"bat","cantidad":1,"contado":false}
		comprobar(not sesion.modelo.validar(datos,1).is_empty() and not sesion.archivo.Escribir(1,datos,original.sello,sesion.modelo.validar).is_empty(),"Validación semántica rechaza "+alteracion)
	sesion.archivo.Carpeta = ruta
	comprobar(not sesion.archivo.Escribir(1,original.datos,"",sesion.modelo.validar).is_empty(), "Error de escritura simulado con un archivo como directorio.")
	sesion.archivo.Carpeta = carpeta
	comprobar(not sesion.archivo.Escribir(1, original.datos, "sello-anterior", sesion.modelo.validar).is_empty(), "Se rechaza una escritura obsoleta de otro proceso.")
	comprobar(FileAccess.get_file_as_bytes(ruta) == bueno,"E/S fallida deja intacto el original.")
