class_name ArmaFuegoData
extends ItemData

enum CategoriaMunicion { TIRADOR, ASALTO, ESCOPETA, PISTOLA }

@export_group("Disparo inmediato")
@export_range(0.0, 10000.0, 1.0) var danio: float = 25.0
@export_range(0.1, 1000.0, 0.1) var alcance: float = 100.0
@export_range(1, 999, 1) var capacidad_cargador: int = 8
@export var categoria_municion: CategoriaMunicion = CategoriaMunicion.PISTOLA
@export_storage var municion_actual: int = 0
@export_range(0.0, 10.0, 0.01) var tiempo_entre_disparos: float = 0.35
@export_range(0.1, 10.0, 0.1) var tiempo_recarga: float = 1.2
@export var animacion_disparo: StringName = &"CharacterArmature|Idle_Gun_Shoot"
@export_flags_3d_physics var mascara_impacto: int = 1
@export var punto_empunadura: Vector3 = Vector3.ZERO

# Estado de uso de este ejemplar; el inventario conserva su recurso al cambiar de slot.
@export_storage var proximo_disparo_usec: int = 0
@export_storage var recarga_hasta_usec: int = 0
@export_storage var cartuchos_recargando: int = 0


func actualizar_recarga() -> bool:
	if recarga_hasta_usec == 0 or Time.get_ticks_usec() < recarga_hasta_usec:
		return false
	recarga_hasta_usec = 0
	municion_actual = mini(capacidad_cargador, municion_actual + cartuchos_recargando)
	cartuchos_recargando = 0
	return true


func esta_recargando() -> bool:
	actualizar_recarga()
	return recarga_hasta_usec > 0


func iniciar_recarga(reserva: MunicionJugador) -> bool:
	actualizar_recarga()
	if reserva == null or recarga_hasta_usec > 0 or municion_actual >= capacidad_cargador:
		return false
	cartuchos_recargando = reserva.consumir(categoria_municion, capacidad_cargador - municion_actual)
	if cartuchos_recargando <= 0:
		return false
	recarga_hasta_usec = Time.get_ticks_usec() + int(tiempo_recarga * 1000000.0)
	return true


func puede_disparar() -> bool:
	actualizar_recarga()
	return recarga_hasta_usec == 0 and municion_actual > 0 and Time.get_ticks_usec() >= proximo_disparo_usec


func registrar_disparo() -> void:
	municion_actual -= 1
	proximo_disparo_usec = Time.get_ticks_usec() + int(tiempo_entre_disparos * 1000000.0)
