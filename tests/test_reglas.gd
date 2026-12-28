extends "res://tests/prueba.gd"

func test_trazo_arriba() -> void:
	var p := PackedVector2Array([Vector2(0, 0), Vector2(2, -40), Vector2(4, -90)])
	comprobar(Trazo.reconocer(p, 70) == "arriba", "trazo hacia arriba")
	comprobar(Trazo.reconocer(PackedVector2Array([Vector2(0, 0), Vector2(10, -20)]), 70) == "", "trazo corto no vale")
	comprobar(Trazo.reconocer(PackedVector2Array([Vector2(0, 0), Vector2(90, 0)]), 70) == "derecha", "horizontal")


func test_trazo_solo_con_clic() -> void:
	var t := Trazo.new()
	for k in 5:
		comprobar(t.mover(Vector2(0, -25), false) == "", "sin clic no dibuja")
	comprobar(t.puntos.is_empty(), "sin clic no hay puntos")
	for k in 5:
		t.mover(Vector2(0, -25), true)
	comprobar(t.activo(), "con clic dibuja")
	comprobar(t.mover(Vector2.ZERO, false) == "arriba", "al soltar se reconoce")
	t.mover(Vector2.ZERO, true)
	comprobar(t.mover(Vector2.ZERO, false) == "", "clic sin arrastrar no cuenta")


func test_reparto_20_en_6() -> void:
	var c := RepartoBarrio.cantidades(20, 6, [0, 1, 2, 3, 4, 5])
	var tres := c.count(3)
	var cuatro := c.count(4)
	comprobar(tres == 4 and cuatro == 2, "cuatro de 3 y dos de 4: %s" % [c])
	comprobar(c[4] == 4 and c[5] == 4, "los de 4, los más lejanos del gimnasio")


func test_skin_no_sale() -> void:
	var t := RepartoBarrio.tipos(20, ["a", "b", "c", "d", "e"], "c")
	comprobar(not ("c" in t), "el tipo de la skin no sale")
	comprobar(t.count("a") == 5, "los demás salen más veces (5 de cada)")
	comprobar(t.size() == 20, "siguen siendo 20")


func test_reparto_del_barrio() -> void:
	Partida.nueva("x", "dormido", "normal")
	var r := Barrios.reparto("borrachos")
	var total := 0
	for k in r:
		total += r[k].size()
	comprobar(r.size() == 6, "6 puntos de pelea (%d)" % r.size())
	comprobar(total == 20, "20 matones (%d)" % total)
	comprobar(Barrios.matones_restantes("borrachos").size() == 20, "quedan 20 al empezar")
	Partida.barrio("borrachos").peleas_ganadas.append("p1")
	comprobar(Barrios.matones_restantes("borrachos").size() == 20 - r["p1"].size(), "ganar una pelea descuenta sus matones")


func test_cambiar_numero_cambia_reparto() -> void:
	Partida.nueva("x", "dormido", "normal")
	Numeros.fijar("barrio_borrachos", "matones", 26)
	var total := 0
	var r := Barrios.reparto("borrachos")
	for k in r:
		total += r[k].size()
	comprobar(total == 26, "con 26 en la configuración hay 26 (%d)" % total)
	Numeros.cargar()


func test_botin() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var b := Botin.calcular(3, rng)
	comprobar(b.monedas >= 30 and b.monedas <= 90, "de 10 a 30 por matón (%d)" % b.monedas)


func test_dificultad() -> void:
	Partida.nueva("x", "tambaleante", "facil")
	casi(Dificultad.dano_recibido(10), 7, "fácil: 30 % menos de daño")
	casi(Dificultad.aviso(), 1.3, "fácil: 30 % más de aviso")
	Partida.d.dificultad = "dificil"
	casi(Dificultad.aviso(), 0.7, "difícil: 30 % menos de aviso")
	Partida.d.dificultad = "normal"
	Partida.d.derrotas_seguidas = 3
	comprobar(Dificultad.dano_recibido(10) < 10, "ayuda oculta tras 3 derrotas")
	Partida.d.derrotas_seguidas = 0


func test_teclas_esquiva() -> void:
	comprobar(Dificultad.tecla_para("derecha") == "A", "mano derecha: A")
	comprobar(Dificultad.tecla_para("izquierda") == "D", "mano izquierda: D")
	comprobar(Dificultad.tecla_para("alto") == "S", "alto: S")
	comprobar(Dificultad.tecla_para("bajo") == "W", "bajo: W")


func test_guardado_en_curso_es_derrota() -> void:
	Partida.nueva("Pepe", "cunado", "normal")
	Partida.d.pelea_en_curso = {"id": "p1"}
	Partida.guardar()
	Partida.nueva("", "tambaleante", "normal")
	comprobar(Partida.cargar(), "carga la partida")
	comprobar(Partida.d.nombre == "Pepe", "recupera el nombre")
	comprobar(Partida.d.despertar_en_el_suelo, "cerrar en plena pelea cuenta como derrota")
	Partida.borrar()


func test_comida() -> void:
	comprobar(Comida.elegir(["mala", "buena"], 10, 100) == "mala", "si falta poco, la mala")
	comprobar(Comida.elegir(["mala", "buena"], 35, 100) == "buena", "si falta más, la buena")
	Partida.nueva("x", "tambaleante", "normal")
	for k in 12:
		Partida.anadir_comida("mala")
	comprobar((Partida.d.comida as Array).size() == 10, "límite de 10 en el inventario")
