extends SceneTree

var comprobaciones: int = 0
var fallos: int = 0


func _initialize() -> void:
	_ejecutar.call_deferred()


func comprobar(condicion: bool, descripcion: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(descripcion)


func _ejecutar() -> void:
	var mundo := preload("res://tests/MundoPrueba.gd").crear()
	root.add_child(mundo)
	current_scene = mundo
	var jugador = mundo.get_node("Player")
	var venado = mundo.get_node("Venado")
	var triceratops = mundo.get_node("Triceratops")
	var rex = mundo.get_node("Rex")
	jugador.set_physics_process(false)
	venado.set_physics_process(false)
	triceratops.set_physics_process(false)
	rex.set_physics_process(false)
	await physics_frame

	for datos in [
		[venado, ["AnimalArmature|Idle", "AnimalArmature|Walk", "AnimalArmature|Gallop", "AnimalArmature|Eating", "AnimalArmature|Death"], Color(0.1, 0.75, 0.2, 1.0)],
		[triceratops, ["Armature|Triceratops_Idle", "Armature|Triceratops_Walk", "Armature|Triceratops_Run", "Armature|Triceratops_Attack", "Armature|Triceratops_Death"], Color(0.15, 0.45, 0.95, 1.0)],
		[rex, ["Armature|TRex_Idle", "Armature|TRex_Walk", "Armature|TRex_Run", "Armature|TRex_Attack", "Armature|TRex_Death"], Color(0.95, 0.8, 0.1, 1.0)]
	]:
		var criatura = datos[0]
		var animador: AnimationPlayer = criatura.get("animador")
		comprobar(animador != null, "%s debe encontrar su AnimationPlayer." % criatura.name)
		for animacion in datos[1]:
			comprobar(animador != null and animador.has_animation(animacion), "%s carece de %s." % [criatura.name, animacion])
		comprobar(criatura.get("color_barra_vida") == datos[2], "%s debe tener su color de categoría." % criatura.name)
		comprobar(criatura.get_node_or_null("AreaDeteccion/CollisionShapeDeteccion") != null, "%s debe tener un área de detección." % criatura.name)
		comprobar(criatura.get_node_or_null("NavigationAgent3D") != null, "%s debe tener navegación." % criatura.name)
		comprobar(criatura.get("barra_vida") != null, "%s debe mostrar una barra de vida." % criatura.name)

	jugador.global_position = Vector3(20, 0, 0)
	venado.global_position = Vector3(4, 0, 0)
	triceratops.global_position = Vector3(12, 0, 0)
	rex.global_position = Vector3.ZERO
	comprobar(rex._objetivo_mas_cercano() == venado, "El Rex debe elegir al venado cercano como presa.")
	triceratops._actualizar_objetivo(0.1)
	comprobar(triceratops.objetivo == null, "El Triceratops debe permanecer neutral ante un jugador cercano.")
	root.get_node("SistemaRuido").call("emitir", jugador, 8.0)
	comprobar(venado.get("_amenaza") == null, "El venado debe ignorar ruido fuera de alcance.")
	jugador.global_position = Vector3(6, 0, 0)
	root.get_node("SistemaRuido").call("emitir", jugador, 8.0)
	comprobar(venado.get("_amenaza") == jugador, "El venado debe huir al oír al jugador cerca.")
	venado._actualizar_comportamiento(0.1)
	comprobar(venado.velocity.x < 0.0, "La huida debe alejar al venado de la amenaza.")
	venado._amenaza = null
	venado._tiempo_huida = 0.0
	venado.probabilidad_comer = 1.0
	venado._en_deambulacion = true
	venado._destino_deambulacion = venado.global_position
	venado._actualizar_comportamiento(0.1)
	comprobar(venado._tiempo_comiendo > 0.0, "Al detenerse, el venado debe poder elegir comer.")
	venado._actualizar_comportamiento(0.1)
	comprobar(venado.animador.current_animation == "AnimalArmature|Eating", "El venado debe reproducir Eating mientras come.")
	venado.recibir_danio_desde(10.0, rex)
	comprobar(venado.get("_amenaza") == rex, "El venado herido debe huir del atacante real.")
	var aliado = load("res://Dinosaurios/Herviboros/Triceratops/Triceratops.tscn").instantiate()
	mundo.add_child(aliado)
	aliado.set_physics_process(false)
	aliado.global_position = triceratops.global_position + Vector3(4, 0, 0)
	triceratops.recibir_danio_desde(10.0, rex)
	comprobar(triceratops.objetivo == rex, "El Triceratops debe defenderse del Rex que lo atacó.")
	comprobar(aliado.objetivo == rex, "Un Triceratops cercano debe defender a la manada.")
	rex.global_position = Vector3(100, 0, 0)
	triceratops._actualizar_objetivo(0.1)
	comprobar(triceratops.objetivo == null, "El Triceratops debe abandonar a un atacante demasiado lejano.")
	rex.global_position = Vector3.ZERO
	venado.recibir_danio_desde(70.0, rex)
	jugador.global_position = Vector3(30, 0, 0)
	comprobar(rex._objetivo_mas_cercano() == triceratops, "El Rex debe descartar presas muertas.")

	mundo.queue_free()
	await process_frame
	print("Criaturas: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	root.get_node("Sesion").salir(1 if fallos else 0)
