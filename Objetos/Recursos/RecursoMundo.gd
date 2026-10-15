class_name RecursoMundo
extends RigidBody3D

@export var tipo: CatalogoRecursos.Tipo = CatalogoRecursos.Tipo.CARNE
# El dinero perdido usa una sola instancia física que conserva su valor exacto.
@export_storage var cantidad: int = 1
