extends Node
## Lee todos los números del juego desde config/numeros.cfg.
## Uso: Numeros.n("energia", "coste_punetazo")
## Si el archivo cambia mientras el juego está abierto, se recarga solo.
## En una versión exportada, un numeros.cfg junto al ejecutable tiene prioridad.

signal recargados

const RUTA := "res://config/numeros.cfg"

var _cfg := ConfigFile.new()
var _ruta_activa := RUTA
var _ultima_modificacion := 0
var _espera := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var junto_al_exe := OS.get_executable_path().get_base_dir().path_join("numeros.cfg")
	if not OS.has_feature("editor") and FileAccess.file_exists(junto_al_exe):
		_ruta_activa = junto_al_exe
	cargar()
	# Recargar al guardar el archivo es para ajustar números jugando desde
	# Godot; en el juego publicado no hace falta vigilarlo.
	set_process(OS.is_debug_build())


func cargar() -> void:
	var nuevo := ConfigFile.new()
	var err := nuevo.load(_ruta_activa)
	if err != OK:
		push_error("No se pudo leer %s (error %d)" % [_ruta_activa, err])
		return
	_cfg = nuevo
	_ultima_modificacion = FileAccess.get_modified_time(_ruta_activa)
	recargados.emit()


func _process(delta: float) -> void:
	_espera += delta / maxf(Engine.time_scale, 0.01)
	if _espera < 1.0:
		return
	_espera = 0.0
	var m := FileAccess.get_modified_time(_ruta_activa)
	if m != _ultima_modificacion and m != 0:
		cargar()


func n(seccion: String, clave: String) -> Variant:
	if not _cfg.has_section_key(seccion, clave):
		push_error("Falta el número [%s] %s en numeros.cfg" % [seccion, clave])
		return 0
	return _cfg.get_value(seccion, clave)


func f(seccion: String, clave: String) -> float:
	return float(n(seccion, clave))


func i(seccion: String, clave: String) -> int:
	return int(n(seccion, clave))


## Versión para navegador (o su prueba en PC con GUANTAZOS_WEB=1): usa los
## ajustes de [web].
func web() -> bool:
	return OS.has_feature("web") or OS.get_environment("GUANTAZOS_WEB") == "1"


func tiene(seccion: String, clave: String) -> bool:
	return _cfg.has_section_key(seccion, clave)


## Fija un valor solo en memoria (lo usan las pruebas).
func fijar(seccion: String, clave: String, valor: Variant) -> void:
	_cfg.set_value(seccion, clave, valor)
