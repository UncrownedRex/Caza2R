extends SceneTree
## Herramienta offline: volver a ejecutar después de editar terreno u obstáculos.

func _initialize() -> void:
	call_deferred("preparar")

func preparar() -> void:
	var mapa = load("res://Estructuras/Mapa/Mapa.tscn").instantiate()
	root.add_child(mapa)
	var resultados: Array[int] = []
	if not "--gigantes" in OS.get_cmdline_user_args():
		resultados.append(hornear(mapa, false))
	resultados.append(hornear(mapa, true))
	mapa.free()
	quit(0 if resultados.all(func(codigo: int) -> bool: return codigo == OK) else 1)


func hornear(mapa: Node3D, gigantes: bool) -> int:
	var terreno = mapa.get_node("Terrain3D")
	var fuente := NavigationMeshSourceGeometryData3D.new()
	var inicio := Time.get_ticks_msec()
	var caras: PackedVector3Array = terreno.generate_nav_mesh_source_geometry(AABB(Vector3(-512, -256, -512), Vector3(1024, 768, 1024)), false)
	fuente.add_faces(caras, Transform3D.IDENTITY)
	for forma in mapa.find_children("*", "CollisionShape3D", true, false):
		if forma.get_parent() is StaticBody3D and not forma.disabled and forma.shape != null:
			fuente.add_faces(forma.shape.get_debug_mesh().get_faces(), forma.global_transform)
	if not gigantes:
		for entrada in mapa.get_node("ColisionesVegetacion").collider_instances:
			fuente.add_faces(entrada.shape.get_debug_mesh().get_faces(), entrada.transform)
	var malla := NavigationMesh.new()
	malla.cell_size = 0.5
	malla.cell_height = 0.2
	malla.agent_radius = 1.0
	malla.agent_height = 2.0
	malla.agent_max_climb = 0.4
	malla.agent_max_slope = 45.0
	malla.region_min_size = 8.0
	malla.region_merge_size = 20.0
	if gigantes:
		# Los gigantes necesitan rutas más amplias y menos detalle de borde.
		malla.cell_size = 1.0
	NavigationServer3D.bake_from_source_geometry_data(malla, fuente)
	# Descartar islas desconectadas (copas, tejados y pequeños parches entre rocas).
	# Se conserva el componente transitable que contiene el pueblo.
	var padres: Array[int] = []
	var aristas := {}
	var semilla := 0
	var distancia := INF
	var vertices := malla.get_vertices()
	for i in range(malla.get_polygon_count()):
		padres.append(i)
		var poligono := malla.get_polygon(i)
		var centro := Vector3.ZERO
		for v in poligono: centro += vertices[v]
		centro /= poligono.size()
		if centro.distance_squared_to(Vector3(-160,0,340)) < distancia:
			distancia = centro.distance_squared_to(Vector3(-160,0,340))
			semilla = i
		for j in range(poligono.size()):
			var a := poligono[j]
			var b := poligono[(j+1)%poligono.size()]
			var clave := Vector2i(mini(a,b),maxi(a,b))
			if aristas.has(clave):
				padres[raiz(padres,i)] = raiz(padres,aristas[clave])
			else: aristas[clave] = i
	var grupo := raiz(padres,semilla)
	var poligonos: Array[PackedInt32Array] = []
	for i in range(malla.get_polygon_count()):
		if raiz(padres,i) == grupo: poligonos.append(malla.get_polygon(i))
	malla.clear_polygons()
	for poligono in poligonos: malla.add_polygon(poligono)
	var ruta := "res://Estructuras/Mapa/NavegacionGigantes.res" if gigantes else "res://Estructuras/Mapa/Navegacion.res"
	var resultado := ResourceSaver.save(malla, ruta)
	print("NAVEGACION caras=", caras.size() / 3, " poligonos=", malla.get_polygon_count(), " ms=", Time.get_ticks_msec() - inicio, " resultado=", resultado)
	return resultado if malla.get_polygon_count() > 0 else ERR_INVALID_DATA

func raiz(padres: Array[int], indice: int) -> int:
	while padres[indice] != indice:
		padres[indice] = padres[padres[indice]]
		indice = padres[indice]
	return indice
