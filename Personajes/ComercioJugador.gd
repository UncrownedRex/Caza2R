extends Node

signal transaccion_completada(venta: bool, importe: int)

@onready var jugador: CharacterBody3D = get_parent()
var procesando: bool = false
var _ultima_solicitud: int = 0
var _proxima_operacion: int = 0


func cantidad_recurso(id: StringName) -> int:
	var total := 0
	for item in jugador.inventario.items:
		if item != null and item.categoria == ItemData.Categoria.RECURSO and item.id_item == id:
			total += 1
	return total


func operar(comerciante: Comerciante, id: StringName, cantidad: int, venta: bool, solicitud: int) -> String:
	# El cerrojo pertenece al jugador: cubre ambos puestos y callbacks de señales.
	if procesando or solicitud <= _ultima_solicitud:
		return "Solicitud ya procesada."
	_ultima_solicitud = solicitud
	if Time.get_ticks_msec() < _proxima_operacion:
		return "Espera un momento antes de otra operación."
	if not is_instance_valid(comerciante) or not comerciante.esta_al_alcance(jugador) or jugador.esta_muerto:
		return "El comerciante está fuera de alcance."
	if jugador.interfaz_activa != jugador.ui_comercio or jugador.ui_comercio.comerciante != comerciante:
		return "Abre el puesto antes de comerciar."
	procesando = true
	var error := _vender(comerciante.catalogo, id, cantidad) if venta else _comprar(comerciante.catalogo, id, cantidad)
	if error.is_empty():
		_proxima_operacion = Time.get_ticks_msec() + 300
		if venta:
			comerciante.recibir_venta(id)
		get_node("/root/AudioMundo").efecto(&"venta" if venta else &"moneda")
	procesando = false
	return error


func _comprar(catalogo: CatalogoComercial, id: StringName, cantidad: int) -> String:
	var oferta := catalogo.oferta(id)
	if oferta == null or cantidad != 1 or oferta.precio() <= 0 or oferta.precio() > 1000000:
		return "Artículo o precio inválido."
	var precio := oferta.precio()
	if jugador.dinero < precio:
		return "Dinero insuficiente."
	if oferta.es_municion():
		var categoria := oferta.categoria_municion
		if oferta.cantidad_municion <= 0 or jugador.municion.maximo(categoria) - jugador.municion.obtener(categoria) < oferta.cantidad_municion:
			return "No cabe el paquete completo en la reserva de munición."
		# Sin await ni señales hasta completar ambos lados de la operación.
		jugador.municion.set_block_signals(true)
		jugador.municion.agregar(categoria, oferta.cantidad_municion)
		jugador.dinero -= precio
		jugador.municion.set_block_signals(false)
		jugador.municion.reserva_cambiada.emit(categoria, jugador.municion.obtener(categoria))
	else:
		var item := oferta.item
		if item == null or item.escena_mundo == null:
			return "Artículo inválido."
		var rechazo: String = jugador.inventario.mensaje_rechazo(item)
		if not rechazo.is_empty():
			return rechazo
		jugador.inventario.set_block_signals(true)
		var indice: int = jugador.inventario.agregar_item(item)
		if indice < 0:
			jugador.inventario.set_block_signals(false)
			return "No se pudo incorporar el artículo."
		jugador.dinero -= precio
		jugador.inventario.set_block_signals(false)
		jugador.inventario.notificar_cambios()
	transaccion_completada.emit(false, precio)
	return ""


func _vender(catalogo: CatalogoComercial, id: StringName, cantidad: int) -> String:
	var recurso := catalogo.recurso_vendible(id)
	var precio := catalogo.precio_venta(recurso) if recurso != null else 0
	if precio <= 0 or precio > 1000000 or cantidad < 1 or cantidad > 23:
		return "Recurso, cantidad o precio inválido."
	var indices: Array[int] = []
	for indice in range(jugador.inventario.items.size()):
		var item: ItemData = jugador.inventario.obtener_item(indice)
		if item != null and item.categoria == ItemData.Categoria.RECURSO and item.id_item == id:
			indices.append(indice)
	if indices.size() < cantidad:
		return "No tienes suficientes unidades de ese recurso."
	var importe := precio * cantidad
	if jugador.dinero > 9223372036854775807 - importe:
		return "El saldo no admite esa cantidad."
	jugador.inventario.set_block_signals(true)
	for indice in indices.slice(0, cantidad):
		jugador.inventario.quitar_item(indice)
	jugador.dinero += importe
	jugador.inventario.set_block_signals(false)
	jugador.inventario.notificar_cambios()
	transaccion_completada.emit(true, importe)
	return ""
