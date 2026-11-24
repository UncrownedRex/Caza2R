extends SceneTree
## Integración del mapa real. Con ventana añade capturas y medición de renderizado.
var fallos := 0
var comprobaciones := 0
var mundo: Node3D
var terreno: Terrain3D
var nav: RID

func _initialize() -> void:
	call_deferred("ejecutar")

func comprobar(valor: bool, texto: String) -> void:
	comprobaciones += 1
	if not valor:
		fallos += 1
		push_error(texto)

func pasos(numero: int) -> void:
	for i in range(numero):
		await physics_frame
		await process_frame

func ruta_entre(origen: Vector3, destino: Vector3) -> PackedVector3Array:
	var consulta := NavigationPathQueryParameters3D.new()
	consulta.map = nav
	consulta.start_position = origen
	consulta.target_position = destino
	consulta.path_search_max_polygons = 65536
	var resultado := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(consulta,resultado)
	return resultado.path

func ejecutar() -> void:
	mundo = preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	terreno = mundo.get_node("Mapa/Terrain3D")
	nav = mundo.get_world_3d().navigation_map
	await pasos(240)
	# Esperar sincronización asíncrona de la región completa, con límite.
	var espera := Time.get_ticks_msec()
	while NavigationServer3D.map_get_iteration_id(nav) < 2 and Time.get_ticks_msec() - espera < 10000:
		await pasos(10)
	if "--solo-render" in OS.get_cmdline_user_args():
		mundo.get_node("Player").set_physics_process(false)
		await revisar_renderizado()
		mundo.free()
		quit()
		return
	comprobar(mundo.get_node_or_null("CollisionShape3D") == null, "No debe quedar la caja plana heredada.")
	comprobar(mundo.find_children("*", "DirectionalLight3D", true, false).size() == 1, "Una sola luz direccional.")
	comprobar(mundo.get_node("NavigationRegion3D").navigation_mesh.get_polygon_count() > 100, "Navegación real horneada.")
	comprobar(terreno.data.get_height_range().y - terreno.data.get_height_range().x > 20, "Conservar el relieve creado por el propietario.")
	var jugador = mundo.get_node("Player")
	comprobar(jugador.is_on_floor() and jugador.position.distance_to(Vector3(-160,0,340)) < 2, "Inicio apoyado en el pueblo.")
	for nombre in ["Bat", "Katana", "Pistola", "PiernaPollo", "MunicionTirador", "MunicionAsalto", "MunicionEscopeta", "MunicionPistola"]:
		comprobar(mundo.get_node(NodePath(nombre)).position.distance_to(jugador.position) < 9, "Suministro cercano: " + nombre)
	comprobar(mundo.get_node("Rex").dano_ataque == 55, "Rex conserva daño de especie, sin override de prueba.")
	for nombre in ["Arana", "Venado", "Triceratops", "Rex"]:
		var criatura = mundo.get_node(NodePath(nombre))
		comprobar(criatura.is_on_floor(), "Criatura apoyada: " + nombre)
		criatura.set_physics_process(false)
	# Rutas de ida y regreso, acceso al pueblo, bosque y terreno elevado.
	var origen := Vector3(-160, 0, 340)
	for destino in [Vector3(-160,0,320),Vector3(-130,0,350),Vector3(0,0,0),Vector3(100,0,100)]:
		destino.y = terreno.data.get_height(destino)
		destino = NavigationServer3D.map_get_closest_point(nav,destino)
		var ruta := ruta_entre(origen, destino)
		comprobar(ruta.size() > 1 and ruta[-1].distance_to(destino) < 3, "Ruta alcanzable: " + str(destino))
		var regreso := ruta_entre(destino,origen)
		comprobar(regreso.size() > 1 and regreso[-1].distance_to(origen) < 1, "Regreso al pueblo.")
	await recorrer(origen,NavigationServer3D.map_get_closest_point(nav,Vector3(-160,terreno.data.get_height(Vector3(-160,0,250)),250)))
	await probar_botin_y_mochila(jugador)
	jugador.set_physics_process(false)
	await revisar_renderizado()
	mundo.free()
	await process_frame
	print("Fase 1 mapa: %s comprobaciones, %s fallos." % [comprobaciones,fallos])
	quit(0 if fallos == 0 else 1)

func recorrer(origen: Vector3, destino: Vector3) -> void:
	# Rodear las armas físicas añadidas junto al inicio el 20 de noviembre.
	# La malla estática no incluye estos RigidBody3D y la cápsula no los empuja.
	var lateral := origen + Vector3(9, 0, 0)
	var ruta := ruta_entre(origen, lateral)
	ruta.append_array(ruta_entre(lateral, destino))
	var cuerpo := CharacterBody3D.new()
	var colision := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7
	colision.shape = capsula
	colision.position.y = 0.85
	cuerpo.add_child(colision)
	mundo.add_child(cuerpo)
	cuerpo.position = origen + Vector3(2,0.1,0)
	var indice := 1
	for i in range(5000):
		if indice >= ruta.size():
			break
		var direccion: Vector3 = ruta[indice] - cuerpo.position
		direccion.y = 0
		if direccion.length() < 0.65:
			indice += 1
			continue
		cuerpo.velocity.x = direccion.normalized().x * 7
		cuerpo.velocity.z = direccion.normalized().z * 7
		cuerpo.velocity.y = -1 if cuerpo.is_on_floor() else cuerpo.velocity.y - 9.8 / 60
		cuerpo.move_and_slide()
		await physics_frame
		await process_frame
	comprobar(cuerpo.position.distance_to(destino) < 3, "Recorrido físico pueblo-campo sin atravesar edificios/árboles: " + str(cuerpo.position))
	cuerpo.free()

func probar_botin_y_mochila(jugador: CharacterBody3D) -> void:
	var punto := Vector3(-160,0,250)
	punto.y = terreno.data.get_height(punto)
	var datos := CatalogoRecursos.datos(CatalogoRecursos.Tipo.CARNE)
	var recurso := GeneradorObjetos.crear(datos.escena_mundo,mundo,punto+Vector3.UP,Vector3.ZERO,datos)
	await pasos(120)
	comprobar(recurso.position.y >= terreno.data.get_height(recurso.position)-0.2 and recurso.position.distance_to(punto) < 5,"Botín asentado en pendiente y lejos de la cámara.")
	jugador.position = punto + Vector3(0,0.2,1)
	jugador.velocity = Vector3.ZERO
	await pasos(30)
	jugador.agregar_item(datos)
	jugador.morir()
	await pasos(110)
	var mochilas := mundo.find_children("*", "StaticBody3D", true, false).filter(func(n): return n is MochilaMuerte)
	comprobar(mochilas.size() == 1, "Una mochila de muerte en la pendiente.")
	comprobar(not jugador.esta_muerto and jugador.position.distance_to(Vector3(-160,0,340)) < 2,"Reaparición en el pueblo.")
	if not mochilas.is_empty():
		var mochila = mochilas[0]
		comprobar(mochila.position.distance_to(punto) < 4,"Mochila accesible en el lugar de muerte.")
		jugador.position = mochila.position + Vector3(0,0,1)
		jugador.velocity = Vector3.ZERO
		await pasos(3)
		jugador.camera_3d.look_at(mochila.position,Vector3.UP)
		jugador.abrir_mochila_muerte(mochila)
		comprobar(mochila.recuperar(3,jugador),"Recuperación real del recurso desde cofre en pendiente.")
		jugador.cerrar_interfaz()
	jugador.position.y = jugador.transform_inicial.origin.y - jugador.profundidad_vacio - 1
	await pasos(110)
	comprobar(not jugador.esta_muerto and jugador.position.distance_to(Vector3(-160,0,340)) < 2,"Vacío y regreso al pueblo tras recuperar.")

func revisar_renderizado() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var camara := Camera3D.new()
	mundo.add_child(camara)
	camara.current = true
	var muestras: Array = []
	for punto in [Vector3(-160,20,375),Vector3(0,10,25),Vector3(110,40,125)]:
		camara.position = punto
		camara.look_at(punto + Vector3(0,-8,-25))
		await pasos(120)
		var tiempos: Array[float] = []
		var fisica: Array[float] = []
		var anterior := Time.get_ticks_usec()
		for i in range(180):
			await process_frame
			var ahora := Time.get_ticks_usec()
			tiempos.append((ahora - anterior) / 1000000.0)
			anterior = ahora
			fisica.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
		var media := 0.0
		var media_fisica := 0.0
		for valor in tiempos: media += valor
		for valor in fisica: media_fisica += valor
		tiempos.sort()
		var captura := ".godot/fase1-vista-%s.png" % muestras.size()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(captura)
		muestras.append({"camara":str(punto),"fps_media":tiempos.size()/media,"frame_p95_ms":tiempos[int(tiempos.size()*0.95)]*1000,"fisica_ms":media_fisica/fisica.size()*1000,"memoria_estatica_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576,"captura":captura})
	var informe := {"cpu":OS.get_processor_name(),"gpu":RenderingServer.get_video_adapter_name(),"resolucion":str(root.size),"render":RenderingServer.get_current_rendering_method(),"muestras":muestras}
	var archivo := FileAccess.open("res://.godot/fase1-rendimiento.json",FileAccess.WRITE)
	archivo.store_string(JSON.stringify(informe,"\t"))
	print("RENDIMIENTO ", JSON.stringify(informe))
