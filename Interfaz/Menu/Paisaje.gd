extends Node3D

# Diorama de presentación. Todos los modelos son visuales y la geometría se construye una vez.
const PINO := preload("res://Assets/Naturaleza/Pino.glb")
const ARBOL := preload("res://Assets/Naturaleza/Arbol2.glb")
const ROCA := preload("res://Assets/Naturaleza/Roca1.glb")
const MURALLA := preload("res://Assets/Estructuras/Murallas.glb")
const CASA := preload("res://Assets/Estructuras/Casa1.glb")
var rng := RandomNumberGenerator.new()
const HIERBA := preload("res://Assets/Naturaleza/Pasto.glb")
const TEXTURA_PRADO := preload("res://Estructuras/Mapa/Texturas/Pasto/Poliigon_GrassPatchyGround_4585_BaseColor.jpg")
var medidas := {}
var partes := {}
var instancias := {}

func _ready() -> void:
	rng.seed = 47813
	_terreno()
	_colocar(MURALLA, 13, -35, 11.5, -0.18)
	_colocar(CASA, 5, -14, 4.2, -0.47)
	_colocar(CASA, 10, -18, 3.8, -0.30)
	for i in range(105):
		var z := rng.randf_range(-90, 10)
		var x := rng.randf_range(-65, 66)
		if absf(x - _camino(z)) < 4.8 or (z > -52 and z < -10 and x > 1 and x < 26):
			continue
		_colocar(PINO if i % 5 else ARBOL, x, z, rng.randf_range(4, 11), rng.randf_range(0, TAU))
	_colocar(PINO, 13.5, 0, 13.0, 0.2)
	_colocar(ARBOL, -12, 5, 13.0, 2.4)
	for i in range(18):
		var z := rng.randf_range(-25, 14)
		_colocar(ROCA, _camino(z) + rng.randf_range(3.0, 6.0) * (-1 if i % 2 else 1), z, rng.randf_range(0.3,1.15), rng.randf_range(0, TAU))

	for i in range(460):
		var z := rng.randf_range(-25,18)
		var x := rng.randf_range(-28,28)
		if absf(x - _camino(z)) > 2.5:
			_colocar(HIERBA, x, z, rng.randf_range(0.12,0.37), rng.randf_range(0,TAU))
	for malla: Mesh in instancias:
		var lote := MultiMesh.new()
		lote.transform_format = MultiMesh.TRANSFORM_3D
		lote.mesh = malla
		lote.instance_count = instancias[malla].size()
		for i in lote.instance_count:
			lote.set_instance_transform(i, instancias[malla][i])
		var visible := MultiMeshInstance3D.new()
		visible.multimesh = lote
		add_child(visible)
	instancias.clear()
	partes.clear()
	medidas.clear()

func _camino(z: float) -> float:
	return 3.0 + 4.5 * sin(z * 0.072 + 0.35)

func _altura(x: float, z: float) -> float:
	var prado := 0.65 * sin(x*0.11 + z*0.07) + 0.46 * cos(z*0.19 - x*0.05)
	var loma := 4.2 * exp(-Vector2((x-13.0)/19.0,(z+35.0)/17.0).length_squared())
	var montes := smoothstep(62.0, 116.0, -z) * (19 + 9 * sin(x*0.055 + z*0.02) + 6 * cos(x*0.11 - z*0.055))
	return prado + loma + montes

func _terreno() -> void:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	material.albedo_texture = TEXTURA_PRADO
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	superficie.set_material(material)
	for i in range(-52, 52):
		for j in range(-68, 11):
			var x := i * 2.0
			var z := j * 2.0
			var color := Color("#95a176")
			color = color.lerp(Color("#4e6865"), smoothstep(50.0, 100.0, -z))
			color = color.lightened(rng.randf_range(0.0, 0.045))
			for esquina: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var vx := x + esquina.x*2
				var vz := z + esquina.y*2
				superficie.set_uv(Vector2(vx,vz) * 0.27)
				superficie.set_color(color.lerp(Color("#ceb996"), 1.0 - smoothstep(1.0, 3.4, absf(vx-_camino(vz)))))
				superficie.add_vertex(Vector3(vx, _altura(vx,vz), vz))
	superficie.generate_normals()
	superficie.index()
	var prado := MeshInstance3D.new()
	prado.mesh = superficie.commit()
	add_child(prado)

func _colocar(escena: PackedScene, x: float, z: float, altura: float, giro: float) -> void:
	if not medidas.has(escena):
		var objeto := escena.instantiate() as Node3D
		partes[escena] = []
		var limites := AABB()
		for parte: MeshInstance3D in objeto.find_children("*", "MeshInstance3D", true, false):
			var tr := parte.transform
			var padre := parte.get_parent()
			while padre != objeto:
				tr = padre.transform * tr
				padre = padre.get_parent()
			partes[escena].append([parte.mesh, tr])
			var caja: AABB = tr * parte.get_aabb()
			limites = caja if not limites.has_volume() else limites.merge(caja)
		medidas[escena] = limites
		objeto.free()
	var caja: AABB = medidas[escena]
	var factor := altura / maxf(caja.size.y, 0.01)
	var base := Vector3(caja.get_center().x, caja.position.y, caja.get_center().z)
	var orientacion := Basis(Vector3.UP, giro).scaled(Vector3.ONE * factor)
	var hundir := 0.95 if escena == MURALLA else minf(0.10, altura*0.12)
	var tr := Transform3D(orientacion, Vector3(x, _altura(x,z)-hundir, z) - orientacion * base)
	# Los edificios importados incluyen nodos de esqueleto y materiales propios.
	if escena == MURALLA or escena == CASA:
		var edificio := escena.instantiate() as Node3D
		edificio.transform = tr
		edificio.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(edificio)
		return
	for parte in partes[escena]:
		if not instancias.has(parte[0]):
			instancias[parte[0]] = []
		instancias[parte[0]].append(tr * parte[1])
