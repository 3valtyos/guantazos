extends Node
## Escena principal: cambia entre menú, prólogo y barrio.
## Para pruebas: -- --pantalla=barrio|prologo|menu

var actual: Node = null


func _ready() -> void:
	get_tree().auto_accept_quit = true
	var p := Captura.argumento("pantalla", "menu")
	match p:
		"barrio":
			if Captura.argumento("cargar", "") != "1" or not Partida.cargar():
				Partida.nueva("Prueba", Captura.argumento("skin", "camarero"), Captura.argumento("dificultad", "normal"))
				Partida.d.guantes_puestos = true
				Partida.d.prologo_hecho = true
				if Captura.argumento("barrio", "") != "":
					Pruebas.preparar(Captura.argumento("barrio", ""), Captura.argumento("fase", ""))
					Pruebas.regla_forzada = Captura.argumento("regla", "")
			if Captura.argumento("posicion", "") != "":
				var v := Captura.argumento("posicion", "").split(";")
				Partida.d.posicion = [float(v[0]), 0.0, float(v[1])]
				Partida.d.yaw = deg_to_rad(float(v[2]) if v.size() > 2 else 0.0)
			ir_a_barrio()
			if Captura.activa() and Captura.argumento("guion", "") != "":
				var guiones: GDScript = load("res://herramientas/guiones_barrio.gd")
				guiones.aplicar(actual, Captura.argumento("guion", ""))
		"final":
			Partida.nueva("Prueba", Captura.argumento("skin", "cunado"), "normal")
			Partida.d.corona = Captura.argumento("corona", "quedar")
			ir_a_final()
		"estadisticas":
			Pruebas.estadisticas_falsas(Captura.argumento("dificultad", "normal"))
			if Captura.argumento("clasif_real", "") == "1":
				Clasificacion.filas_falsas = []  # pide (y envía) de verdad
			ir_a_estadisticas()
			if Captura.activa() and Captura.argumento("guion", "") == "clasificacion":
				var pe: PantallaEstadisticas = actual
				Captura.acciones[int(Captura.argumento("paso", "120"))] = func() -> void: pe._clasificacion()
				Captura.acciones[int(Captura.argumento("paso", "120")) + 60] = func() -> void:
					pe._apodo.text = Captura.argumento("apodo", "Rocky")
					pe._enviar()
		"prologo":
			Partida.nueva("Prueba", Captura.argumento("skin", "cunado"), "normal")
			ir_a_prologo()
			if Captura.activa() and Captura.argumento("guion", "") != "":
				var g: GDScript = load("res://herramientas/guiones_prologo.gd")
				g.aplicar(actual)
		_:
			ir_a_menu()
			if Captura.activa() and Captura.argumento("guion", "") == "nueva":
				var m: MenuPrincipal = actual
				Captura.acciones[70] = func() -> void: m._abrir_nueva()
				Captura.acciones[100] = func() -> void:
					m._nombre.text = "Rocky"
					m._poner_skin(2)
					m._poner_dificultad("facil")
				Captura.acciones[150] = func() -> void:
					m._empezar()
					var g: GDScript = load("res://herramientas/guiones_prologo.gd")
					g.aplicar(actual)
				Captura.acciones[int(Captura.argumento("fin_menu", "400"))] = func() -> void:
					pass


func _cambiar(n: Node) -> void:
	get_tree().paused = false
	Tiempo.reiniciar()
	Sonido.callar()
	if actual:
		actual.queue_free()
	actual = n
	add_child(n)


func ir_a_menu() -> void:
	var m := MenuPrincipal.new()
	_cambiar(m)
	m.nueva_partida.connect(func() -> void: ir_a_prologo())
	m.continuar.connect(func() -> void:
		if Partida.cargar():
			if bool(Partida.d.prologo_hecho):
				ir_a_barrio()
			else:
				ir_a_prologo())


func ir_a_prologo() -> void:
	var p := Prologo.new()
	_cambiar(p)
	p.terminado.connect(func() -> void: ir_a_barrio())


func ir_a_final() -> void:
	var f := EscenaFinal.new()
	_cambiar(f)
	# Después: estadísticas y clasificación; luego al menú (se puede seguir
	# jugando a por la colección dorada).
	f.terminado.connect(func() -> void: ir_a_estadisticas())


func ir_a_estadisticas() -> void:
	var p := PantallaEstadisticas.new()
	_cambiar(p)
	p.terminado.connect(func() -> void:
		Clasificacion.filas_falsas = []
		ir_a_menu())


func ir_a_barrio() -> void:
	var b := Barrio.new()
	_cambiar(b)
	b.salir_al_menu.connect(func() -> void: ir_a_menu())
	b.final_del_juego.connect(func() -> void: ir_a_final())
	if Pruebas.fase_pendiente != "":
		Pruebas.saltar.call_deferred(b)
