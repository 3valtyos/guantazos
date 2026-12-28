extends "res://tests/prueba.gd"
## Cada efecto que pide el código tiene su archivo en audio/ (o variantes
## nombre_1, nombre_2...). Si falta, el juego no se rompe, pero no suena.


func _scripts(carpeta: String, lista: Array) -> void:
	var d := DirAccess.open(carpeta)
	for f in d.get_files():
		if f.ends_with(".gd"):
			lista.append(carpeta.path_join(f))
	for sub in d.get_directories():
		_scripts(carpeta.path_join(sub), lista)


func test_todos_los_efectos_existen() -> void:
	var lista := []
	_scripts("res://scripts", lista)
	var re := RegEx.new()
	re.compile("Sonido\\.efecto\\(\"([a-z_0-9]+)\"")
	var nombres := {}
	for ruta: String in lista:
		var texto := FileAccess.get_file_as_string(ruta)
		for m in re.search_all(texto):
			nombres[m.get_string(1)] = true
	comprobar(nombres.size() > 20, "encuentra los efectos en el código (%d)" % nombres.size())
	var faltan := []
	for n: String in nombres:
		if not (ResourceLoader.exists("res://audio/%s.wav" % n) or ResourceLoader.exists("res://audio/%s_1.wav" % n)):
			faltan.append(n)
	comprobar(faltan.is_empty(), "no falta ningún efecto %s" % str(faltan))


func test_musica_y_latidos() -> void:
	for n in ["musica_base", "musica_base_pelea", "latidos"]:
		var s: AudioStream = load("res://audio/%s.wav" % n)
		comprobar(s != null and s.get_length() > 0.5, "%s se carga" % n)
	var a: AudioStream = load("res://audio/musica_base.wav")
	var b: AudioStream = load("res://audio/musica_base_pelea.wav")
	casi(a.get_length(), b.get_length(), "la capa de pelea dura lo mismo que la base (van a la vez)")
