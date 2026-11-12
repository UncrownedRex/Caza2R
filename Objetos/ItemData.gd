class_name ItemData
extends Resource

enum Categoria { GENERAL, ARMA_CUERPO_A_CUERPO, ARMA_DISTANCIA, CONSUMIBLE, RECURSO, MUNICION }

@export_group("Identidad y comercio")
@export var id_item: StringName = &""
@export var nombre: String = "Objeto"
@export_multiline var descripcion: String = ""
@export var categoria: Categoria = Categoria.GENERAL
@export_range(0.0, 1000.0, 0.01) var peso: float = 0.0:
	set(valor):
		peso = maxf(valor, 0.0) if is_finite(valor) else 0.0
		emit_changed()
@export_range(0, 1000000, 1) var precio: int = 0
@export_range(1, 999, 1) var maximo_pila: int = 1

@export_group("Representacion")
@export var icono: Texture2D
@export var escena_mundo: PackedScene # La escena RigidBody3D que se crea al tirar el objeto
@export_range(0.0, 1000.0, 0.5) var costo_stamina: float = 0.0

@export_group("Ajuste en la mano")
@export var posicion_mano: Vector3 = Vector3.ZERO
@export var rotacion_mano_grados: Vector3 = Vector3.ZERO
@export var escala_mano: Vector3 = Vector3.ONE


func admite_barra_rapida() -> bool:
	return categoria in [Categoria.GENERAL, Categoria.ARMA_CUERPO_A_CUERPO, Categoria.ARMA_DISTANCIA, Categoria.CONSUMIBLE]
