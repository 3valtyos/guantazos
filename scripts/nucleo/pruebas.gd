class_name Pruebas
extends RefCounted
## Opciones de prueba (solo para las pruebas automáticas, desde Godot; el
## juego publicado no las tiene): empezar directamente en un barrio y saltar
## a cada fase de su jefe o a su maestro, desde la línea de órdenes:
##   -- --pantalla=barrio --barrio=obras --fase=grua
## Fases: jefe, grua, capataz, maestro (Obras); jefe, pirata, maestro (Playa);
## jefe, arbitro, maestro (Futbolero); jefe, costurera, maestro (Jubilados); jefe, torero, maestro (Cayetano);
## jefe, morado, maestro (Superhéroes); jefe, casa, maestro (Fantasma: la
## Casa Encantada y la Médium). «jefe» empieza con los relevos; las
## demás van directas al jefe con sus 5 reservados.
## Superhéroes no está aún en la cadena de barrios (llegará desde Ajedrez,
## que no existe todavía): solo se entra desde aquí; los seis anteriores
## quedan liberados.

static var fase_pendiente := ""

## Barrio final: obliga a que vuelva siempre esta regla (-- --regla=amagos).
static var regla_forzada := ""


## Deja la partida como si se hubiera llegado jugando a ese barrio:
## los anteriores, liberados, con sus guantes y técnicas.
static func preparar(barrio: String, fase: String) -> void:
	fase_pendiente = fase
	Partida.d.de_prueba = true  # su tiempo no va a la clasificación
	Partida.d.prologo_hecho = true
	Partida.d.guantes_puestos = true
	Partida.d.barrio_actual = barrio
	Partida.d.posicion = []
	Partida.d.dinero = maxi(int(Partida.d.dinero), 60)
	for k in 3:
		Partida.anadir_comida("buena")
	for id in Barrios.lista():
		if id == barrio:
			break
		var b := Partida.barrio(id)
		b.jefe_vencido = true
		b.maestro_vencido = true
		b.visitado = true
		var cfg := Barrios.cargar(id)
		Partida.aprender_tecnica(str(cfg.get_value("personajes", "tecnica_maestro")))
		Partida.anadir_guantes(str(cfg.get_value("personajes", "guantes_jefe")), Barrios.total_matones(id), false)
	Partida.barrio(barrio).visitado = true


## Ya dentro del barrio: salta a la fase pedida.
static func saltar(b: Barrio) -> void:
	var f := fase_pendiente
	fase_pendiente = ""
	if f != "" and is_instance_valid(b):
		b.probar_fase(f)


## Datos falsos para ver la pantalla final (estadísticas y clasificación)
## sin jugar el juego entero. La clasificación no se pide a internet.
static func estadisticas_falsas(dificultad: String) -> void:
	Partida.nueva("Rocky", Aspectos.skins_disponibles()[0], dificultad)
	Partida.d.prologo_hecho = true
	Partida.d.juego_terminado = true
	Partida.d.final_visto = true
	Partida.d.corona = "tirar"
	Partida.d.peleas_ganadas = 71
	var e: Dictionary = Partida.d.estadisticas
	e.tiempo = 4 * 3600 + 23 * 60 + 17
	e.punetazos_dados = 6843
	e.punetazos_acertados = 4012
	e.golpes_recibidos = 512
	e.esquivas = 1377
	e.esquivas_falladas = 211
	e.comida_usada = 94
	e.tecnicas_lanzadas = 158
	e.matones_vencidos = 236
	e.maestros_vencidos = 8
	e.jefes_vencidos = 9
	e.derrotas = 17
	e.dinero_robado = 5320
	Partida.d.tiempo_final = e.tiempo
	for g in ["cristal", "hormigon", "garfio", "portero"]:
		Partida.anadir_guantes(g, 5, true)
	var apodos := ["ManoDePiedra", "La Zurda", "Tortazo", "Bocadillo", "Chispas", "El Rayo",
		"Pomodoro", "Kiko_99", "Mandíbula", "Ninja Abuela", "Sin Guantes", "Pelusa"]
	var filas: Array = []
	var t := 2 * 3600 + 11 * 60
	for i in apodos.size():
		for d in ["facil", "normal", "dificil", "leyenda"]:
			filas.append({"apodo": apodos[i], "tiempo": t + i * 977 + (d.length() * 131), "dificultad": d, "version": Clasificacion.version()})
	Clasificacion.filas_falsas = filas
