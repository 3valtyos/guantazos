extends "res://tests/prueba.gd"

func test_punetazo_gasta_energia() -> void:
	var r := RecursosJugador.new()
	r.llenar()
	comprobar(r.gastar(6), "puede pegar con la energía llena")
	casi(r.energia, 94, "un puñetazo cuesta 6")


func test_agotado_hasta_recuperar_un_poco() -> void:
	var r := RecursosJugador.new()
	r.llenar()
	var golpes := 0
	while r.gastar(6):
		golpes += 1
	comprobar(golpes == 16, "16 puñetazos seguidos agotan la energía (%d)" % golpes)
	comprobar(r.agotado, "queda agotado")
	r.actualizar(0.4, 0.4, false)
	comprobar(r.energia < 5, "no recupera antes de 0,5 s sin pegar")
	r.actualizar(0.2, 0.2, false)
	comprobar(r.agotado, "sigue agotado con poca energía")
	r.actualizar(0.6, 0.6, false)
	comprobar(not r.agotado, "vuelve a pegar tras recuperar un poco")


func test_concentracion() -> void:
	var r := RecursosJugador.new()
	r.llenar()
	r.actualizar(1.0 * 0.25, 1.0, true)
	casi(r.concentracion, 75, "gasta 25 por segundo real")
	r.actualizar(1.0, 1.0, false)
	casi(r.concentracion, 83, "recarga 8 por segundo")
	r.acierto()
	casi(r.concentracion, 88, "+5 al acertar")
