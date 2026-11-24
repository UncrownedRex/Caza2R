extends RefCounted

# Reloj monotónico de simulación compartido también por armas guardadas o en el suelo.
static var pausa_desde: int = -1
static var pausado_total: int = 0

static func ahora() -> int:
	return (Time.get_ticks_usec() if pausa_desde < 0 else pausa_desde) - pausado_total

static func pausar() -> void:
	if pausa_desde < 0:
		pausa_desde = Time.get_ticks_usec()

static func continuar() -> void:
	if pausa_desde >= 0:
		pausado_total += Time.get_ticks_usec() - pausa_desde
		pausa_desde = -1
