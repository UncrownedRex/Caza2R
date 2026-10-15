extends Node

## Canal global y deliberadamente pequeño para sonidos de juego que interesan a la IA.
## El radio se expresa en unidades 3D y cada criatura decide si reacciona al evento.
signal ruido_emitido(origen: Node3D, radio: float)


func emitir(origen: Node3D, radio: float) -> void:
	if origen != null and is_instance_valid(origen) and radio > 0.0:
		ruido_emitido.emit(origen, radio)
