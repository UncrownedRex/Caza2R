extends SceneTree

const GENERATOR = preload("res://Estructuras/Mapa/Terrain3DInstanceColliders.gd")
var comprobaciones: int = 0
var fallos: int = 0


func _initialize() -> void:
	_ejecutar.call_deferred()


func comprobar(condition: bool, description: String) -> void:
	comprobaciones += 1
	if not condition:
		fallos += 1
		push_error(description)


func _ejecutar() -> void:
	if not (GENERATOR as Script).can_instantiate():
		push_error("No se pudo compilar Terrain3DInstanceColliders.")
		quit(1)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 100, 0)
	camera.current = true
	await _probar_mapa()
	await _probar_escena_anidada()
	camera.free()
	print("Terrain3D colisiones: %s comprobaciones, %s fallos." % [comprobaciones, fallos])
	quit(0 if fallos == 0 else 1)


func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	return root.world_3d.direct_space_state.intersect_ray(query)


func _probar_mapa() -> void:
	var hashes := {}
	for file in DirAccess.get_files_at("res://Estructuras/Mapa/DataMap"):
		hashes[file] = FileAccess.get_sha256("res://Estructuras/Mapa/DataMap/" + file)
	var map := load("res://Estructuras/Mapa/Mapa.tscn").instantiate() as Node3D
	root.add_child(map)
	var terrain: Terrain3D = map.get_node("Terrain3D")
	var generator: Terrain3DInstanceColliders = map.get_node("ColisionesVegetacion")
	var templates := generator.extract_collider_shapes()
	comprobar(terrain.get_version() == "1.1.0", "Prueba dirigida a Terrain3D 1.1.0; revisar API si se actualiza.")
	for id in [0, 1, 2, 3, 8, 9, 10, 11, 12]:
		comprobar(templates.has(id), "El asset físico %s debe proporcionar sus formas." % id)
	for id in [4, 5, 6, 7, 13, 14]:
		comprobar(not templates.has(id), "El asset decorativo %s no debe generar colisiones." % id)
	comprobar(templates[8].size() == 2 and templates[10].size() == 2, "Conservar las dos formas de Roca1 y Roca3.")
	comprobar(terrain.assets.resource_path == "res://Estructuras/Mapa/TerrainAssets.tres", "Assets debe ser externo para free_editor_textures.")
	for asset in terrain.assets.texture_list:
		for texture: Texture2D in [asset.albedo_texture, asset.normal_texture]:
			comprobar(texture != null and texture.get_image().has_mipmaps(), "Albedo y normal %s deben tener mipmaps." % asset.id)
			comprobar(not texture.resource_path.contains("::"), "Las texturas deben enlazarse desde archivos.")
	var expected: int = 0
	var total_instances: int = 0
	for region in terrain.data.get_regions_active():
		for id in region.instances:
			for cell in region.instances[id]:
				var count: int = region.instances[id][cell][0].size()
				total_instances += count
				if templates.has(id):
					expected += count * templates[id].size()
	comprobar(generator.collider_instances.size() == expected, "Cada instancia debe conservar todas sus formas, sin pérdidas ni duplicación.")
	comprobar(generator.get_child_count() == 0, "El generador no debe añadir nodos por instancia.")
	comprobar(generator.instance_counts.size() == 8, "Los ocho tipos físicos colocados, incluido Cactus, deben generar cuerpos.")
	var count_server: int = 0
	for body in generator.bodies:
		count_server += PhysicsServer3D.body_get_shape_count(body)
	comprobar(count_server == expected, "Todas las formas deben estar realmente en PhysicsServer3D.")
	print("MAPA: %s instancias totales, %s formas físicas, %s cuerpos agrupados." % [total_instances, expected, generator.bodies.size()])
	await physics_frame
	await physics_frame
	# Consultas sobre las formas originales distribuidas en el mapa real.
	for id in [0, 1, 3, 8, 9, 10, 11, 12]:
		var rid: RID = templates[id][0]["shape"].get_rid()
		for entry in generator.collider_instances:
			if entry["shape"].get_rid() == rid:
				var xf: Transform3D = entry["transform"]
				var hit := _ray(xf * Vector3(-4, 0, 0), xf * Vector3(4, 0, 0), 1)
				# En pendientes, el suelo puede ocultar el primer cactus elegido.
				# Esta consulta verifica la instancia; el apoyo en suelo tiene pruebas propias.
				if hit.get("collider") == terrain:
					var query := PhysicsRayQueryParameters3D.create(xf * Vector3(-4, 0, 0), xf * Vector3(4, 0, 0), 1)
					query.exclude = [hit.rid]
					hit = root.world_3d.direct_space_state.intersect_ray(query)
				comprobar(hit.get("collider") == generator, "El rayo debe chocar con la instancia física del asset %s: %s." % [id, hit])
				break
	var old_count: int = generator.collider_instances.size()
	var old_bodies: int = generator.bodies.size()
	debug_collisions_hint = true
	generator.generate_instance_collisions()
	comprobar(generator.collider_instances.size() == old_count and generator.bodies.size() == old_bodies, "Regenerar debe reemplazar los cuerpos sin duplicarlos.")
	var debug_count: int = 0
	for mm in generator._debug_multimeshes:
		debug_count += mm.instance_count
	comprobar(debug_count == expected, "El dibujo de depuración debe representar todas las formas.")
	comprobar(generator._debug_instances.size() < 20, "Agrupar también el dibujo de depuración por forma.")
	var duplicate := GENERATOR.new() as Terrain3DInstanceColliders
	duplicate.terrain = terrain
	duplicate.on_ready = false
	root.add_child(duplicate)
	duplicate.generate_instance_collisions()
	comprobar(duplicate.bodies.is_empty(), "Un segundo generador sobre el mismo Terrain3D no debe duplicar colisiones.")
	duplicate.free()
	generator.free_instance_collisions()
	comprobar(generator.bodies.is_empty() and generator._debug_instances.is_empty(), "Liberar debe retirar RID físicos y visuales.")
	debug_collisions_hint = false
	generator.generate_instance_collisions()
	comprobar(generator._debug_instances.is_empty(), "Sin depuración no se crean objetos de dibujo.")
	map.free()
	await physics_frame
	for file in hashes:
		comprobar(FileAccess.get_sha256("res://Estructuras/Mapa/DataMap/" + file) == hashes[file], "Conservar los datos persistidos de la región " + file)


func _pack(scene_root: Node) -> PackedScene:
	var pending: Array[Node] = [scene_root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children():
			child.owner = scene_root
			pending.append(child)
	var scene := PackedScene.new()
	comprobar(scene.pack(scene_root) == OK, "Empaquetar escena de prueba.")
	scene_root.free()
	return scene


func _probar_escena_anidada() -> void:
	var scene_root := Node3D.new()
	scene_root.transform = Transform3D(Basis(Vector3.UP, 0.2).scaled(Vector3.ONE * 1.2), Vector3(7, 1, 0))
	var mesh := MeshInstance3D.new()
	mesh.name = "VisualLOD0"
	mesh.mesh = BoxMesh.new()
	mesh.transform = Transform3D(Basis(Vector3.UP, 0.15).scaled(Vector3.ONE * 1.25), Vector3(3, 0, 0))
	scene_root.add_child(mesh)
	var static_body := StaticBody3D.new()
	static_body.collision_layer = 4
	static_body.collision_mask = 8
	static_body.transform = Transform3D(Basis(Vector3.FORWARD, 0.2), Vector3(0, 2, 1))
	scene_root.add_child(static_body)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.transform = Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3(0.5, 1, 2)), Vector3(1, 0, 0))
	static_body.add_child(shape)
	var relative := mesh.transform.affine_inverse() * static_body.transform * shape.transform
	var disabled := CollisionShape3D.new()
	disabled.shape = SphereShape3D.new()
	disabled.disabled = true
	static_body.add_child(disabled)
	var empty := CollisionShape3D.new()
	static_body.add_child(empty)
	var packed := _pack(scene_root)
	var terrain := Terrain3D.new()
	terrain.free_editor_textures = false # Catálogo sintético en memoria, nunca se guarda.
	terrain.region_size = 256
	terrain.vertex_spacing = 1.75
	terrain.assets = Terrain3DAssets.new()
	var asset := Terrain3DMeshAsset.new()
	asset.scene_file = packed
	terrain.assets.set_mesh_asset(0, asset)
	terrain.assets.set_mesh_asset(1, Terrain3DMeshAsset.new()) # Tarjeta generada, sin escena.
	terrain.assets.set_mesh_asset(2, Terrain3DMeshAsset.new())
	root.add_child(terrain)
	var region: Terrain3DRegion = terrain.data.add_region_blank(Vector2i(-1, 1), false)
	var instance_xf := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 2), Vector3(30, 100, 20))
	var override_xf := Transform3D(Basis.IDENTITY, Vector3(60, 100, 20))
	var zero := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	region.instances = {
		0: {Vector2i.ZERO: [[instance_xf, instance_xf, zero], PackedColorArray(), true]},
		1: {Vector2i.ZERO: [[override_xf], PackedColorArray(), true]},
		2: {Vector2i.ZERO: [[override_xf], PackedColorArray(), true]},
	}
	var override_root := StaticBody3D.new()
	var override_shape := CollisionShape3D.new()
	override_shape.shape = BoxShape3D.new()
	override_root.add_child(override_shape)
	var override_scene := _pack(override_root)
	var generator := GENERATOR.new() as Terrain3DInstanceColliders
	generator.terrain = terrain
	generator.on_ready = false
	generator.collider_scenes[1] = override_scene
	root.add_child(generator)
	generator.generate_instance_collisions()
	comprobar(generator.collider_instances.size() == 2, "Deduplicar transformaciones iguales, omitir forma vacía/desactivada y escala cero, admitir override sin mesh.")
	var xf := instance_xf
	xf.origin += Vector3(-448, 0, 448) # Región de 256 vértices, spacing 1.75.
	xf *= relative
	comprobar(generator.collider_instances[0]["transform"].is_equal_approx(xf), "Conservar jerarquía, rotaciones, escala y offset de región.")
	var layer4: bool = false
	for body in generator.bodies:
		if PhysicsServer3D.body_get_collision_layer(body) == 4:
			layer4 = PhysicsServer3D.body_get_collision_mask(body) == 8
	comprobar(layer4, "Conservar layer y mask del StaticBody3D anidado.")
	await physics_frame
	await physics_frame
	var from := xf * Vector3(-3, 0, 0)
	var to := xf * Vector3(3, 0, 0)
	var hit := _ray(from, to, 4)
	comprobar(hit.get("collider") == generator, "La forma transformada debe ser detectable por un rayo real.")
	if not hit.is_empty():
		comprobar(hit["position"].distance_to(xf * Vector3(-0.5, 0, 0)) < 0.04, "La superficie física debe respetar escala y rotación completas.")
	comprobar(_ray(from, to, 2).is_empty(), "El filtro del rayo debe excluir la capa física.")
	# Barrido con un CharacterBody3D con el mismo radio del personaje.
	var character := CharacterBody3D.new()
	character.collision_layer = 8
	character.collision_mask = 4
	var character_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.3
	character_shape.shape = sphere
	character.add_child(character_shape)
	root.add_child(character)
	character.position = from
	await physics_frame
	var collision := character.move_and_collide(to - from)
	comprobar(collision != null and collision.get_collider() == generator, "El personaje debe quedar bloqueado por el obstáculo.")
	character.free()
	var override_world := override_xf.origin + Vector3(-448, 0, 448)
	comprobar(_ray(override_world + Vector3(-2, 0, 0), override_world + Vector3(2, 0, 0), 1).get("collider") == generator, "Una escena física explícita debe funcionar para un asset sin PackedScene.")
	generator.collider_scenes[1] = PackedScene.new()
	generator.generate_instance_collisions()
	comprobar(generator.collider_instances.size() == 1, "Una PackedScene vacía debe omitirse con advertencia sin interrumpir los demás assets.")
	generator.collider_scenes[1] = override_scene
	generator.excluded_asset_ids = [0, 1]
	generator.generate_instance_collisions()
	comprobar(generator.bodies.is_empty(), "La exclusión explícita debe omitir assets con colisión.")
	generator.excluded_asset_ids = []
	generator.use_scene_collision_filters = false
	generator.collision_layer = 16
	generator.collision_mask = 32
	generator.generate_instance_collisions()
	for body in generator.bodies:
		comprobar(PhysicsServer3D.body_get_collision_layer(body) == 16 and PhysicsServer3D.body_get_collision_mask(body) == 32, "Permitir filtros globales explícitos.")
	generator.disable = true
	generator.generate_instance_collisions()
	comprobar(generator.bodies.is_empty(), "Disable debe liberar las colisiones al regenerar.")
	generator.disable = false
	generator.generate_instance_collisions()
	generator.free()
	await physics_frame
	await physics_frame
	comprobar(_ray(from, to, 16).is_empty(), "Eliminar el generador debe retirar los cuerpos del mundo físico.")
	terrain.free()
	await process_frame
