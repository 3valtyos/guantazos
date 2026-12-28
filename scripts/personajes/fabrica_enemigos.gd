class_name FabricaEnemigos
extends RefCounted
## Crea el enemigo adecuado para cada tipo, con su vida y su daño.

static func crear(tipo: String) -> Enemigo:
	var e: Enemigo
	match tipo:
		"tambaleante":
			e = EnemigoTambaleante.new()
		"cunado":
			e = EnemigoCunado.new()
		"abrazafarolas":
			e = EnemigoAbrazafarolas.new()
		"camarero":
			e = EnemigoCamarero.new()
		"dormido":
			e = EnemigoDormido.new()
		"abstemio":
			e = EnemigoMaestro.new()
		"borracho":
			e = EnemigoJefeBorracho.new()
		"casco":
			e = EnemigoCasco.new()
		"carretilla":
			e = EnemigoCarretilla.new()
		"martillo":
			e = EnemigoMartillo.new()
		"taladro":
			e = EnemigoTaladro.new()
		"senal":
			e = EnemigoSenal.new()
		"alvaro":
			e = EnemigoAlvaro.new()
		"capataz":
			e = EnemigoCapataz.new()
		"surfista":
			e = EnemigoSurfista.new()
		"guiri":
			e = EnemigoGuiri.new()
		"palas":
			e = EnemigoPalas.new()
		"helados":
			e = EnemigoHelados.new()
		"pescador":
			e = EnemigoPescador.new()
		"pirata":
			e = EnemigoPirata.new()
		"cabezazos":
			e = EnemigoCabezazos.new()
		"portero":
			e = EnemigoPortero.new()
		"regates":
			e = EnemigoRegates.new()
		"tapon":
			e = EnemigoTapon.new()
		"mister":
			e = EnemigoMister.new()
		"don_palco":
			e = EnemigoDonPalco.new()
		"arbitro":
			e = EnemigoArbitro.new()
		"petanca":
			e = EnemigoPetanca.new()
		"baston":
			e = EnemigoBaston.new()
		"silla":
			e = EnemigoSilla.new()
		"tacataca":
			e = EnemigoTacataca.new()
		"boina":
			e = EnemigoBoina.new()
		"costurera":
			e = EnemigoCosturera.new()
		"dona_paca":
			e = EnemigoDonaPaca.new()
		"dentadura":
			e = EnemigoDentadura.new()
		"muneco":
			e = EnemigoMuneco.new()
		"tenista":
			e = EnemigoTenista.new()
		"coleta":
			e = EnemigoColeta.new()
		"engominado":
			e = EnemigoEngominado.new()
		"champan":
			e = EnemigoChampan.new()
		"golf":
			e = EnemigoGolf.new()
		"torero":
			e = EnemigoTorero.new()
		"mayordomo":
			e = EnemigoMayordomo.new()
		"rayas":
			e = EnemigoRayas.new()
		"verde":
			e = EnemigoVerde.new()
		"capa":
			e = EnemigoCapa.new()
		"pasamontanas":
			e = EnemigoPasamontanas.new()
		"pasamontanas_rojo":
			e = EnemigoPasamontanasRojo.new()
		"morado":
			e = EnemigoMorado.new()
		"calvo":
			e = EnemigoCalvo.new()
		"sin_cabeza":
			e = EnemigoSinCabeza.new()
		"vecina":
			e = EnemigoVecina.new()
		"ascensor":
			e = EnemigoAscensor.new()
		"armadura_vacia":
			e = EnemigoArmaduraVacia.new()
		"forzudo":
			e = EnemigoForzudo.new()
		"medium":
			e = EnemigoMedium.new()
		"casa":
			e = EnemigoCasa.new()
		"aprendiz_cristal", "aprendiz_hormigon", "aprendiz_garfio", "aprendiz_lana", "aprendiz_cuernos":
			e = EnemigoAprendiz.new()
		"campeon":
			e = EnemigoCampeon.new()
		_:
			e = Enemigo.new()
	e.tipo = tipo
	e.name = tipo.capitalize()
	match tipo:
		"abstemio":
			e.vida_max = Numeros.f("enemigos", "vida_maestro")
			e.dano = Numeros.f("enemigos", "dano_maestro")
		"borracho":
			e.vida_max = Numeros.f("enemigos", "vida_jefe")
			e.dano = Numeros.f("enemigos", "dano_jefe")
			e.radio_golpe = 0.6
		"peor_que_tu":
			e.vida_max = Numeros.f("enemigos", "vida_peor_que_tu")
			e.dano = Numeros.f("enemigos", "dano_peor_que_tu")
		_:
			e.vida_max = Numeros.f("enemigos", "vida_maton")
			e.dano = Numeros.f("enemigos", "dano_maton")
	# Jefes y maestros de los barrios nuevos: su sección de numeros.cfg
	if Numeros.tiene(tipo, "vida"):
		e.vida_max = Numeros.f(tipo, "vida")
	if Numeros.tiene(tipo, "dano"):
		e.dano = Numeros.f(tipo, "dano")
	e.vida = e.vida_max
	return e
