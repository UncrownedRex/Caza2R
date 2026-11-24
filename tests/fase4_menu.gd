extends SceneTree

var fallos := 0
var pruebas := 0

func _initialize() -> void:
	ejecutar.call_deferred()

func comprobar(valor: bool, detalle: String) -> void:
	pruebas += 1
	if not valor:
		fallos += 1
		push_error(detalle)

func ejecutar() -> void:
	var sesion = root.get_node("Sesion")
	sesion.archivo.Carpeta = "user://pruebas-fase4/menu-%d" % OS.get_process_id()
	root.get_node("AudioMundo").ruta_preferencias = "user://pruebas-audio-%d.cfg" % OS.get_process_id()
	var inicio := Time.get_ticks_usec()
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var menu = current_scene.get_node("Lienzo/Menu")
	comprobar(menu.continuar.disabled, "Continuar está deshabilitado sin partidas.")
	comprobar(get_nodes_in_group("Jugador").is_empty() and current_scene.find_child("SpawnCriaturas",true,false) == null, "Menú sin mundo ni IA.")
	print("MENU carga_ms=", float(Time.get_ticks_usec()-inicio)/1000, " nodos=", get_node_count(), " memoria_estatica_MiB=", OS.get_static_memory_usage()/1048576.0)
	for tamano in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
		root.size = tamano
		for vista in ["inicio","ranuras","audio"]:
			match vista:
				"inicio": menu.inicio()
				"ranuras": menu.ranuras(false)
				"audio": menu.configuracion()
			await create_timer(0.24).timeout
			for control: Control in menu.opciones.get_children():
				var rect := control.get_global_rect()
				comprobar(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(rect), "Control accesible en %s %s." % [tamano,vista])
			if vista == "ranuras":
				comprobar(menu.opciones.get_child_count() == 4 and menu.opciones.get_child(0).disabled and menu.opciones.get_child(2).disabled, "Tres ranuras y volver.")
			if "--capturas" in OS.get_cmdline_user_args():
				await RenderingServer.frame_post_draw
				var imagen := root.get_texture().get_image()
				comprobar(imagen.get_size() == tamano and imagen.save_png("res://.godot/fase4-%s-%d.png" % [vista,tamano.x]) == OK, "Captura a resolución nativa.")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--muestra=") and arg.trim_prefix("--muestra=").is_valid_int():
			sesion.archivo.Carpeta = "user://pruebas-fase4/" + arg.trim_prefix("--muestra=")
			menu.ranuras(false)
			comprobar(not menu.opciones.get_child(0).disabled and menu.opciones.get_child(0).text.contains("Día 2"), "Tarjeta ocupada con metadatos reales.")
			await create_timer(0.24).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/fase4-ranuras-ocupadas.png")
			var info: Dictionary = sesion.inspeccionar(1)
			comprobar(sesion.cargar(1, info.sello).is_empty(), "Carga del perfil para revisar la pausa.")
			await scene_changed
			while sesion.ocupado: await process_frame
			var jugador = current_scene.get_node("Player")
			jugador.abrir_interfaz(jugador.menu_juego)
			for tamano in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
				root.size = tamano
				await create_timer(0.24).timeout
				await RenderingServer.frame_post_draw
				var rect := Rect2(Vector2.ZERO, root.get_visible_rect().size)
				comprobar(paused and rect.encloses(jugador.menu_juego.opciones.get_global_rect()), "Pausa visible en %s." % tamano)
				root.get_texture().get_image().save_png("res://.godot/fase4-pausa-%d.png" % tamano.x)
			sesion.volver_menu()
			await scene_changed
			while sesion.ocupado: await process_frame
			menu = current_scene.get_node("Lienzo/Menu")
	menu.configuracion()
	var slider: HSlider = menu.opciones.get_child(1)
	slider.value = 37
	menu._cerrar_configuracion()
	var audio = root.get_node("AudioMundo")
	audio.nivel("Master",0.5)
	audio.cargar_preferencias()
	comprobar(is_equal_approx(audio.niveles.Master,0.37), "Mezcla en configuración independiente.")
	print("Menú fase 4: %d comprobaciones, %d fallos." % [pruebas, fallos])
	if "--probar-salida" in OS.get_cmdline_user_args() and fallos == 0:
		menu.inicio()
		var salir: Button = menu.opciones.get_child(-1)
		comprobar(salir.text == "Salir", "Salida real desde el menú principal.")
		var vigilancia := Timer.new()
		root.add_child(vigilancia)
		vigilancia.timeout.connect(func():
			comprobar(false, "La opción Salir debía cerrar el proceso.")
			quit(1))
		vigilancia.start(2.0)
		salir.pressed.emit()
		return
	quit(1 if fallos else 0)
