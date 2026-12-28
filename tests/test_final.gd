extends "res://tests/prueba.gd"
## Fin del juego: curva de dificultad, estadísticas y apodos de la clasificación.

const ORDEN_BARRIOS := ["borrachos", "obras", "playa", "futbolero", "jubilados", "cayetano", "fantasma", "superheroes", "rico"]


func test_la_dificultad_nunca_baja() -> void:
	var antes := {"aviso": 99.0, "golpes_seguidos": 0, "atacan_por_turnos": 0, "tecnicas_jefe": 0, "descanso": 99.0}
	for b: String in ORDEN_BARRIOS:
		var s := "curva_" + b
		comprobar(Numeros.tiene(s, "aviso"), "%s tiene su fila de dificultad" % b)
		comprobar(Numeros.f(s, "aviso") <= antes.aviso, "%s: el aviso no se alarga" % b)
		comprobar(Numeros.f(s, "descanso") <= antes.descanso, "%s: no descansan más" % b)
		for k in ["golpes_seguidos", "atacan_por_turnos", "tecnicas_jefe"]:
			comprobar(Numeros.i(s, k) >= int(antes[k]), "%s: %s no baja" % [b, k])
		for k in antes:
			antes[k] = Numeros.f(s, k)


func test_la_cadena_sigue_ese_orden() -> void:
	for i in ORDEN_BARRIOS.size() - 1:
		var c := Barrios.cargar(ORDEN_BARRIOS[i])
		comprobar(str(c.get_value("barrio", "siguiente", "")) == ORDEN_BARRIOS[i + 1], "%s lleva a %s" % [ORDEN_BARRIOS[i], ORDEN_BARRIOS[i + 1]])


func test_estadisticas_cuentan() -> void:
	Partida.nueva("T", "cunado", "normal")
	Estadisticas.sumar("punetazos_dados")
	Estadisticas.sumar("punetazos_dados")
	Estadisticas.sumar("tiempo", 61.5)
	comprobar(Estadisticas.valor("punetazos_dados") == 2.0, "suma puñetazos")
	comprobar(Estadisticas.texto("tiempo", 61.5) == "1:02", "tiempo en m:ss")
	comprobar(Estadisticas.formato_tiempo(3725) == "1:02:05", "tiempo en h:mm:ss")
	Partida.d.juego_terminado = true
	Estadisticas.sumar("tiempo", 100.0)
	comprobar(Estadisticas.valor("tiempo") == 61.5, "el tiempo se para al acabar el juego")


func test_apodos() -> void:
	comprobar(Clasificacion.problema_apodo("Rocky") == "", "Rocky vale")
	comprobar(Clasificacion.problema_apodo("Ñandú_99") == "", "tildes, eñes y _ valen")
	comprobar(Clasificacion.problema_apodo("") != "", "vacío no")
	comprobar(Clasificacion.problema_apodo("Unapodomuylargo") != "", "más de 12 no")
	comprobar(Clasificacion.problema_apodo("<script>") != "", "símbolos no")
	comprobar(Clasificacion.problema_apodo("Put4 M1erda") == "CLASIF_APODO_FEO", "insultos con trucos no")
	comprobar(Clasificacion.problema_apodo("Francisco") == "", "nombres normales sí")


func test_no_hay_claves_secretas() -> void:
	var t := FileAccess.get_file_as_string("res://datos/clasificacion.cfg").to_lower()
	comprobar(not t.contains("service_role\""), "sin clave service_role")
	comprobar(not t.contains("sb_secret_"), "sin clave secreta")


func test_cuatro_idiomas_completos() -> void:
	# Cada texto en español, inglés, francés y alemán, con los mismos huecos (%d, %s).
	var f := FileAccess.open("res://idiomas/textos.csv", FileAccess.READ)
	var cab := f.get_csv_line()
	comprobar(Array(cab) == ["keys", "es", "en", "fr", "de"], "columnas es, en, fr, de")
	var re := RegEx.create_from_string("%[ds%]")
	var mal := []
	while not f.eof_reached():
		var l := f.get_csv_line()
		if l.size() < 2:
			continue
		if l.size() != 5:
			mal.append(l[0])
			continue
		var huecos := []
		for k in range(1, 5):
			var h := []
			for m in re.search_all(l[k]):
				h.append(m.get_string())
			h.sort()
			huecos.append(h)
			if l[k].strip_edges() == "" and l[0] != "BOTIN_Y":
				mal.append(l[0])
		for k in range(1, 4):
			if huecos[k] != huecos[0]:
				mal.append(l[0])
	comprobar(mal.is_empty(), "textos sin traducir o con huecos distintos: %s" % str(mal))
	for idioma in ["fr", "de"]:
		TranslationServer.set_locale(idioma)
		comprobar(tr("MENU_NUEVA") != "MENU_NUEVA" and tr("MENU_NUEVA") != "Nueva partida", "%s cargado" % idioma)
	TranslationServer.set_locale(Ajustes.idioma_subtitulos)
