# Basado en Oskar D. - Terrain3D Instance Collision Addon - MIT.
# Adaptado para Terrain3D 1.1 y Godot 4.7 (también Mono).
@tool
extends Node3D
class_name Terrain3DInstanceColliders

const CELL_SIZE: float = 32.0
const OWNER_META: StringName = &"caza2r_instance_collider_owner"

@export_category("Setup")
@export var terrain: Terrain3D
## Escena física alternativa por ID de Mesh Asset. No cambia el asset visual.
## Puede contener solo StaticBody3D y CollisionShape3D, en coordenadas del mesh.
@export var collider_scenes: Dictionary[int, PackedScene] = {}
## Exclusión explícita, incluso si la escena contiene formas físicas.
@export var excluded_asset_ids: Array[int] = []
## Por defecto se conservan las capas y máscaras de cada StaticBody3D original.
@export var use_scene_collision_filters: bool = true
@export_flags_3d_physics var collision_layer: int = 1
@export_flags_3d_physics var collision_mask: int = 1

@export_category("Options")
@export var on_ready: bool = true
@export var disable: bool = false
@export var debug_print: bool = false

## Recursos conservados mientras el servidor utiliza sus RID.
var collider_instances: Array[Dictionary] = []
var bodies: Array[RID] = []
var instance_counts: Dictionary[int, int] = {}
var _debug_instances: Array[RID] = []
var _debug_multimeshes: Array[MultiMesh] = []
var _debug_material: StandardMaterial3D
var _warnings: Dictionary = {}


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("ColisionesTerrain3D")
	if not Engine.is_editor_hint() and on_ready:
		generate_instance_collisions()


func _exit_tree() -> void:
	free_instance_collisions()


func _warn_once(key: String, message: String) -> void:
	if not _warnings.has(key):
		_warnings[key] = true
		push_warning("Terrain3DInstanceColliders: " + message)


## Una plantilla por forma, incluyendo todas las formas de cada cuerpo estático.
## Las escenas se inspeccionan fuera del árbol: no ejecutamos su _ready ni las duplicamos en el mapa.
func extract_collider_shapes() -> Dictionary[int, Array]:
	var templates: Dictionary[int, Array] = {}
	if not is_instance_valid(terrain) or terrain.assets == null:
		_warn_once("terrain", "Asigna un Terrain3D con Assets antes de generar colisiones.")
		return templates
	var assets := terrain.assets.mesh_list
	for index in range(assets.size()):
		var asset: Terrain3DMeshAsset = assets[index]
		if asset == null:
			_warn_once("asset_%s" % index, "Mesh Asset %s es nulo; se omite." % index)
			continue
		var id: int = asset.id
		if id in excluded_asset_ids or not asset.enabled:
			continue
		var scene: PackedScene = collider_scenes.get(id, asset.scene_file)
		if scene == null or not scene.can_instantiate():
			# Las texture cards generadas no tienen PackedScene por diseño.
			if asset.generated_type == Terrain3DMeshAsset.TYPE_NONE or collider_scenes.has(id):
				_warn_once("scene_%s" % id,
					"Asset %s (%s) sin PackedScene válida; asigna Scene File o Collider Scenes[%s] si necesita colisión." % [id, asset.name, id])
			elif debug_print:
				print("Terrain3D colisiones: asset generado %s (%s), sin colisión." % [id, asset.name])
			continue
		var scene_root := scene.instantiate()
		if scene_root == null:
			_warn_once("instantiate_%s" % id, "Asset %s (%s): no se pudo instanciar la escena; se omite." % [id, asset.name])
			continue
		var mesh := _find_reference_mesh(scene_root)
		var mesh_inverse := Transform3D.IDENTITY
		if mesh != null:
			var mesh_transform := _scene_transform(mesh)
			if not _valid_transform(mesh_transform):
				_warn_once("mesh_%s" % id, "Asset %s (%s): transformación del mesh inválida; se omite." % [id, asset.name])
				scene_root.free()
				continue
			# Terrain3D extrae el Mesh de LOD0 y descarta las transformaciones de sus nodos.
			# Expresar las formas en ese mismo espacio mantiene la alineación visual.
			mesh_inverse = mesh_transform.affine_inverse()
		var entries: Array = []
		_collect_shapes(scene_root, mesh_inverse, entries, id)
		scene_root.free()
		if not entries.is_empty():
			templates[id] = entries
		if debug_print:
			print("Terrain3D colisiones: asset %s (%s), %s formas." % [id, asset.name, entries.size()])
	return templates


func _find_reference_mesh(scene_root: Node) -> MeshInstance3D:
	# Mismo orden de selección que Terrain3DMeshAsset.set_scene_file en 1.1.
	var meshes := scene_root.find_children("*LOD?", "MeshInstance3D", true, false)
	if not meshes.is_empty():
		meshes.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name).right(1) < str(b.name).right(1))
	else:
		meshes = scene_root.find_children("*", "MeshInstance3D", true, false)
	if not meshes.is_empty():
		return meshes[0] as MeshInstance3D
	return scene_root as MeshInstance3D


func _scene_transform(node: Node) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current := node
	while current != null:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result


func _collect_shapes(node: Node, mesh_inverse: Transform3D, entries: Array, id: int) -> void:
	if node is CollisionShape3D:
		var collider := node as CollisionShape3D
		var body := collider.get_parent() as StaticBody3D
		if body != null and not collider.disabled:
			var shape := collider.shape
			var shape_transform := mesh_inverse * _scene_transform(collider)
			if not _valid_shape(shape) or not _valid_transform(shape_transform):
				_warn_once("shape_%s_%s" % [id, node.name], "Asset %s: forma %s vacía o inválida; se omite." % [id, node.name])
			else:
				var material := body.physics_material_override
				entries.append({
					"shape": shape,
					"transform": shape_transform,
					"layer": body.collision_layer if use_scene_collision_filters else collision_layer,
					"mask": body.collision_mask if use_scene_collision_filters else collision_mask,
					"priority": body.collision_priority,
					"friction": material.friction * (-1.0 if material.rough else 1.0) if material != null else 1.0,
					"bounce": material.bounce * (-1.0 if material.absorbent else 1.0) if material != null else 0.0,
				})
	for child in node.get_children():
		_collect_shapes(child, mesh_inverse, entries, id)


func _valid_shape(shape: Shape3D) -> bool:
	if shape == null:
		return false
	if shape is ConvexPolygonShape3D:
		if shape.points.size() < 4:
			return false
		for point in shape.points:
			if not point.is_finite():
				return false
	if shape is ConcavePolygonShape3D:
		var faces: PackedVector3Array = shape.get_faces()
		if faces.size() < 3 or faces.size() % 3 != 0:
			return false
		for point in faces:
			if not point.is_finite():
				return false
	if shape is HeightMapShape3D:
		return shape.map_data.size() == shape.map_width * shape.map_depth
	return shape.get_rid().is_valid()


func _valid_transform(value: Transform3D) -> bool:
	return value.is_finite() and absf(value.basis.determinant()) > 0.000000000000001


## Solo lee los datos persistidos. No depende del LOD, cámara ni MultiMeshes visibles.
func get_collider_shapes() -> void:
	collider_instances.clear()
	instance_counts.clear()
	var templates := extract_collider_shapes()
	if templates.is_empty() or terrain.data == null:
		return
	var seen: Dictionary = {}
	for region in terrain.data.get_regions_active():
		if region == null:
			continue
		for id: int in templates:
			var cells: Dictionary = region.instances.get(id, {})
			for cell in cells:
				var data: Variant = cells[cell]
				if not data is Array or data.is_empty() or not data[0] is Array:
					_warn_once("region_%s_%s" % [region.location, id], "Datos de instancias inválidos en región %s, asset %s; se omiten." % [region.location, id])
					continue
				for value: Variant in data[0]:
					if not value is Transform3D or not _valid_transform(value):
						_warn_once("transform_%s" % id, "Asset %s: instancia con transformación inválida; se omite." % id)
						continue
					var instance_transform: Transform3D = value
					instance_transform.origin = get_instance_global_position(region.location, instance_transform.origin)
					instance_counts[id] = instance_counts.get(id, 0) + 1
					for template: Dictionary in templates[id]:
						var entry := template.duplicate()
						entry["transform"] = instance_transform * template["transform"]
						if not _valid_transform(entry["transform"]):
							_warn_once("combined_%s" % id, "Asset %s: transformación final inválida; se omite." % id)
							continue
						var key: Array = [entry["shape"].get_rid(), entry["transform"], entry["layer"], entry["mask"], entry["priority"], entry["friction"], entry["bounce"]]
						if not seen.has(key):
							seen[key] = true
							collider_instances.append(entry)


func get_instance_global_position(region_location: Vector2i, position_in_region: Vector3) -> Vector3:
	var offset := Vector2(region_location) * terrain.region_size * terrain.vertex_spacing
	# Terrain3D 1.1 dibuja las regiones en espacio global, sin transformar su Node3D.
	return position_in_region + Vector3(offset.x, 0.0, offset.y)


## Regeneración idempotente. Cada celda de 32 m agrupa formas con iguales propiedades físicas.
func generate_instance_collisions(space: RID = RID()) -> void:
	free_instance_collisions()
	if Engine.is_editor_hint() or disable or not is_inside_tree():
		return
	if not is_instance_valid(terrain):
		_warn_once("terrain", "Asigna el nodo Terrain3D antes de generar colisiones.")
		return
	var previous_id: int = terrain.get_meta(OWNER_META, 0)
	if previous_id != 0 and is_instance_id_valid(previous_id) and previous_id != get_instance_id():
		_warn_once("duplicate", "Ya existe otro generador de colisiones para este Terrain3D; se evita duplicarlo.")
		return
	terrain.set_meta(OWNER_META, get_instance_id())
	var start := Time.get_ticks_usec()
	get_collider_shapes()
	if not space.is_valid():
		space = get_world_3d().space
	var groups: Dictionary = {}
	for entry in collider_instances:
		var world_transform: Transform3D = entry["transform"]
		var cell := Vector2i(floori(world_transform.origin.x / CELL_SIZE), floori(world_transform.origin.z / CELL_SIZE))
		var key: Array = [cell, entry["layer"], entry["mask"], entry["priority"], entry["friction"], entry["bounce"]]
		var body: RID
		var origin := Vector3(cell.x * CELL_SIZE, 0.0, cell.y * CELL_SIZE)
		if groups.has(key):
			body = groups[key]
		else:
			body = PhysicsServer3D.body_create()
			groups[key] = body
			bodies.append(body)
			PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
			PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, origin))
			PhysicsServer3D.body_set_collision_layer(body, entry["layer"])
			PhysicsServer3D.body_set_collision_mask(body, entry["mask"])
			PhysicsServer3D.body_set_collision_priority(body, entry["priority"])
			PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_FRICTION, entry["friction"])
			PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_BOUNCE, entry["bounce"])
			PhysicsServer3D.body_attach_object_instance_id(body, get_instance_id())
		world_transform.origin -= origin
		PhysicsServer3D.body_add_shape(body, entry["shape"].get_rid(), world_transform)
	# Asignar el espacio después de las formas evita reconstrucciones repetidas del broadphase.
	for body in bodies:
		PhysicsServer3D.body_set_space(body, space)
	for criatura in get_tree().get_nodes_in_group("PasoAmbiental"):
		configurar_excepciones(criatura, true)
	if get_tree().debug_collisions_hint:
		_create_debug_meshes()
	if debug_print:
		print("Terrain3D colisiones: %s formas, %s cuerpos, %.1f ms; instancias por asset: %s" % [collider_instances.size(), bodies.size(), (Time.get_ticks_usec() - start) / 1000.0, instance_counts])


## PhysicsServer3D no dibuja las formas automáticamente. Un MultiMesh por Shape3D
## permite ver las mismas transformaciones con Depurar > Formas de colisión visibles.
func _create_debug_meshes() -> void:
	var groups: Dictionary = {}
	for entry in collider_instances:
		var shape: Shape3D = entry["shape"]
		if not groups.has(shape):
			groups[shape] = []
		groups[shape].append(entry["transform"])
	_debug_material = StandardMaterial3D.new()
	_debug_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_debug_material.albedo_color = Color(0.0, 0.9, 0.8, 0.5)
	_debug_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for shape: Shape3D in groups:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = shape.get_debug_mesh()
		multimesh.instance_count = groups[shape].size()
		for i in range(multimesh.instance_count):
			multimesh.set_instance_transform(i, groups[shape][i])
		var instance := RenderingServer.instance_create()
		RenderingServer.instance_set_base(instance, multimesh.get_rid())
		RenderingServer.instance_set_scenario(instance, get_world_3d().scenario)
		RenderingServer.instance_geometry_set_material_override(instance, _debug_material.get_rid())
		_debug_multimeshes.append(multimesh)
		_debug_instances.append(instance)


func configurar_excepciones(cuerpo: PhysicsBody3D, habilitar: bool) -> void:
	for body in bodies:
		if habilitar:
			PhysicsServer3D.body_add_collision_exception(cuerpo.get_rid(), body)
		else:
			PhysicsServer3D.body_remove_collision_exception(cuerpo.get_rid(), body)


func free_instance_collisions() -> void:
	if is_inside_tree():
		for criatura in get_tree().get_nodes_in_group("PasoAmbiental"):
			configurar_excepciones(criatura, false)
	for instance in _debug_instances:
		RenderingServer.free_rid(instance)
	_debug_instances.clear()
	_debug_multimeshes.clear()
	_debug_material = null
	for body in bodies:
		PhysicsServer3D.free_rid(body)
	bodies.clear()
	collider_instances.clear()
	instance_counts.clear()
	if is_instance_valid(terrain) and terrain.get_meta(OWNER_META, 0) == get_instance_id():
		terrain.remove_meta(OWNER_META)
