extends SceneTree

class JugadorPrueba extends CharacterBody3D:
	var esta_muerto: bool = false
	var vida: float = 100.0
	var impactos: int = 0

	func recibir_danio(cantidad: float) -> void:
		vida -= cantidad
		impactos += 1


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
	var arana := load("res://Enemigos/Arana/Arana.tscn").instantiate() as Enemigo
	root.add_child(arana)
	await physics_frame
	comprobar(arana.vida_maxima == 500.0 and arana.vida_actual == 500.0, "La araña debe comenzar con 500 puntos de vida.")
	comprobar(arana.dano_ataque == 15.0 and arana.alcance_ataque > 0.0, "La araña debe configurar un ataque cuerpo a cuerpo de 15 de daño.")
	comprobar(arana.distancia_vision == 30.0 and arana.distancia_oido == 17.5 and arana.limite_persecucion == 45.0, "La araña debe percibir y perseguir a 2.5 veces su rango anterior.")
	comprobar(arana.get_node_or_null("AreaDeteccion/CollisionShape3D") != null, "La araña debe disponer de un Area3D para la percepción.")
	comprobar(arana.agente_navegacion != null and arana.radio_deambulacion >= 30.0, "La araña debe incluir navegación y un radio amplio de deambulación.")
	comprobar(arana.barra_vida != null and is_equal_approx(float(arana.barra_vida.get("porcentaje")), 1.0), "La araña debe mostrar una barra de vida llena.")
	comprobar(arana.animador != null, "La escena debe resolver el AnimationPlayer del GLB sin modificarlo.")
	for animacion in [EnemigoArana.ANIMACION_QUIETO, EnemigoArana.ANIMACION_CAMINAR, EnemigoArana.ANIMACION_ATACAR, EnemigoArana.ANIMACION_MORIR]:
		comprobar(arana.animador != null and arana.animador.has_animation(animacion), "Falta la animación propia de araña: %s." % animacion)
	var jugador := JugadorPrueba.new()
	jugador.add_to_group("Jugador")
	root.add_child(jugador)
	jugador.global_position = Vector3(0, 0, -1.0)
	arana.global_position = Vector3.ZERO
	arana.objetivo = jugador
	arana._aplicar_ataque()
	comprobar(jugador.vida == 85.0 and jugador.impactos == 1, "Un ataque cuerpo a cuerpo debe causar 15 puntos una sola vez.")
	jugador.global_position = Vector3(0, 0, -15.0)
	arana._actualizar_comportamiento()
	comprobar(arana.estado == Enemigo.Estado.PERSIGUIENDO and arana.velocity.length() > 0.0, "Fuera del alcance, la araña debe caminar hacia el jugador.")
	arana.objetivo = null
	arana.global_position = arana.punto_origen
	arana._actualizar_comportamiento()
	comprobar(arana.estado == Enemigo.Estado.DEAMBULANDO and arana.velocity.length() > 0.0, "Sin objetivo, la araña debe elegir y recorrer un destino aleatorio.")
	arana.global_position = arana._destino_deambulacion
	arana._actualizar_comportamiento()
	comprobar(arana.estado == Enemigo.Estado.INACTIVO and arana._espera_deambulacion_restante > 0.0, "Al llegar a su destino, la araña debe quedarse quieta antes de volver a deambular.")
	arana._destino_deambulacion = arana.global_position + Vector3(4, 0, 0)
	arana.velocity = Vector3(1, 0, 0)
	arana._invertir_deambulacion()
	comprobar(arana._destino_deambulacion.x < arana.global_position.x, "Una colisión durante la deambulación debe invertir el destino de la araña.")
	arana.global_position = arana.punto_origen
	jugador.global_position = arana.punto_origen + Vector3(arana.limite_persecucion + 1.0, 0, 0)
	arana.objetivo = jugador
	arana._actualizar_objetivo(0.1)
	comprobar(arana.objetivo == null, "La araña debe abandonar la persecución al superar su límite configurado.")
	arana.global_position = arana.punto_origen + Vector3(3, 0, 0)
	arana._actualizar_comportamiento(0.5)
	comprobar(arana.estado == Enemigo.Estado.REGRESANDO and arana.velocity.x < 0.0, "Al perder al jugador debe regresar a su punto de origen.")
	arana.global_position = arana.punto_origen
	arana._actualizar_comportamiento(0.1)
	comprobar(arana.estado != Enemigo.Estado.REGRESANDO, "Al llegar al origen debe volver a deambular.")
	arana.recibir_danio(20.0)
	comprobar(arana.vida_actual == 480.0, "Cada impacto debe restar una sola vez su daño a la vida de la araña.")
	comprobar(is_equal_approx(float(arana.barra_vida.get("porcentaje")), 0.96), "La barra debe reflejar proporcionalmente la vida restante.")
	arana.recibir_danio(480.0)
	comprobar(arana.estado == Enemigo.Estado.MUERTO and arana.vida_actual == 0.0, "Al llegar a cero, la araña debe quedar muerta.")
	arana.queue_free()
	jugador.queue_free()
	await process_frame
	var mundo := load("res://Mapa/main.tscn").instantiate() as Node3D
	root.add_child(mundo)
	current_scene = mundo
	await physics_frame
	comprobar(mundo.get_node_or_null("NavigationRegion3D") != null, "El mapa debe aportar una región navegable al enemigo.")
	var jugador_real = mundo.get_node("Player")
	var arana_real := mundo.get_node("Arana") as Enemigo
	jugador_real.set_physics_process(false)
	arana_real.set_physics_process(false)
	# El origen del modelo está delante de su cápsula principal; esta posición
	# deja su collider físico dentro del volumen del golpe, no solo su mesh.
	arana_real.global_position = jugador_real.global_position + Vector3(0, 0, 0.3)
	await physics_frame
	jugador_real.agregar_item(load("res://Objetos/Bat/item_bat.tres"))
	jugador_real.usar_item_equipado()
	jugador_real._physics_process(0.4)
	comprobar(arana_real.vida_actual == 480.0, "El golpe del bate debe impactar los colliders físicos de la araña una sola vez.")
	var numeros_danio := get_nodes_in_group("NumerosDanio")
	comprobar(numeros_danio.size() == 1 and (numeros_danio[0] as Label).text == "20" and numeros_danio[0].get_parent() == jugador_real.hud.numeros_danio, "Un daño confirmado debe mostrar brevemente su número en el HUD.")
	mundo.queue_free()
	await process_frame
	print("Enemigos: %d comprobaciones, %d fallos." % [comprobaciones, fallos])
	quit(1 if fallos else 0)
