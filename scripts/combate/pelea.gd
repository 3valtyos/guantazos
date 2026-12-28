class_name Pelea
extends Node3D
## Dirige una pelea: diálogo, presentación (pausa), turnos de ataque,
## empujones, esquivas, relevos de la pelea contra el jefe, botín y derrota.

signal terminada(ganada: bool, info: Dictionary)
signal maton_vencido(tipo: String)

var jugador: Jugador
var hud: Hud
var centro := Vector3.ZERO
var radio := 6.0
var reloj := 0.0
var fase := "preparando"
var opciones := {}
var enemigos: Array[Enemigo] = []
var cola: Array[String] = []  ## relevos que esperan entre el público
var reserva_jefe: Array[String] = []  ## los 5 que entran con el jefe
var tipo_jefe := ""
var jefe: Enemigo
var ataques: Array[Ataque] = []
var publico: Publico
var vencidos_matones := 0
var _ultimo_vencido: Enemigo = null
var total_matones := 0
var reto_fallido := false
var _ultimo_empujon := -999.0
var _espera_turno := {}
var _pausa_jefe := 0.0
var _jefe_esperando: Enemigo
var punto_jugador := Vector3.ZERO  ## donde se coloca el jugador al empezar
var n_iniciales := 0
var caida: CaidaObjetos  ## regla de Obras: objetos que caen
var arena: ArenaOjos  ## regla de Playa: arena en los ojos
var fase_jefe := ""  ## "" (relevos), "grua" o "mano" (Obras: grúa y mano a mano)
var grua: GruaJefe
var linieres: LinieresJefe  ## Futbolero: los dos linieres del árbitro
var boina: ArenaOjos
var toro: ToroJefe  ## Cayetano: el toro de Borja Mari  ## Jubilados: la boina tapa los ojos como la arena
var billetes: Node  ## Cayetano: billetes que levantan a un caído (Billetes)
var aterrizajes: Aterrizajes  ## Superhéroes: matones que llegan volando
var curado_caramelos := 0.0  ## fracción de vida curada con caramelos en esta pelea
var combo_gigante := false  ## barrio final: el campeón está haciendo un combo
var dentaduras_soltadas := 0  ## estadísticas (pruebas)
## Amagos ([DOC]): el primer enemigo que los usa en la partida solo amaga,
## sin combo, para que se aprendan.
var amagos_de_prueba := false
var amagador: Enemigo = null
var amagos := 0
var amagos_aguantados := 0
var amagos_picados := 0


func configurar(j: Jugador, h: Hud, c: Vector3, r: float, tipos: Array, op: Dictionary) -> void:
	jugador = j
	hud = h
	centro = c
	radio = r
	opciones = op
	tipo_jefe = op.get("jefe", op.get("maestro", ""))
	amagos_de_prueba = not Partida.d.tutoriales.has("amagos")
	if op.get("objetos_caen", false):
		caida = CaidaObjetos.new()
		caida.pelea = self
		add_child(caida)
	if op.get("billetes", false):
		var bi := Billetes.new()
		add_child(bi)
		bi.montar(self)
		billetes = bi
	total_matones = tipos.size()
	var off := j.global_position - c
	off.y = 0
	punto_jugador = c + off.normalized() * minf(off.length(), r * 0.38) if off.length() > 0.1 else c
	var lista: Array[String] = []
	for t in tipos:
		lista.append(str(t))
	if op.get("relevos", false):
		# Pelea contra el jefe (apartado 3): se reserva 5; el resto pelea
		# primero, como mucho 9 a la vez, y los demás esperan.
		var reservados := Numeros.i("jefe", "matones_reservados")
		var maximo := Numeros.i("jefe", "maximo_a_la_vez")
		if lista.size() <= reservados:
			reserva_jefe = lista
			lista = []
		else:
			reserva_jefe = lista.slice(lista.size() - reservados)
			lista = lista.slice(0, lista.size() - reservados)
		cola = lista.slice(mini(maximo, lista.size()))
		lista = lista.slice(0, mini(maximo, lista.size()))
	if int(op.get("aterrizajes", 0)) > 0:
		# Superhéroes: algunos no empiezan en la pelea, llegan volando después
		# (en la calle, uno de los de la pelea; contra el jefe, de los que
		# entran con él). Siempre queda al menos uno en pie al empezar.
		var volando: Array[String] = []
		for k in int(op.aterrizajes):
			if op.has("jefe") and not reserva_jefe.is_empty():
				volando.append(reserva_jefe.pop_back())
			elif not op.has("jefe") and lista.size() > 1:
				volando.append(lista.pop_back())
		if not volando.is_empty():
			aterrizajes = Aterrizajes.new()
			aterrizajes.name = "Aterrizajes"
			add_child(aterrizajes)
			aterrizajes.montar(self, volando)
	n_iniciales = lista.size() + (1 if tipo_jefe != "" and lista.is_empty() else 0) + (reserva_jefe.size() if lista.is_empty() else 0)
	for t in lista:
		_crear_enemigo(t, false)
	if tipo_jefe != "" and lista.is_empty():
		_llega_jefe(false)


func _crear_enemigo(t: String, desde_publico: bool) -> Enemigo:
	var e := FabricaEnemigos.crear(t)
	e.pelea = self
	e.jugador = jugador
	add_child(e)
	if opciones.get("transparentes", false) and t != tipo_jefe:
		Transparencia.poner(e)
	var n := enemigos.size()
	# En arco delante del sitio donde se coloca el jugador, mirando al centro.
	var hacia := centro - punto_jugador
	hacia.y = 0
	if hacia.length() < 0.5:
		hacia = -jugador.global_basis.z
	var base := atan2(hacia.x, hacia.z)
	var total := maxi(n_iniciales, 1)
	var span := minf(0.55 * (total - 1), 3.6)
	var a0 := base - span * 0.5 + (span * float(n) / float(total - 1) if total > 1 else 0.0)
	var pos := punto_jugador + Vector3(sin(a0), 0, cos(a0)) * (3.3 + float(n % 2) * 0.9)
	var posiciones: Array = opciones.get("posiciones", [])
	if not desde_publico and n < posiciones.size():
		pos = posiciones[n]
	if desde_publico:
		var a := randf() * TAU
		pos = centro + Vector3(sin(a), 0, cos(a)) * (radio - 0.6)
		e.cuerpo.aplastar(3.0)
	if e.tipo == "dormido" and opciones.has("banco"):
		pos = opciones.banco
	var off := pos - centro
	off.y = 0
	if off.length() > radio - 0.8:
		pos = centro + off.normalized() * (radio - 0.8)
	e.global_position = Vector3(pos.x, centro.y, pos.z)
	e.look_at(Vector3(jugador.global_position.x, e.global_position.y, jugador.global_position.z), Vector3.UP)
	e.vencido.connect(_al_vencer)
	e.golpeado.connect(func(_e: Enemigo, _d: float) -> void:
		if publico:
			publico.vitorear(0.6))
	enemigos.append(e)
	_espera_turno[e] = 0.0
	e.en_combate = fase == "pelea"
	return e


## Llega el jefe tras los relevos. En Obras primero está en la grúa (con los
## 5 reservados: decisión del autor) y sale al romper la puerta.
func _llega_jefe(con_pausa: bool) -> void:
	if opciones.get("grua", false) and fase_jefe == "" and opciones.get("empezar_en", "") != "capataz":
		_empezar_grua(con_pausa)
		return
	fase_jefe = "mano" if opciones.get("grua", false) else ""
	_entrada_jefe(con_pausa)


func _empezar_grua(con_pausa: bool) -> void:
	fase_jefe = "grua"
	grua = GruaJefe.new()
	add_child(grua)
	var n: Vector3 = opciones.get("normal_grua", Vector3.BACK)
	grua.montar(self, opciones.puerta_grua, n, opciones.punta_grua, opciones.get("rect_grua", Rect2()))
	grua.puerta_rota.connect(_puerta_rota)
	if caida:
		caida.activa = false  # [DOC] no hay sombras durante la grúa
	for t in reserva_jefe:
		_crear_enemigo(t, con_pausa)
	reserva_jefe.clear()
	if hud:
		hud.mostrar_jefe(tr("PUERTA_GRUA"))
		hud.jefe_nodo = grua.puerta
		if not Partida.d.tutoriales.has("grua"):
			Partida.d.tutoriales["grua"] = true
			hud.mostrar_tutorial(tr("TUTORIAL_GRUA") % "S", 6.0)


## Rota la puerta: sale el capataz a pelear mano a mano.
func _puerta_rota() -> void:
	fase_jefe = "mano"
	if caida:
		caida.activa = true
	if hud:
		hud.mostrar_mensaje(tr("GRUA_PUERTA_ROTA"), 2.5)
	jugador.camara.temblor(0.5)
	if publico:
		publico.vitorear(2.0)
	_entrada_jefe(false)
	var n: Vector3 = opciones.get("normal_grua", Vector3.BACK)
	jefe.global_position = (opciones.puerta_grua as Vector3) + n * 1.3
	jefe.look_at(Vector3(jugador.global_position.x, jefe.global_position.y, jugador.global_position.z), Vector3.UP)
	jefe.cuerpo.aplastar(4.0)
	Sonido.efecto("presentacion_jefe", -4.0)


func _entrada_jefe(con_pausa: bool) -> void:
	if tipo_jefe == "" or jefe != null:
		return
	jefe = _crear_enemigo(tipo_jefe, false)
	jefe.es_jefe = opciones.has("jefe")
	jefe.es_maestro = opciones.has("maestro")
	if jefe.es_maestro:
		# Mano a mano en tres fases, con series y guardia (maestria.gd).
		var m := Maestria.new()
		m.name = "Maestria"
		jefe.add_child(m)
		m.montar(jefe)
	if opciones.get("linieres", false):
		# [DOC] los linieres entran con el árbitro, desde el principio de la fase final.
		linieres = LinieresJefe.new()
		add_child(linieres)
		linieres.montar(self)
	if opciones.get("toro", false):
		# [DOC] el toro sale con Borja Mari.
		toro = ToroJefe.new()
		add_child(toro)
		toro.montar(self)
	if hud:
		hud.mostrar_jefe(tr(Barrios.nombre_personaje(tipo_jefe)))
		hud.jefe_nodo = jefe
	for t in reserva_jefe:
		_crear_enemigo(t, con_pausa)
	reserva_jefe.clear()


## Antes de la pelea (apartado 4): suena un diálogo corto, el juego se queda
## en pausa mostrando a los enemigos (se pueden cambiar guantes y técnicas)
## y el público cierra la calle. Empieza al hacer clic.
func presentar(quien_habla: Enemigo = null) -> void:
	fase = "dialogo"
	jugador.control = false
	if hud:
		hud.ocultar_cartel()
	Tiempo.lento = false
	_montar_publico()
	var tw := create_tween()
	tw.tween_property(jugador, "global_position", Vector3(punto_jugador.x, jugador.global_position.y, punto_jugador.z), 0.5).set_trans(Tween.TRANS_SINE)
	var mitad := Vector3.ZERO
	for e in enemigos:
		mitad += e.global_position
	if not enemigos.is_empty():
		mitad /= enemigos.size()
		jugador.mirar_hacia(mitad)
	Sonido.intensidad(0.5)
	var habla: Enemigo = quien_habla if quien_habla else (enemigos[0] if not enemigos.is_empty() else null)
	if habla:
		var espera := Dialogo.decir(hud, Dialogo.frase_de(habla.tipo), Dialogo.voz_de(habla.tipo), habla)
		habla.cuerpo.aplastar(-2.0)
		await get_tree().create_timer(espera, true, false, true).timeout
	if not is_inside_tree():
		return
	var espera2 := Dialogo.decir(hud, Dialogo.del_protagonista(), Dialogo.voz_de(str(Partida.d.skin)), null)
	await get_tree().create_timer(espera2, true, false, true).timeout
	if not is_inside_tree():
		return
	fase = "presentacion"
	if hud:
		hud.mostrar_presentacion(true)
	Sonido.efecto("publico_ole", -4.0)


## La pelea vive dentro del mundo 3D (SubViewport), donde no llegan los
## clics de ratón: se leen las acciones de puñetazo directamente, igual que
## los puños. Si el juego está en pausa (inventario abierto) no se procesa.
func _process(_delta: float) -> void:
	if fase == "presentacion" and (Input.is_action_just_pressed("punetazo_izquierdo") or Input.is_action_just_pressed("punetazo_derecho")):
		empezar_tras_presentacion()


func empezar_tras_presentacion() -> void:
	if fase != "presentacion":
		return
	if hud:
		hud.mostrar_presentacion(false)
	jugador.control = true
	jugador.bloquear_punos(0.25)
	_comenzar()


## Pelea directa, sin diálogo ni presentación (pruebas).
func empezar_sin_presentacion() -> void:
	_montar_publico()
	_comenzar()


func _montar_publico() -> void:
	if opciones.get("publico", true) and publico == null:
		publico = Publico.new()
		add_child(publico)
		publico.montar(centro, radio, roundi(34 * (Numeros.f("web", "factor_publico") if Numeros.web() else 1.0)))


func _comenzar() -> void:
	fase = "pelea"
	reloj = 0.0
	jugador.pelea = self
	jugador.comidas_en_pelea = 0
	jugador.golpe_recibido.connect(_al_recibir)
	jugador.derrotado.connect(perder)
	if opciones.get("arena", false) and arena == null:
		arena = ArenaOjos.new()
		add_child(arena)
		arena.montar(self)
	if hud:
		hud.modo_pelea(true)
		hud.indicaciones.pelea = self
		hud.aviso_bordes.pelea = self
		hud.radar.enemigos = enemigos
	Sonido.intensidad(1.0)
	for e in enemigos:
		e.en_combate = true


func enemigos_activos() -> Array[Enemigo]:
	var r: Array[Enemigo] = []
	for e in enemigos:
		if is_instance_valid(e) and e.estado != "ko" and not e.caido_del_todo:
			r.append(e)
	return r


func _physics_process(delta: float) -> void:
	if fase == "pausa_jefe":
		_pausa_jefe -= delta
		if _jefe_esperando and is_instance_valid(_jefe_esperando):
			_jefe_esperando.cuerpo.risa = 1.0
		if _pausa_jefe <= 0.0:
			if _jefe_esperando:
				_jefe_esperando.queue_free()
				_jefe_esperando = null
			fase = "pelea"
			_llega_jefe(true)
		return
	if fase != "pelea":
		return
	reloj += delta
	_repartir_turnos(delta)


func _repartir_turnos(delta: float) -> void:
	var con_turno := 0
	var agarrado := jugador.agarrado()
	for e in enemigos_activos():
		if e.tiene_turno:
			con_turno += 1
		else:
			_espera_turno[e] = _espera_turno.get(e, 0.0) + delta
			if agarrado:
				e.descanso = 0.0
	var maximo := Dificultad.atacan_por_turnos()
	while con_turno < maximo:
		var mejor: Enemigo = null
		var mejor_espera := -1.0
		for e in enemigos_activos():
			if e.tiene_turno or e.estado != "rondar" or e.descanso > 0.0:
				continue
			if _espera_turno.get(e, 0.0) > mejor_espera:
				mejor_espera = _espera_turno[e]
				mejor = e
		if mejor == null:
			break
		mejor.tiene_turno = true
		_espera_turno[mejor] = 0.0
		con_turno += 1


func devolver_turno(e: Enemigo) -> void:
	e.tiene_turno = false
	_espera_turno[e] = 0.0


func puede_empujar() -> bool:
	return not Tiempo.lento and reloj - _ultimo_empujon >= Numeros.f("grupos", "tiempo_minimo_entre_empujones")


func empujon_usado() -> void:
	_ultimo_empujon = reloj


# ---------------------------------------------------------------------
#  Ataques y esquivas
# ---------------------------------------------------------------------

func registrar_ataque(a: Ataque) -> void:
	ataques.append(a)


func quitar_ataque(a: Ataque) -> void:
	ataques.erase(a)


func ataques_pendientes() -> Array:
	var r := []
	for a in ataques:
		if a.resuelto == "" and is_instance_valid(a.enemigo):
			r.append(a)
	r.sort_custom(func(x: Ataque, y: Ataque) -> bool: return x.t_impacto < y.t_impacto)
	return r


## El jugador pulsa una dirección en cámara lenta.
func intentar_esquiva(tecla: String) -> String:
	var p := ataques_pendientes()
	if p.is_empty():
		return "nada"
	# Los amagos no se esquivan: la tecla va al primer golpe de verdad. Solo
	# si no viene ninguno, pulsar es picar en el amago ([DOC]: lo correcto en
	# un amago es no pulsar nada).
	var reales := p.filter(func(x: Ataque) -> bool: return not x.amago and x.abierto)
	if reales.is_empty() and p.any(func(x: Ataque) -> bool: return not x.abierto):
		return "nada"  # el siguiente golpe del combo aún no ha llegado a su turno
	if reales.is_empty():
		var am: Ataque = p[0]
		am.resuelto = "fallado"
		amagos_picados += 1
		return "amago"
	var a: Ataque = reales[0]
	# Los peligros que no son golpes (la bola de la grúa, el láser de los
	# linieres, el toro) se esquivan siempre con su tecla, aunque haya otro
	# golpe antes en la cola.
	for b in reales:
		if b.especial in PELIGROS and b.tecla == tecla:
			a = b
			break
	if a.tecla == tecla:
		a.resuelto = "esquivado"
		return "acierto"
	a.resuelto = "fallado"
	return "fallo"


## Peligros que no son golpes de un enemigo y se esquivan con su propia tecla.
const PELIGROS := ["bola", "laser", "toro", "puerta", "lampara"]


func amago_empezado(e: Enemigo) -> void:
	amagos += 1
	if amagos_de_prueba and amagador == null:
		amagador = e
		if hud and not Partida.d.tutoriales.has("amago_visto"):
			Partida.d.tutoriales["amago_visto"] = true
			hud.mostrar_tutorial(tr("TUTORIAL_AMAGO"), 7.0)


## ¿Este enemigo castiga con el combo si se pica? El primero que amaga, no.
func amago_con_combo(e: Enemigo) -> bool:
	return not (amagos_de_prueba and e == amagador)


func amago_aguantado(e: Enemigo) -> void:
	amagos_aguantados += 1
	if hud:
		hud.bocadillos.decir(e, tr("AMAGO_VENDIDO"), 1.4)
	if publico:
		publico.vitorear(0.8)


func _al_recibir(_d: float) -> void:
	reto_fallido = true


# ---------------------------------------------------------------------
#  Fin de la pelea
# ---------------------------------------------------------------------

func _al_vencer(e: Enemigo) -> void:
	_ultimo_vencido = e
	if e.es_maestro and hud:
		hud.aviso_grande(tr("MAESTRO_VENCIDO"))
	if publico:
		publico.vitorear(1.5)
	Tiempo.parada(Numeros.f("efectos", "parada_ko"))
	jugador.camara.temblor(Numeros.f("efectos", "temblor_ko"))
	Sonido.efecto("publico_ole", -2.0)
	# Cayetano: a veces le tiran un billete al caído y se levanta. Solo cuenta
	# cuando cae del todo (lo decide Billetes, que vuelve a llamar a contar_vencido).
	if billetes and billetes.call("intentar", e):
		return
	contar_vencido(e)


## Un enemigo ha caído del todo: cuenta (si no es un extra), sale el relevo
## y, si no queda nadie, se gana.
func contar_vencido(e: Enemigo) -> void:
	if e != jefe and not e.extra:
		vencidos_matones += 1
		Estadisticas.sumar("matones_vencidos")
		maton_vencido.emit(e.tipo)
		# Jubilados: 1 de cada 5 matones vencidos suelta la dentadura.
		if opciones.get("dentaduras", false) and randf() < Numeros.f("dentadura", "probabilidad"):
			soltar_dentadura(e.global_position)
	# Relevo: otro sale de entre el público.
	if not cola.is_empty():
		var t: String = cola.pop_front()
		get_tree().create_timer(0.6, false).timeout.connect(func() -> void:
			if fase == "pelea":
				_crear_enemigo(t, true))
	var quedan := enemigos_activos().size()
	if quedan > 0 or not cola.is_empty():
		return
	if billetes and billetes.call("pendientes") > 0:
		return  # hay un billete en el aire: se espera a ver qué pasa
	if aterrizajes and aterrizajes.faltan() > 0 and (jefe != null or tipo_jefe == ""):
		return  # aún tiene que caer alguno del cielo: cae enseguida (Aterrizajes)
	if fase_jefe == "grua":
		return  # el capataz sigue en la grúa: queda la puerta
	if tipo_jefe != "" and jefe == null:
		_empezar_pausa_jefe()
		return
	ganar()


## Un enemigo que entra en mitad de la pelea sin contar en el barrio
## (dentaduras, muñecos de lana). antes: ajustes antes de crearlo.
func crear_extra(t: String, pos: Vector3, antes: Callable = Callable()) -> Enemigo:
	var e := FabricaEnemigos.crear(t)
	e.extra = true
	if antes.is_valid():
		antes.call(e)
	e.pelea = self
	e.jugador = jugador
	add_child(e)
	if opciones.get("transparentes", false) and t != tipo_jefe:
		Transparencia.poner(e)
	var off := pos - centro
	off.y = 0
	if off.length() > radio - 0.8:
		pos = centro + off.normalized() * (radio - 0.8)
	e.global_position = Vector3(pos.x, centro.y, pos.z)
	var mira := Vector3(jugador.global_position.x, e.global_position.y, jugador.global_position.z)
	if mira.distance_to(e.global_position) > 0.1:
		e.look_at(mira, Vector3.UP)
	e.vencido.connect(_al_vencer)
	enemigos.append(e)
	_espera_turno[e] = 0.0
	e.en_combate = fase == "pelea"
	return e


## Jubilados ([DOC] regla del barrio): salta la dentadura del vencido. Como
## mucho 2 a la vez. La pelea no acaba hasta que cae.
func soltar_dentadura(desde: Vector3) -> Enemigo:
	var vivas := 0
	for e in enemigos_activos():
		if e.tipo == "dentadura":
			vivas += 1
	if vivas >= Numeros.i("dentadura", "maximo"):
		return null
	dentaduras_soltadas += 1
	var d := crear_extra("dentadura", desde)
	d.velocity = (jugador.global_position - desde).normalized() * 2.0
	Sonido.efecto("mordisco", 0.0, 1.3)
	if hud:
		hud.bocadillos.decir(d, tr("DENTADURA_NAM"), 1.0, 0.9)
		if not Partida.d.tutoriales.has("dentadura"):
			Partida.d.tutoriales["dentadura"] = true
			hud.mostrar_tutorial(tr("TUTORIAL_DENTADURA"), 5.0)
	return d


## Jubilados: la boina del matón le da en la cara al jugador.
func cegar_boina() -> void:
	if boina == null:
		boina = ArenaOjos.new()
		boina.seccion = "boina"
		boina.automatica = false
		add_child(boina)
		boina.montar(self)
	boina.cegar()


func _empezar_pausa_jefe() -> void:
	fase = "pausa_jefe"
	_pausa_jefe = Numeros.f("jefe", "pausa_antes_de_jefe")
	_jefe_esperando = FabricaEnemigos.crear(tipo_jefe)
	_jefe_esperando.en_combate = false
	add_child(_jefe_esperando)
	var a := randf() * TAU
	_jefe_esperando.global_position = centro + Vector3(sin(a), 0, cos(a)) * (radio + 0.3)
	_jefe_esperando.look_at(Vector3(centro.x, _jefe_esperando.global_position.y, centro.z), Vector3.UP)
	_jefe_esperando.cuerpo.pose(Poses.reirse(), 0.3)
	_jefe_esperando.cuerpo.en_guardia = false
	_jefe_esperando.collision_layer = 0
	if hud:
		hud.bocadillos.decir(_jefe_esperando, tr("JEFE_SE_RIE"), 4.0)
		hud.mostrar_tutorial(tr("TUTORIAL_PAUSA_JEFE"), 4.0)
	Sonido.efecto("risa", 0.0, 0.8, 0.0)


func ganar() -> void:
	if fase == "fin":
		return
	fase = "fin"
	jugador.pelea = null
	Tiempo.lento = false
	_ko_final()
	var botin := Botin.calcular(vencidos_matones)
	if opciones.get("reto", "") == "sin_que_te_toquen" and not reto_fallido:
		botin.monedas += Numeros.i("retos", "premio_sin_que_te_toquen")
		botin.reto = true
	Partida.anadir_dinero(botin.monedas)
	Estadisticas.sumar("dinero_robado", botin.monedas)
	var no_caben := 0
	for c in botin.comida:
		if not Partida.anadir_comida(c):
			no_caben += 1
	_terminar_comun()
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
		jugador.punos.celebrar()
		Sonido.efecto("victoria", 0.0, 1.0, 0.0)
		if botin.monedas > 0:
			Efectos.monedas(get_parent(), centro, jugador, botin.monedas)
		if hud and (vencidos_matones > 0 or botin.monedas > 0):
			hud.mostrar_mensaje(Botin.texto(botin, no_caben), 5.0))
	get_tree().create_timer(2.2, false).timeout.connect(_dispersar)
	terminada.emit(true, {"vencidos": vencidos_matones, "botin": botin, "jefe": jefe != null, "total": total_matones})


## El último golpe de la pelea: parón largo, cámara lenta con zoom y el
## público a tope.
func _ko_final() -> void:
	var s := Numeros.f("sensacion", "segundos_ko_final")
	Tiempo.parada(Numeros.f("sensacion", "parada_ko_final"))
	Tiempo.factor_extra = Numeros.f("sensacion", "velocidad_ko_final")
	jugador.camara.zoom_temporal(Numeros.f("sensacion", "zoom_ko_final"), s + 0.3)
	jugador.camara.temblor(0.5)
	if is_instance_valid(_ultimo_vencido) and _ultimo_vencido.global_position.distance_to(jugador.global_position) < 6.0:
		jugador.mirar_hacia(_ultimo_vencido.global_position)
	if publico:
		publico.vitorear(3.0)
	Sonido.efecto("publico_ole", 2.0, 0.9, 0.0)
	Sonido.efecto("publico_uy", -2.0, 0.85, 0.0)
	get_tree().create_timer(s, true, false, true).timeout.connect(func() -> void: Tiempo.factor_extra = 1.0)


func perder() -> void:
	if fase == "fin":
		return
	fase = "fin"
	jugador.pelea = null
	Tiempo.lento = false
	for e in enemigos:
		if is_instance_valid(e):
			e.cancelar_ataque()
			e.en_combate = false
	_terminar_comun()
	terminada.emit(false, {"vencidos": vencidos_matones})


func _terminar_comun() -> void:
	ataques.clear()
	if amagador != null:
		Partida.d.tutoriales["amagos"] = true  # ya se han aprendido: desde ahora, con combo
	if jugador.golpe_recibido.is_connected(_al_recibir):
		jugador.golpe_recibido.disconnect(_al_recibir)
	if jugador.derrotado.is_connected(perder):
		jugador.derrotado.disconnect(perder)
	if jugador.agarrado():
		jugador.soltar()
	if hud:
		hud.modo_pelea(false)
		hud.indicaciones.pelea = null
	Sonido.intensidad(0.0)


func _dispersar() -> void:
	if publico:
		# El público sobrevive a la pelea mientras se va andando.
		publico.reparent(get_parent())
		publico.irse()
		publico = null
	get_tree().create_timer(1.5, false).timeout.connect(queue_free)


## Pruebas: provoca a voluntad la regla del barrio o el loro.
func provocar(cosa: String) -> void:
	if cosa == "amago":
		# El enemigo más cercano que esté libre hace un amago ya.
		var mejor: Enemigo = null
		for e in enemigos_activos():
			if e.estado in ["rondar", "acercarse"] and (mejor == null or e.global_position.distance_to(jugador.global_position) < mejor.global_position.distance_to(jugador.global_position)):
				mejor = e
		if mejor:
			mejor.forzar_amago()
		return
	if cosa == "regla" and opciones.get("dentaduras", false):
		# Jubilados: salta una dentadura delante del jugador.
		soltar_dentadura(jugador.global_position - jugador.global_basis.z * 2.5)
		return
	if cosa == "regla" and billetes:
		billetes.call("provocar", "billete")
		return
	if cosa == "regla" and opciones.get("transparentes", false):
		# Fantasma: normal → siempre transparentes → siempre sólidos.
		Transparencia.siguiente_modo()
		return
	for n in get_children():
		if not n is Enemigo and n.has_method("provocar"):
			n.provocar(cosa)
	if jefe and is_instance_valid(jefe) and jefe.has_method("provocar"):
		jefe.provocar(cosa)


## Quita la pelea al instante (tras perder, cuando el jugador despierta).
func deshacer() -> void:
	queue_free()
