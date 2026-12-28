extends Node
## Herramienta de pruebas: guarda capturas de pantalla automáticamente.
## Uso: godot --path . -- --captura=C:/ruta/base --fotogramas=60,120 [--escena=...]
## Guarda <base>_<fotograma>.png y cierra el juego tras la última.

var _base := ""
var _fotogramas: Array[int] = []
var _cuenta := 0
var acciones := {}  ## fotograma -> Callable, para guiones de prueba


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build():
		set_process(false)  # el juego publicado no tiene herramientas de prueba
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captura="):
			_base = a.substr(10)
		elif a.begins_with("--fotogramas="):
			for s in a.substr(13).split(","):
				_fotogramas.append(int(s))
	if _base == "":
		set_process(false)


func activa() -> bool:
	return _base != ""


func argumento(nombre: String, defecto: String = "") -> String:
	if not OS.is_debug_build():
		return defecto
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + nombre + "="):
			return a.substr(nombre.length() + 3)
	return defecto


func _process(_d: float) -> void:
	_cuenta += 1
	if acciones.has(_cuenta):
		(acciones[_cuenta] as Callable).call()
	if _cuenta in _fotogramas:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%d.png" % [_base, _cuenta])
		print("[Captura] ", _base, "_", _cuenta)
		if _cuenta >= _fotogramas.max():
			get_tree().quit()
