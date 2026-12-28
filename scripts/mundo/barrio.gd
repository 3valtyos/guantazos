class_name Barrio
extends Node
## Un barrio jugable (apartado 3): llegada con cartel y música, contador de
## matones, puntos de pelea, puesto de comida, vecinos, objetos que se
## rompen, maestro escondido y jefe con relevos. También la derrota
## (guante en la cara y despertar en el suelo) y el guardado.
##
## La ciudad es una sola: se montan todos los barrios construidos, pegados
## como dice datos/mapas/ciudad.json, y se pasa de uno a otro andando. El
## barrio en el que está el jugador («id») queda siempre en el origen, así
## que sus posiciones (plano, sitios, guardado) valen tal cual; al cruzar se
## corre todo el mundo. Los barrios lejanos no se dibujan.

signal salir_al_menu
signal final_del_juego  ## vencido el campeón y elegida la corona: última escena

var id := "borrachos"
var cfg: ConfigFile
var marco: MarcoMundo
var mundo: Node3D
var jugador: Jugador
var hud: Hud
var mapa: MapaCiudad
var minimapa: Mapa
var plano := {}
var sitios := {}
var puntos := {}  ## id -> {pos, lugar, reto, tipos, figuras: Array[Cuerpo], ganado, bloqueado}
var pelea: Pelea = null
var pelea_actual := {}  ## {tipo: punto|jefe|revancha|maestro, id, pos}
var vecinos: Array[Vecino] = []
var figura_maestro: Cuerpo
var figura_jefe: Cuerpo
var vendedor: Cuerpo
var _menu: Control = null
var _t_explorar := 0.0
var _cinematica := false
var barreras := {}  ## destino -> barrera de la salida cerrada
var constructor: ConstructorBarrio
var contenido: Node3D  ## lo que se mueve o cambia del barrio (figuras, vecinos, objetos...)
var ciudad := {}  ## id -> todo lo de cada barrio (ver _construir_ciudad)
var _t_visibles := 0.0


func _ready() -> void:
	id = str(Partida.d.barrio_actual)
	process_mode = Node.PROCESS_MODE_ALWAYS
	marco = MarcoMundo.new()
	marco.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(marco)
	mundo = Node3D.new()
	mundo.name = "Mundo"
	marco.vista.add_child(mundo)
	Ambiente.crear(mundo)
	_construir_ciudad()
	_usar(id)
	_crear_jugador()
	_crear_hud()
	for bid: String in ciudad:
		_crear_contenido(bid)
	_usar(id)
	_al_entrar()
	_actualizar_visibles()
	Sonido.musica(str(cfg.get_value("barrio", "musica", id)))
	Entrada.capturar(not Captura.activa())
	var b := Partida.barrio(id)
	if bool(Partida.d.despertar_en_el_suelo):
		_despertar(_pos_despertar_guardada())
	elif not bool(b.visitado):
		b.visitado = true
		_primera_visita()
		Partida.guardar()
	if id == Barrios.lista()[0]:
		# El primero, cuando ya se ha leído la regla del barrio.
		_mensaje("inicio", Numeros.f("telefono", "regla_tras_cartel") + Numeros.f("telefono", "segundos_regla") + 0.8)
	_flechas_a_los_primeros()


# ---------------------------------------------------------------------
#  Historia: llegada a un barrio y mensajes del «entrenador»
# ---------------------------------------------------------------------

## La primera vez que se pisa un barrio: cartel con el nombre y el
## capítulo y, después, su regla en una línea ([DOC] «Al principio de cada
## barrio se explica su regla»).
func _primera_visita() -> void:
	hud.mostrar_cartel(tr(cfg.get_value("barrio", "nombre")), tr(cfg.get_value("barrio", "capitulo", "CAPITULO_1")), 4.0)
	var regla := str(cfg.get_value("barrio", "regla", ""))
	if regla != "":
		var barrio_regla := id
		get_tree().create_timer(Numeros.f("telefono", "regla_tras_cartel"), false).timeout.connect(func() -> void:
			if pelea == null and id == barrio_regla:
				hud.mostrar_tutorial(tr("REGLA_ENTRAR_" + regla.to_upper()), Numeros.f("telefono", "segundos_regla")))
	var al_llegar := str(cfg.get_value("barrio", "mensaje_al_llegar", ""))
	if al_llegar != "":
		_mensaje(al_llegar)


## Un mensaje del móvil (datos/mensajes.cfg). Sale una sola vez por partida.
func _mensaje(cual: String, espera: float = -1.0) -> void:
	var c := ConfigFile.new()
	if c.load("res://datos/mensajes.cfg") != OK:
		return
	var clave := str(c.get_value("entrenador", cual, ""))
	if clave == "" or Partida.d.tutoriales.has("msg_" + cual):
		return
	Partida.d.tutoriales["msg_" + cual] = true
	await get_tree().create_timer(Numeros.f("telefono", "espera_tras_cartel") if espera < 0.0 else espera, false).timeout
	if not is_instance_valid(hud):
		return
	hud.telefono.recibir(clave, str(c.get_value("entrenador", "remitente", "TELEFONO_ENTRENADOR")))
	var sonar := str(cfg.get_value("barrio", "suena_tras_mensaje", "")) if cual == str(cfg.get_value("barrio", "mensaje_al_llegar", "")) else ""
	if sonar != "":
		hud.telefono.leido.connect(func(k: String) -> void:
			if k == clave:
				_suena_movil_del_jefe(), CONNECT_ONE_SHOT)


## [DOC] «El giro»: justo después del último mensaje suena un móvil delante
## del protagonista: el del campeón, en su mansión.
func _suena_movil_del_jefe() -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = load("res://audio/tono_llamada.wav")
	a.bus = "Efectos"
	a.unit_size = 25.0
	a.max_db = 6.0
	contenido.add_child(a)
	a.global_position = figura_jefe.global_position + Vector3(0, 1.6, 0)
	a.play()
	a.finished.connect(a.queue_free)
	hud.decir_subtitulo(tr("SUENA_UN_MOVIL"), 4.0)


## Al llegar al primer barrio, flechas hasta la pelea más cercana (los
## primeros matones), hasta que empiece la primera pelea.
var flechas: FlechasCamino


func _flechas_a_los_primeros() -> void:
	var b := Partida.barrio(id)
	if id != str(Barrios.lista()[0]) or not (b.peleas_ganadas as Array).is_empty() or bool(b.jefe_vencido):
		return
	if not (Partida.d.pelea_en_curso as Dictionary).is_empty():
		return
	var mejor: Variant = null
	var dist := INF
	for info in puntos.values():
		var d := (info.pos as Vector3).distance_to(jugador.global_position)
		if not info.ganado and d < dist:
			dist = d
			mejor = info.pos
	if mejor == null:
		return
	flechas = FlechasCamino.new()
	mundo.add_child(flechas)
	flechas.jugador = jugador
	if not flechas.trazar(plano, jugador.global_position, mejor):
		flechas.queue_free()
		flechas = null


# ---------------------------------------------------------------------
#  La ciudad: barrios pegados, cambio de barrio andando, lo que se dibuja
# ---------------------------------------------------------------------

## Levanta todos los barrios construidos, cada uno en su sitio de la ciudad
## y desplazado para que el barrio del jugador quede en el origen.
func _construir_ciudad() -> void:
	var origenes := {}
	for b in ConstructorBarrio.ciudad().get("barrios", []):
		origenes[str(b.id)] = Vector2(float(b.origen[0]), float(b.origen[1]))
	if not origenes.has(id):
		origenes[id] = Vector2.ZERO  # barrio que no está en la ciudad: va solo
	var o_activo: Vector2 = origenes[id]
	var lista := _lista_ciudad()
	for bid: String in lista:
		if not origenes.has(bid):
			continue
		var o: Vector2 = origenes[bid]
		var raiz := Node3D.new()
		raiz.name = "Barrio_" + bid
		mundo.add_child(raiz)
		raiz.position = Vector3(o.x - o_activo.x, 0, o.y - o_activo.y)
		var con := ConstructorBarrio.new()
		con.en_ciudad = true
		var r := con.construir(bid, raiz)
		# El hito (botella, grúa, barco) se ve desde lejos aunque su barrio no.
		var hito: Node3D = r.get("hito")
		if hito:
			mundo.add_child(hito)
			hito.position = raiz.position
		var v: Array[Vecino] = []
		ciudad[bid] = {
			"raiz": raiz, "hito": hito, "cfg": Barrios.cargar(bid), "plano": r.plano, "sitios": r.sitios,
			"constructor": con, "origen": o, "rect": Rect2(o, Vector2(float(r.plano.ancho), float(r.plano.alto))),
			"puntos": {}, "vecinos": v, "barreras": {}, "contenido": null, "maestro": null, "jefe": null,
			"vendedor": null, "explorado": _leer_explorado(bid), "tex": null,
		}


func _leer_explorado(bid: String) -> Dictionary:
	var r := {}
	for k in Partida.barrio(bid).explorado:
		var partes: PackedStringArray = str(k).split(",")
		if partes.size() == 2:
			r[Vector2i(int(partes[0]), int(partes[1]))] = true
	return r


## Pasa a trabajar con el barrio "bid" (sus datos, figuras y plano).
func _usar(bid: String) -> void:
	var e: Dictionary = ciudad[bid]
	id = bid
	cfg = e.cfg
	plano = e.plano
	sitios = e.sitios
	constructor = e.constructor
	puntos = e.puntos
	vecinos = e.vecinos
	barreras = e.barreras
	contenido = e.contenido
	figura_maestro = e.maestro
	figura_jefe = e.jefe
	vendedor = e.vendedor


## Figuras, vecinos, objetos, maestro, vendedor, jefe y barreras de un barrio,
## en coordenadas de ese barrio (cuelgan de su raíz).
func _crear_contenido(bid: String) -> void:
	var activo := id
	_usar(bid)
	contenido = Node3D.new()
	contenido.name = "Contenido"
	(ciudad[bid].raiz as Node3D).add_child(contenido)
	_poner_barreras()
	_crear_puntos()
	_crear_vecinos()
	_crear_objetos()
	_crear_maestro()
	_crear_vendedor()
	_crear_jefe_en_puerta()
	var e: Dictionary = ciudad[bid]
	e.contenido = contenido
	e.maestro = figura_maestro
	e.jefe = figura_jefe
	e.vendedor = vendedor
	_usar(activo)


## Lo que cambia al entrar en un barrio: reglas, minimapa, contador, marcas.
func _al_entrar() -> void:
	Barrios.regla_actual = str(cfg.get_value("barrio", "regla", ""))
	Dificultad.nivel_barrio = str(cfg.get_value("barrio", "nivel", "primeros"))
	Dificultad.barrio = id
	minimapa.cambiar(plano, _textura(id), ciudad[id].explorado)
	var otros: Array = []
	for bid: String in ciudad:
		if bid != id:
			otros.append({"tex": _textura(bid), "desplazar": (ciudad[bid].origen as Vector2) - (ciudad[id].origen as Vector2),
				"tam": (ciudad[bid].rect as Rect2).size, "explorado": ciudad[bid].explorado})
	minimapa.otros = otros
	_actualizar_contador()
	_actualizar_marcas()


func _textura(bid: String) -> Texture2D:
	var e: Dictionary = ciudad[bid]
	if e.tex == null and (e.plano as Dictionary).has("imagen"):
		e.tex = ImageTexture.create_from_image(e.plano.imagen)
	return e.tex


## ¿Ha cruzado el jugador al barrio de al lado? (1 m dentro, para no ir y
## venir justo en la raya).
func _comprobar_cambio() -> void:
	var pc := Vector2(jugador.global_position.x, jugador.global_position.z) + (ciudad[id].origen as Vector2)
	for bid: String in ciudad:
		if bid != id and (ciudad[bid].rect as Rect2).grow(-1.0).has_point(pc):
			_cambiar_activo(bid)
			return


## Cruzar al barrio de al lado: sin cargar nada ni fundido. Se corre todo el
## mundo para que el barrio nuevo quede en el origen y cambian cartel,
## contador, música, minimapa y reglas.
func _cambiar_activo(nuevo: String) -> void:
	_guardar_explorado()
	var d: Vector2 = (ciudad[nuevo].origen as Vector2) - (ciudad[id].origen as Vector2)
	var d3 := Vector3(d.x, 0, d.y)
	for n in mundo.get_children():
		if n is Node3D:
			(n as Node3D).position -= d3
	_usar(nuevo)
	Partida.d.barrio_actual = nuevo
	_al_entrar()
	var b := Partida.barrio(id)
	if not bool(b.visitado):
		b.visitado = true
		_primera_visita()
	else:
		hud.mostrar_mensaje(tr(cfg.get_value("barrio", "nombre")), 2.0)
	Sonido.musica(str(cfg.get_value("barrio", "musica", id)))
	_guardar_posicion()
	Partida.guardar()
	_actualizar_visibles()


## Los barrios lejanos ni se dibujan ni se mueven sus vecinos; su hito sí se
## ve. El del jugador, siempre.
func _actualizar_visibles() -> void:
	var pc := Vector2(jugador.global_position.x, jugador.global_position.z) + (ciudad[id].origen as Vector2)
	var lejos := Numeros.f("web", "distancia_ver") if Numeros.web() else Numeros.f("ciudad", "distancia_ver")
	for bid: String in ciudad:
		var e: Dictionary = ciudad[bid]
		var r: Rect2 = e.rect
		var cerca := Vector2(clampf(pc.x, r.position.x, r.end.x), clampf(pc.y, r.position.y, r.end.y))
		var ver := bid == id or pc.distance_to(cerca) < lejos
		var raiz: Node3D = e.raiz
		if raiz.visible != ver:
			raiz.visible = ver
			raiz.process_mode = Node.PROCESS_MODE_INHERIT if ver else Node.PROCESS_MODE_DISABLED


## Cuántos barrios se dibujan ahora (para las pruebas).
func barrios_visibles() -> Array:
	var r: Array = []
	for bid: String in ciudad:
		if (ciudad[bid].raiz as Node3D).visible:
			r.append(bid)
	return r


# ---------------------------------------------------------------------
#  Montaje
# ---------------------------------------------------------------------

func _crear_jugador() -> void:
	jugador = Jugador.new()
	mundo.add_child(jugador)
	var p: Array = Partida.d.posicion
	if p.size() == 3 and not ConstructorBarrio.libre(plano, Vector3(p[0], 0, p[2])):
		p = []  # partida de antes de los planos nuevos: se empieza en la entrada
	if p.size() == 3:
		jugador.global_position = Vector3(p[0], 0.05, p[2])
		jugador.rotation.y = float(Partida.d.yaw)
	else:
		jugador.global_position = cfg.get_value("mapa", "inicio") + Vector3(0, 0.05, 0)
		jugador.rotation.y = deg_to_rad(float(cfg.get_value("mapa", "mirada_inicio", 180.0)))


func _crear_hud() -> void:
	hud = Hud.new()
	add_child(hud)
	hud.marco = marco
	hud.bocadillos.camara = jugador.camara
	hud.bocadillos.marco = marco
	hud.conectar(jugador)
	minimapa = Mapa.new()
	minimapa.mini = true
	minimapa.plano = plano
	minimapa.jugador = jugador
	# Arriba a la derecha, en el aro redondo (el mismo del radar).
	hud.poner_minimapa(minimapa)
	hud.modo_pelea(false)


func _crear_puntos() -> void:
	var reparto := Barrios.reparto(id)
	var b := Partida.barrio(id)
	for pt in cfg.get_value("puntos", "lista", []):
		if not reparto.has(pt.id):
			continue
		var info := {
			"id": pt.id, "pos": pt.pos, "lugar": pt.get("lugar", ""), "reto": pt.get("reto", ""),
			"tipos": reparto[pt.id], "figuras": [], "ganado": pt.id in b.peleas_ganadas, "bloqueado": false,
		}
		puntos[pt.id] = info
		_decorar_lugar(info)
		if not info.ganado and not bool(b.jefe_vencido):
			_poner_figuras(info)


## Decorado del sitio de cada pelea (apartado 3: «cada pelea ocurre en un
## sitio distinto»). Siempre hay un banco para El Dormido.
func _decorar_lugar(info: Dictionary) -> void:
	var mc := MallaCajas.new()
	var c: Vector3 = info.pos
	Edificios.banco(mc, c + Vector3(-0.9, 0.0, 4.3), false)
	match info.lugar:
		"terraza":
			for k in 3:
				var p := c + Vector3(-4.5 + k * 1.6, 0, -6.8)
				mc.caja(p + Vector3(-0.35, 0, -0.35), Vector3(0.7, 0.04, 0.7), Color(0.3, 0.3, 0.32))
				mc.caja(p + Vector3(-0.05, 0, -0.05), Vector3(0.1, 0.75, 0.1), Color(0.3, 0.3, 0.32))
				mc.caja(p + Vector3(-0.4, 0.75, -0.4), Vector3(0.8, 0.05, 0.8), Color(0.9, 0.9, 0.88))
				mc.caja(p + Vector3(-0.08, 0.8, -0.08), Vector3(0.12, 0.25, 0.12), Color(0.85, 0.6, 0.15))
			mc.caja(c + Vector3(-5.5, 2.5, -7.8), Vector3(5.0, 0.1, 1.8), Color(0.15, 0.45, 0.3))
		"plaza_fuente":
			var f := c + Vector3(7.6, 0, 7.6)
			mc.caja(f + Vector3(-1.2, 0, -1.2), Vector3(2.4, 0.5, 2.4), Color(0.7, 0.68, 0.64), true, 0.2)
			mc.caja(f + Vector3(-1.0, 0.45, -1.0), Vector3(2.0, 0.06, 2.0), Color(0.35, 0.6, 0.85))
			mc.caja(f + Vector3(-0.15, 0.5, -0.15), Vector3(0.3, 1.2, 0.3), Color(0.7, 0.68, 0.64))
			mc.caja(f + Vector3(-0.4, 1.7, -0.4), Vector3(0.8, 0.15, 0.8), Color(0.7, 0.68, 0.64))
		"callejon":
			Edificios.contenedor(mc, c + Vector3(-5.6, 0.14, -7.5))
			Edificios.contenedor(mc, c + Vector3(4.2, 0.14, 6.5))
		"bancos":
			Edificios.banco(mc, c + Vector3(-7.6, 0.14, -2.0), true)
			Edificios.banco(mc, c + Vector3(7.2, 0.14, 1.0), true)
		"aparcamiento":
			Edificios.coche(mc, c + Vector3(-5.0, 0, -8.5), false, 11)
			Edificios.coche(mc, c + Vector3(1.5, 0, 6.6), false, 12)
		"kiosco":
			var k := c + Vector3(7.0, 0, -7.6)
			mc.caja(k + Vector3(-1.0, 0, -1.0), Vector3(2.0, 2.2, 2.0), Color(0.2, 0.42, 0.3), true, 0.2)
			mc.caja(k + Vector3(-1.3, 2.2, -1.3), Vector3(2.6, 0.2, 2.6), Color(0.15, 0.35, 0.25))
			mc.caja(k + Vector3(-0.8, 0.9, -1.05), Vector3(1.6, 0.8, 0.06), Color(0.9, 0.85, 0.6))
		# --- Fantasma
		"pozo":
			var f := c + Vector3(7.4, 0, -6.2)
			mc.caja(f + Vector3(-1.1, 0, -1.1), Vector3(2.2, 0.9, 2.2), Color(0.5, 0.48, 0.46), true, 0.25)
			mc.caja(f + Vector3(-0.8, 0.85, -0.8), Vector3(1.6, 0.06, 1.6), Color(0.05, 0.05, 0.08))
			for s in [-1.0, 1.0]:
				mc.caja(f + Vector3(s * 0.95 - 0.08, 0.9, -0.08), Vector3(0.16, 1.6, 0.16), Color(0.32, 0.22, 0.14))
			mc.caja(f + Vector3(-1.1, 2.5, -0.1), Vector3(2.2, 0.16, 0.2), Color(0.32, 0.22, 0.14))
			mc.caja(f + Vector3(-0.2, 1.4, -0.2), Vector3(0.4, 0.45, 0.4), Color(0.45, 0.32, 0.2))
		"lavadero":
			var l := c + Vector3(-7.6, 0, -2.5)
			mc.caja(l + Vector3(-1.0, 0, -2.0), Vector3(2.0, 0.85, 4.0), Color(0.6, 0.58, 0.55), true, 0.2)
			mc.caja(l + Vector3(-0.8, 0.8, -1.8), Vector3(1.6, 0.06, 3.6), Color(0.3, 0.45, 0.6))
			# Sábanas tendidas (sábanas de verdad, colgadas: aquí nadie va disfrazado)
			mc.caja(c + Vector3(-6.0, 2.6, 6.6), Vector3(12.0, 0.04, 0.04), Color(0.2, 0.2, 0.2))
			for k in 4:
				mc.caja(c + Vector3(-5.5 + k * 3.0, 1.2, 6.58), Vector3(2.2, 1.4, 0.05), Color(0.95, 0.95, 0.92) if k % 2 == 0 else Color(0.85, 0.88, 0.95))
		"reloj":
			var r := c + Vector3(-7.0, 0, -6.5)
			mc.caja(r + Vector3(-0.3, 0, -0.3), Vector3(0.6, 3.2, 0.6), Color(0.2, 0.2, 0.22))
			mc.caja(r + Vector3(-0.7, 3.2, -0.7), Vector3(1.4, 1.4, 1.4), Color(0.2, 0.2, 0.22))
			mc.caja(r + Vector3(-0.55, 3.35, 0.7), Vector3(1.1, 1.1, 0.05), Color(0.95, 0.92, 0.82))
			mc.caja(r + Vector3(-0.04, 3.9, 0.76), Vector3(0.08, 0.45, 0.03), Color(0.1, 0.1, 0.1))
		"gatos":
			Edificios.contenedor(mc, c + Vector3(-6.4, 0.0, -6.8))
			for k in 3:
				var g := c + Vector3(-5.6 + k * 0.7, 1.3, -6.4)
				mc.caja(g, Vector3(0.3, 0.25, 0.5), Color(0.08, 0.08, 0.1))
				mc.caja(g + Vector3(0.0, 0.2, 0.35), Vector3(0.3, 0.25, 0.25), Color(0.08, 0.08, 0.1))
		"farol", "cuesta":
			Edificios.banco(mc, c + Vector3(6.8, 0.0, -6.0), true)
			mc.caja(c + Vector3(-8.0, 0, 5.0), Vector3(3.0, 1.0, 0.6), Color(0.5, 0.48, 0.46), true, 0.2)
	mc.instancia(contenido)


## Los matones de un punto, esperando en la calle hasta que llega el jugador.
func _poner_figuras(info: Dictionary) -> void:
	var c: Vector3 = info.pos
	var n: int = info.tipos.size()
	for k in n:
		var t: String = info.tipos[k]
		var f := Cuerpo.new()
		contenido.add_child(f)
		f.construir(Aspectos.de(t))
		var pos := _pos_figura(c, k, n)
		if t == "dormido":
			pos = c + Vector3(0, 0, 4.55)
			f.pose(Poses.sentado_dormido(), 0.0)
			f.set_meta("sentado", true)
			f.rotation.y = 0.0  # de espaldas al respaldo del banco (que está en +Z)
		else:
			f.pose(Poses.reirse() if k % 2 == 0 else Poses.reposo(), 0.0)
			f.borracho = 0.6 if t == "tambaleante" else 0.0
			f.rotation.y = atan2(pos.x - c.x, pos.z - c.z) + randf_range(-0.6, 0.6)  # hacia el centro del corro
		f.position = pos
		if Barrios.valor(id, "barrio", "regla", "") == "transparentes":
			# Fantasma: los que esperan son fantasmas transparentes que flotan.
			var cont := Materiales.hacer_fantasma(f.mat)
			var prof := Materiales.profundidad_fantasma(f.mat)
			for mi in f.mallas:
				if mi.material_override == f.mat:
					mi.material_override = prof
			f.mat.set_shader_parameter("transparencia", 1.0)
			cont.set_shader_parameter("transparencia", 1.0)
			var alto := Numeros.f("fantasmas", "altura_flotar")
			var bal := Numeros.f("fantasmas", "balanceo")
			var fase := randf() * TAU
			var tw := f.create_tween().set_loops()
			tw.tween_method(func(t: float) -> void:
				f.position.y = alto + sin(t + fase) * bal
				Materiales.pies_fantasma(f.mat, f.global_position.y)
				, 0.0, TAU, TAU / 2.6)
		info.figuras.append(f)


func _pos_figura(c: Vector3, k: int, n: int) -> Vector3:
	var a := TAU * float(k) / float(maxi(n, 1)) + 0.4
	return c + Vector3(sin(a), 0, cos(a)) * 2.2


func _quitar_figuras(info: Dictionary) -> void:
	for f in info.figuras:
		if is_instance_valid(f):
			f.queue_free()
	info.figuras.clear()


func _crear_vecinos() -> void:
	var k := 0
	for p: Vector3 in sitios.get("vecinos", []):
		var v := Vecino.new()
		v.semilla = 40 + k * 13
		v.jugador = jugador
		v.hud = hud
		contenido.add_child(v)
		v.position = p
		v.rotation.y = randf() * TAU
		vecinos.append(v)
		k += 1


func _crear_objetos() -> void:
	var b := Partida.barrio(id)
	var n := 0
	for p: Vector3 in sitios.get("basura", []):
		_rompible("b%d" % n, p, false, b)
		n += 1
	# Lo escondido: al fondo de los callejones de comida y dinero.
	var e := 0
	for p: Vector3 in sitios.get("escondidos", []):
		_rompible("e%d" % e, p, true, b)
		e += 1


func _rompible(rid: String, p: Vector3, especial: bool, b: Dictionary) -> void:
	if rid in b.objetos_rotos:
		return
	var o := Rompible.new()
	o.id = rid
	o.especial = especial
	contenido.add_child(o)
	o.position = p
	o.roto.connect(func(r: Rompible) -> void:
		Partida.barrio(id).objetos_rotos.append(r.id))


func _crear_maestro() -> void:
	if str(cfg.get_value("personajes", "maestro", "")) == "":
		figura_maestro = null
		return
	var b := Partida.barrio(id)
	figura_maestro = Cuerpo.new()
	contenido.add_child(figura_maestro)
	figura_maestro.construir(Aspectos.de(str(cfg.get_value("personajes", "maestro"))))
	var p: Vector3 = cfg.get_value("mapa", "maestro")
	figura_maestro.position = p
	var hacia: Vector3 = sitios.puerta_sala - p
	if hacia.length() < 0.5:
		hacia = sitios.sala_n
	figura_maestro.rotation.y = atan2(-hacia.x, -hacia.z)  # mirando a la puerta
	figura_maestro.pose(_pose_maestro(bool(b.maestro_vencido)), 0.0)
	if str(cfg.get_value("personajes", "maestro")) == "enterrado":
		# El Enterrado: solo asoma la cabeza de la arena (apartado 11).
		figura_maestro.position.y = -1.45
	if str(cfg.get_value("personajes", "maestro")) == "calvo":
		EnemigoCalvo.poner_silla(figura_maestro)
	if str(cfg.get_value("personajes", "maestro")) == "medium":
		EnemigoMedium.poner_mesa(figura_maestro)
		figura_maestro.position.y += Numeros.f("medium", "altura_flotar")


## Cómo espera cada maestro a que lo encuentren.
func _pose_maestro(vencido: bool) -> Dictionary:
	if vencido:
		return Poses.reposo()
	match str(cfg.get_value("personajes", "maestro")):
		"alvaro":
			return Poses.limpiarse()
		"enterrado":
			return Poses.reposo()
		"don_palco":
			# Sentado en su palco, bien despierto, mirando el partido.
			return Poses.mezclar(Poses.sentado_dormido(), {"cabeza": Vector3(6, 0, 0), "torso": Vector3(4, 0, 0)})
		"dona_paca":
			# Sentada en su banco, con el bolso en el regazo.
			return Poses.mezclar(Poses.sentado_dormido(), {"cabeza": Vector3(-4, 0, 0), "torso": Vector3(-2, 0, 0),
				"hombro_d": Vector3(30, 0, 6), "codo_d": Vector3(70, 0, 0), "hombro_i": Vector3(30, 0, -6), "codo_i": Vector3(70, 0, 0)})
		"calvo":
			# En su silla de ruedas, con las manos en las ruedas, mirando al frente.
			return EnemigoCalvo.pose_silla()
		"medium":
			# En su mesa camilla, con las manos sobre la mesa, esperando.
			return EnemigoMedium.pose_mesa()
		"mayordomo":
			# De pie, muy tieso, con las dos manos a la espalda: espera.
			return Poses.mezclar(Poses.reposo(), {"cabeza": Vector3(-6, 0, 0),
				"hombro_d": Vector3(-58, 0, 26), "codo_d": Vector3(96, 0, 0), "hombro_i": Vector3(-58, 0, -26), "codo_i": Vector3(96, 0, 0)})
	return Poses.sentado_dormido()


func _crear_vendedor() -> void:
	vendedor = Cuerpo.new()
	contenido.add_child(vendedor)
	vendedor.construir(Aspectos.vecino(7))
	vendedor.position = sitios.vendedor
	vendedor.pose(Poses.reposo(), 0.0)
	vendedor.set_meta("yaw_base", vendedor.rotation.y)


## El jefe espera en la puerta de su bar. Tras vencerle, ofrece la revancha.
func _crear_jefe_en_puerta() -> void:
	figura_jefe = Cuerpo.new()
	contenido.add_child(figura_jefe)
	figura_jefe.construir(Aspectos.de(str(cfg.get_value("personajes", "jefe"))))
	if str(cfg.get_value("personajes", "jefe")) == "pirata":
		EnemigoPirata.vestir(figura_jefe, true)
	_jefe_junto_a_la_puerta()
	figura_jefe.borracho = 0.5 if str(cfg.get_value("personajes", "jefe")) == "borracho" else 0.0
	figura_jefe.pose(Poses.reirse(), 0.0)
	if str(cfg.get_value("personajes", "jefe")) == "casa":
		# La Casa Encantada no tiene cuerpo: la figura existe pero no se ve nunca.
		for hijo in figura_jefe.get_children():
			if hijo is Node3D:
				(hijo as Node3D).visible = false


## El jefe espera junto a su puerta, mirando a la calle.
func _jefe_junto_a_la_puerta() -> void:
	var n: Vector3 = sitios.jefe_n
	var lat := Vector3(n.z, 0, -n.x)
	figura_jefe.position = sitios.puerta_jefe + lat * 1.8 + n * 1.2
	figura_jefe.rotation.y = atan2(-n.x, -n.z)


## Calles a otros barrios: las cerradas llevan barrera hasta vencer al jefe.
func _poner_barreras() -> void:
	for s in sitios.get("salidas", []):
		if not _salida_abierta(s):
			barreras[s.a] = constructor.poner_barrera(s, contenido)


func _salida_abierta(s: Dictionary, bid: String = "") -> bool:
	if not str(s.a) in Barrios.lista():
		return false  # barrio aún sin construir
	var abre := str(s.abre)
	match abre:
		"siempre":
			return true
		"jefe_vencido":
			return bool(Partida.barrio(id if bid == "" else bid).jefe_vencido)
	# «otro:jefe_vencido»: la abre el jefe de otro barrio (de Fantasma se
	# vuelve por Cayetano para ir a Superhéroes).
	if abre.ends_with(":jefe_vencido"):
		return bool(Partida.barrio(abre.get_slice(":", 0)).jefe_vencido)
	return false


## Quita las barreras que ya se pueden abrir, en todos los barrios (la que
## abre un jefe puede estar en otro barrio).
func _abrir_salidas() -> void:
	for bid: String in ciudad:
		var e: Dictionary = ciudad[bid]
		for s in (e.sitios as Dictionary).get("salidas", []):
			if _salida_abierta(s, bid) and (e.barreras as Dictionary).has(s.a):
				var b: Node3D = e.barreras[s.a]
				(e.barreras as Dictionary).erase(s.a)
				var tw := create_tween()
				tw.tween_property(b, "position:y", -4.5, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				tw.tween_callback(b.queue_free)


# ---------------------------------------------------------------------
#  Juego
# ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if jugador == null:
		return
	Estadisticas.sumar("tiempo", Tiempo.real_delta)
	_t_explorar -= delta
	if _t_explorar <= 0.0:
		_t_explorar = 0.25
		if minimapa.descubrir(jugador.global_position):
			_actualizar_marcas()
	_t_visibles -= delta
	if _t_visibles <= 0.0:
		_t_visibles = 0.3
		_actualizar_visibles()
	if _menu != null or _cinematica:
		return
	hud.interaccion.text = ""
	if pelea == null:
		_comprobar_peleas()
		_comprobar_cambio()
		_interacciones()
	_tutorial_comer()
	# Navegador: Esc suelta el ratón sin que llegue la tecla al juego.
	if Entrada.raton_soltado_por_el_navegador() and _menu == null and not _cinematica and not (pelea and pelea.fase == "dialogo"):
		_abrir_pausa()


func _unhandled_input(event: InputEvent) -> void:
	if _cinematica or (pelea and pelea.fase == "dialogo"):
		return
	if event.is_action_pressed("menu") and _menu == null:
		get_viewport().set_input_as_handled()
		_abrir_pausa()
	elif event.is_action_pressed("inventario") and _menu == null:
		get_viewport().set_input_as_handled()
		_abrir_inventario()
	elif event.is_action_pressed("mapa") and pelea == null:
		get_viewport().set_input_as_handled()
		_alternar_mapa()


func _comprobar_peleas() -> void:
	var b := Partida.barrio(id)
	var pj := jugador.global_position
	var radio: float = cfg.get_value("mapa", "radio_pelea")
	if not bool(b.jefe_vencido):
		for info in puntos.values():
			if info.ganado:
				continue
			var d := Vector2(pj.x - info.pos.x, pj.z - info.pos.z).length()
			if info.bloqueado:
				if d > radio + 1.5:
					info.bloqueado = false
				continue
			# Al acercarse, los matones se giran hacia el jugador
			if d < 14.0:
				for f in info.figuras:
					if is_instance_valid(f) and not f.get_meta("sentado", false):
						var off: Vector3 = pj - f.global_position
						f.rotation.y = lerp_angle(f.rotation.y, atan2(-off.x, -off.z), 0.08)
			if d < radio - 1.0:
				_empezar_punto(info)
				return
		var cj: Vector3 = cfg.get_value("mapa", "jefe")
		var dj: float = Vector2(pj.x - cj.x, pj.z - cj.z).length()
		if dj < float(cfg.get_value("mapa", "radio_jefe")) - 0.5 and not pelea_actual.get("bloqueado_jefe", false):
			_empezar_jefe(false)
			return
		elif dj > 12.0:
			pelea_actual.erase("bloqueado_jefe")
	if figura_maestro == null:
		return  # el barrio final no tiene maestro
	var sala: Rect2 = sitios.sala_maestro
	if not bool(b.maestro_vencido) and sala.grow(-0.6).has_point(Vector2(pj.x, pj.z)) and not pelea_actual.get("bloqueado_maestro", false):
		_empezar_maestro()
	elif not sala.grow(1.0).has_point(Vector2(pj.x, pj.z)):
		pelea_actual.erase("bloqueado_maestro")


func _interacciones() -> void:
	var pj := jugador.global_position
	var b := Partida.barrio(id)
	# El vendedor se gira hacia el jugador cuando se acerca.
	var ov := pj - vendedor.global_position
	var yaw_v: float = atan2(-ov.x, -ov.z) if Vector2(ov.x, ov.z).length() < 6.0 else float(vendedor.get_meta("yaw_base", 0.0))
	vendedor.rotation.y = lerp_angle(vendedor.rotation.y, yaw_v, 0.1)
	if pj.distance_to(sitios.puesto) < 2.8:
		var precio := Numeros.i("comida", "precio_buena")
		hud.interaccion.text = tr("PUESTO_COMPRAR") % [Ajustes.nombre_tecla("interactuar"), tr(Comida.clave_nombre("buena")), precio]
		if Input.is_action_just_pressed("interactuar"):
			_comprar(precio)
	elif bool(b.jefe_vencido) and pj.distance_to(sitios.puerta_jefe) < 4.0:
		hud.interaccion.text = tr("JEFE_REVANCHA") % Ajustes.nombre_tecla("interactuar")
		if Input.is_action_just_pressed("interactuar"):
			_empezar_jefe(true)
	elif sitios.has("gimnasio") and pj.distance_to(sitios.gimnasio) < 2.0:
		hud.interaccion.text = tr("GIMNASIO_CERRADO")


func _comprar(precio: int) -> void:
	if int(Partida.d.dinero) < precio:
		hud.mostrar_mensaje(tr("PUESTO_SIN_DINERO"), 2.5)
		Sonido.efecto("no", -2.0)
		return
	if not Partida.anadir_comida("buena"):
		hud.mostrar_mensaje(tr("BOTIN_NO_CABE"), 2.5)
		Sonido.efecto("no", -2.0)
		return
	Partida.anadir_dinero(-precio)
	Sonido.efecto("moneda", 0.0)
	vendedor.aplastar(2.0)
	hud.bocadillos.decir(vendedor, tr("PUESTO_GRACIAS"), 2.0)


func _tutorial_comer() -> void:
	if Partida.d.tutoriales.has("comer"):
		return
	if jugador.r.vida < jugador.r.vida_max * 0.5 and not (Partida.d.comida as Array).is_empty():
		Partida.d.tutoriales["comer"] = true
		hud.mostrar_tutorial(tr("TUTORIAL_COMER") % Ajustes.nombre_tecla("comer"), 6.0)


func _actualizar_contador() -> void:
	hud.fijar_barrio(tr(cfg.get_value("barrio", "nombre")), Barrios.matones_restantes(id).size(), Numeros.i("barrio_" + id, "matones"))


func _liberado(bid: String = "") -> bool:
	var quien := id if bid == "" else bid
	var b := Partida.barrio(quien)
	return bool(b.jefe_vencido) or Barrios.matones_restantes(quien).is_empty()


func _actualizar_marcas() -> void:
	minimapa.marcas = _marcas_de(id)


## Marcas de un barrio en sus coordenadas: jefe, puesto, gimnasio, salidas
## abiertas, peleas pendientes y, al liberarlo, el maestro.
func _marcas_de(bid: String) -> Array:
	var e: Dictionary = ciudad[bid]
	var si: Dictionary = e.sitios
	var b := Partida.barrio(bid)
	var m: Array = []
	m.append({"pos": si.puerta_jefe, "tipo": "jefe"})
	m.append({"pos": si.puesto, "tipo": "puesto"})
	if si.has("gimnasio"):
		m.append({"pos": si.gimnasio, "tipo": "gimnasio"})
	for s in si.get("salidas", []):
		if _salida_abierta(s, bid):
			m.append({"pos": s.fin - s.dir * 3.0, "tipo": "salida"})
	for info in (e.puntos as Dictionary).values():
		if not info.ganado and not bool(b.jefe_vencido):
			m.append({"pos": info.pos, "tipo": "pelea"})
	if _liberado(bid) and (e.cfg as ConfigFile).has_section_key("mapa", "maestro"):
		m.append({"pos": (e.cfg as ConfigFile).get_value("mapa", "maestro"), "tipo": "maestro"})
	return m


# ---------------------------------------------------------------------
#  Empezar peleas
# ---------------------------------------------------------------------

func _nueva_pelea(centro: Vector3, radio: float, tipos: Array, op: Dictionary, datos: Dictionary) -> Pelea:
	if flechas and is_instance_valid(flechas):
		flechas.quitar()
		flechas = null
	if not bool(cfg.get_value("barrio", "publico", true)):
		op["publico"] = false  # barrio final: no hay nadie por la calle
	pelea = Pelea.new()
	mundo.add_child(pelea)
	pelea.configurar(jugador, hud, centro, radio, tipos, op)
	pelea.terminada.connect(_al_terminar)
	pelea.maton_vencido.connect(func(_t: String) -> void: _actualizar_contador_en_pelea())
	pelea_actual = datos
	Partida.d.pelea_en_curso = {"tipo": datos.tipo, "id": datos.get("id", ""), "pos": [centro.x, centro.y, centro.z]}
	_guardar_posicion()
	Partida.guardar()
	return pelea


func _empezar_punto(info: Dictionary) -> void:
	var posiciones: Array = []
	for f in info.figuras:
		if is_instance_valid(f):
			posiciones.append(f.global_position)
	_quitar_figuras(info)
	var op := {"banco": info.pos + Vector3(0, 0, 4.55)}
	_opciones_regla(op, "punto")
	if info.reto != "":
		op["reto"] = info.reto
	var p := _nueva_pelea(info.pos, float(cfg.get_value("mapa", "radio_pelea")), info.tipos, op, {"tipo": "punto", "id": info.id})
	if info.reto != "":
		hud.mostrar_tutorial(tr("RETO_" + str(info.reto).to_upper()), 4.0)
	elif op.get("transparentes", false) and not Partida.d.tutoriales.has("transparentes"):
		Partida.d.tutoriales["transparentes"] = true
		hud.mostrar_tutorial(tr("TUTORIAL_TRANSPARENTES"), 7.0)
	p.presentar()


## La regla del barrio entra en sus peleas: en Obras caen objetos (en la
## calle y en el mano a mano, no contra el maestro ni durante la grúa); en
## Playa cae arena en los ojos.
func _opciones_regla(op: Dictionary, tipo: String) -> void:
	if Barrios.regla_actual == "rotativa":
		_regla_rotativa(op, tipo)
		return
	_opciones_de(Barrios.regla_actual, op, tipo)


## Barrio final ([DOC]): en cada pelea vuelve la regla de un barrio
## anterior, nunca la misma dos veces seguidas, y se avisa con un cartel con
## su icono y el barrio del que viene. Las reglas que entran y su barrio, en
## [rotativa] del archivo del barrio.
func _regla_rotativa(op: Dictionary, tipo: String) -> void:
	var de_barrio: Dictionary = cfg.get_value("rotativa", "reglas", {})
	var lista: Array = de_barrio.keys()
	if tipo == "jefe":
		lista = lista.filter(func(r: String) -> bool: return not r in (cfg.get_value("rotativa", "no_contra_jefe", []) as Array))
	var b := Partida.barrio(id)
	var antes := str(b.get("ultima_regla", ""))
	if lista.size() > 1:
		lista.erase(antes)
	if lista.is_empty():
		return
	var r: String = lista[randi() % lista.size()]
	if Pruebas.regla_forzada != "":
		r = Pruebas.regla_forzada
	b["ultima_regla"] = r
	_opciones_de(r, op, tipo)
	if r == "amagos":
		op["amagos"] = true
	op["regla_rotativa"] = r
	if hud and hud.aviso_regla:
		hud.aviso_regla.mostrar(r, str(de_barrio[r]))


func _opciones_de(regla: String, op: Dictionary, tipo: String) -> void:
	match regla:
		"caen_objetos":
			if tipo != "maestro":
				op["objetos_caen"] = true
		"arena_en_los_ojos":
			op["arena"] = true
		"dentaduras":
			# Jubilados: solo saltan de los matones (no de la maestra).
			if tipo != "maestro":
				op["dentaduras"] = true
		"billetes":
			# Cayetano: billetes a los caídos (no contra el maestro).
			if tipo != "maestro":
				op["billetes"] = true
		"transparentes":
			# Fantasma: los matones son fantasmas (la Médium y la Casa no).
			if tipo != "maestro":
				op["transparentes"] = true
		"aterrizajes":
			# Superhéroes: uno de los matones llega volando (dos contra el jefe).
			if tipo == "punto":
				op["aterrizajes"] = Numeros.i("aterrizaje", "por_pelea")
			elif tipo == "jefe":
				op["aterrizajes"] = Numeros.i("aterrizaje", "contra_jefe")


## El Enterrado sale de la arena antes de pelear.
func _salir_de_la_arena() -> void:
	_cinematica = true
	jugador.control = false
	jugador.mirar_hacia(figura_maestro.global_position)
	Efectos.polvo(mundo, figura_maestro.global_position * Vector3(1, 0, 1), 30)
	Sonido.efecto("caida", 0.0, 0.7)
	var tw := create_tween()
	tw.tween_property(figura_maestro, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	figura_maestro.aplastar(3.0)
	await get_tree().create_timer(0.5).timeout
	_cinematica = false
	jugador.control = true


func _empezar_maestro() -> void:
	var tipo := str(cfg.get_value("personajes", "maestro"))
	figura_maestro.visible = false
	var op := {"maestro": tipo, "publico": false, "posiciones": [figura_maestro.global_position * Vector3(1, 0, 1)]}
	var centro: Vector3 = cfg.get_value("mapa", "maestro") + (sitios.sala_n as Vector3) * 1.2
	if tipo == "enterrado":
		# Sale de la arena para pelear (decisión provisional del capítulo 3).
		figura_maestro.visible = true
		centro = cfg.get_value("mapa", "maestro")
		await _salir_de_la_arena()
		figura_maestro.visible = false
	var p := _nueva_pelea(centro, float(cfg.get_value("mapa", "radio_maestro")), [], op, {"tipo": "maestro"})
	Partida.barrio(id).maestro_encontrado = true
	_opciones_regla(p.opciones, "maestro")
	p.presentar(p.jefe)


## Pelea contra el jefe: le acompañan todos los matones que queden (o los 20
## en la revancha). Antes, una cinemática solo lo presenta.
func _empezar_jefe(revancha: bool, tipos_prueba: Array = [], empezar_en: String = "") -> void:
	var tipos: Array = []
	if tipos_prueba == ["-"]:
		tipos = []  # pruebas: el jefe solo
	elif not tipos_prueba.is_empty():
		tipos = tipos_prueba
	elif revancha:
		tipos = RepartoBarrio.tipos(Barrios.total_matones(id), cfg.get_value("personajes", "matones"), str(Partida.d.skin))
	else:
		tipos = Barrios.matones_restantes(id)
	for info in puntos.values():
		_quitar_figuras(info)
	var centro: Vector3 = cfg.get_value("mapa", "jefe")
	await _cinematica_jefe(centro)
	figura_jefe.visible = false
	var op := {"jefe": str(cfg.get_value("personajes", "jefe")), "relevos": true}
	_opciones_regla(op, "jefe")
	if cfg.get_value("barrio", "fases_jefe", "") == "grua":
		op["grua"] = true
		op["puerta_grua"] = sitios.puerta_grua
		op["normal_grua"] = sitios.jefe_n
		op["rect_grua"] = sitios.get("grua_rect", Rect2())
		op["punta_grua"] = sitios.get("punta_grua", sitios.puerta_grua + Vector3(0, 20, 8))
	if cfg.get_value("barrio", "fases_jefe", "") == "arbitro":
		op["linieres"] = true
	if cfg.get_value("barrio", "fases_jefe", "") == "torero":
		op["toro"] = true
	if cfg.get_value("barrio", "fases_jefe", "") == "casa":
		# Fantasma: el salón de la Casa (puertas, paredes y lámparas que hace
		# el constructor), en coordenadas del mundo.
		var raiz := ciudad[id].raiz as Node3D
		var paredes: Array = []
		for info in sitios.get("casa_paredes", []):
			paredes.append({"p": raiz.to_global(info.p), "n": info.n})
		var puertas: Array = []
		for info in sitios.get("casa_puertas", []):
			puertas.append({"nodo": info.nodo, "pie": raiz.to_global(info.pie), "n": info.n})
		op["casa"] = {"puertas": puertas, "paredes": paredes, "lamparas": sitios.get("casa_lamparas", [])}
	if empezar_en != "":
		op["empezar_en"] = empezar_en
	var p := _nueva_pelea(centro, float(cfg.get_value("mapa", "radio_jefe")), tipos, op, {"tipo": "revancha" if revancha else "jefe"})
	p.presentar()


## Presentación del jefe (decisión del autor: solo presentación).
func _cinematica_jefe(centro: Vector3) -> void:
	_cinematica = true
	jugador.control = false
	Tiempo.lento = false
	var tipo := str(cfg.get_value("personajes", "jefe"))
	if tipo == "casa":
		await _cinematica_casa(centro)
		_cinematica = false
		return
	figura_jefe.visible = true
	var puerta: Vector3 = sitios.puerta_jefe
	var n: Vector3 = sitios.jefe_n
	figura_jefe.global_position = puerta + n * 0.4
	figura_jefe.rotation.y = atan2(-n.x, -n.z)
	figura_jefe.pose(Poses.patada_puerta(), 0.12)
	Sonido.efecto("puerta", 2.0)
	jugador.mirar_hacia(puerta)
	jugador.camara.temblor(0.5)
	Sonido.intensidad(0.6)
	await get_tree().create_timer(0.6).timeout
	var tw := create_tween()
	tw.tween_property(figura_jefe, "global_position", puerta + n * 3.0, 1.2)
	figura_jefe.velocidad_andar = 2.0
	figura_jefe.pose(Poses.reposo(), 0.3)
	await tw.finished
	figura_jefe.velocidad_andar = 0.0
	figura_jefe.pose(Poses.mano_a_la_espalda(), 0.3)
	var zoom := create_tween()
	jugador.punos.visible = false
	zoom.tween_property(jugador.camara, "fov_base", 34.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hud.mostrar_cartel(tr(Barrios.nombre_personaje(tipo)).to_upper(), tr("JEFE_DEL_BARRIO") % tr(cfg.get_value("barrio", "nombre")), 3.0)
	Sonido.efecto("presentacion_jefe", 0.0, 1.0, 0.0)
	await get_tree().create_timer(1.6).timeout
	figura_jefe.pose(Poses.reirse(), 0.3)
	figura_jefe.risa = 1.0
	await get_tree().create_timer(1.6).timeout
	figura_jefe.risa = 0.0
	jugador.punos.visible = true
	create_tween().tween_property(jugador.camara, "fov_base", CamaraJugador.FOV_BASE, 0.4).set_trans(Tween.TRANS_CUBIC)
	_cinematica = false


## Presentación de la Casa Encantada: el jugador mira el salón, las puertas
## se abren y se cierran solas y las lámparas se balancean. Sin brillos.
func _cinematica_casa(centro: Vector3) -> void:
	jugador.mirar_hacia(centro + Vector3(0, 1.5, 0))
	Sonido.intensidad(0.6)
	var puertas: Array = sitios.get("casa_puertas", [])
	for k in puertas.size():
		var nodo: Node3D = puertas[k].nodo
		var r0 := nodo.rotation.y
		var tw := nodo.create_tween()
		tw.tween_interval(0.15 * k)
		tw.tween_property(nodo, "rotation:y", r0 - 1.2, 0.18).set_trans(Tween.TRANS_BACK)
		tw.tween_callback(func() -> void: Sonido.efecto("puerta", -4.0, randf_range(0.8, 1.2)))
		tw.tween_property(nodo, "rotation:y", r0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for l: Node3D in sitios.get("casa_lamparas", []):
		var pant := l.get_node("Pantalla") as Node3D
		var tw := pant.create_tween()
		for k in 4:
			tw.tween_property(pant, "rotation:z", 0.35 if k % 2 == 0 else -0.35, 0.3).set_trans(Tween.TRANS_SINE)
		tw.tween_property(pant, "rotation:z", 0.0, 0.3)
	Sonido.efecto("chirrido", 0.0, 0.7)
	jugador.camara.temblor(0.4)
	await get_tree().create_timer(1.2).timeout
	var zoom := create_tween()
	jugador.punos.visible = false
	zoom.tween_property(jugador.camara, "fov_base", 50.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hud.mostrar_cartel(tr(Barrios.nombre_personaje("casa")).to_upper(), tr("JEFE_DEL_BARRIO") % tr(cfg.get_value("barrio", "nombre")), 3.0)
	Sonido.efecto("presentacion_jefe", 0.0, 0.8, 0.0)
	await get_tree().create_timer(3.0).timeout
	jugador.punos.visible = true
	create_tween().tween_property(jugador.camara, "fov_base", CamaraJugador.FOV_BASE, 0.4).set_trans(Tween.TRANS_CUBIC)


func _actualizar_contador_en_pelea() -> void:
	if pelea == null:
		return
	var quedan := Barrios.matones_restantes(id).size()
	if pelea_actual.get("tipo", "") in ["punto", "jefe"]:
		quedan -= pelea.vencidos_matones
	if pelea_actual.get("tipo", "") == "revancha":
		quedan = pelea.total_matones - pelea.vencidos_matones
	hud.fijar_barrio(tr(cfg.get_value("barrio", "nombre")), maxi(quedan, 0), Numeros.i("barrio_" + id, "matones"))


# ---------------------------------------------------------------------
#  Fin de una pelea
# ---------------------------------------------------------------------

func _al_terminar(ganada: bool, info: Dictionary) -> void:
	Partida.d.pelea_en_curso = {}
	if ganada:
		_victoria(info)
	else:
		_derrota()


func _victoria(info: Dictionary) -> void:
	var b := Partida.barrio(id)
	Partida.d.derrotas_seguidas = 0
	Partida.d.peleas_ganadas = int(Partida.d.peleas_ganadas) + 1
	var tipo: String = pelea_actual.get("tipo", "")
	match tipo:
		"punto":
			var p: Dictionary = puntos[pelea_actual.id]
			p.ganado = true
			b.peleas_ganadas.append(p.id)
			b.matones_vencidos = int(b.matones_vencidos) + int(info.vencidos)
		"maestro":
			b.maestro_vencido = true
			Estadisticas.sumar("maestros_vencidos")
			var tec := str(cfg.get_value("personajes", "tecnica_maestro"))
			Partida.aprender_tecnica(tec)
			get_tree().create_timer(3.2, false).timeout.connect(func() -> void:
				figura_maestro.visible = true
				figura_maestro.pose(Poses.reposo(), 0.0)
				if tec == "la_ola":
					# Vuelve a enterrarse al terminar (decisión provisional).
					create_tween().tween_property(figura_maestro, "position:y", -1.45, 1.2).set_delay(1.5)
				hud.mostrar_cartel(tr("TECNICA_APRENDIDA"), tr(Tecnicas.clave_nombre(tec)), 3.0)
				get_tree().create_timer(3.4, false).timeout.connect(func() -> void:
					Partida.d.tutoriales["tecnicas"] = true
					var clave := "TUTORIAL_" + tec.to_upper()
					if tr(clave) == clave:
						clave = "TUTORIAL_TECNICAS"
					hud.mostrar_tutorial(Entrada.texto(clave) % Ajustes.nombre_tecla("concentrar"), 8.0)))
		"jefe", "revancha":
			var total := int(info.get("total", 0))
			var dorado := total >= Barrios.total_matones(id)
			var guantes := str(cfg.get_value("personajes", "guantes_jefe"))
			Partida.anadir_guantes(guantes, total, dorado)
			var primera := not bool(b.jefe_vencido)
			if primera:
				Estadisticas.sumar("jefes_vencidos")
			b.jefe_vencido = true
			for pinfo in puntos.values():
				_quitar_figuras(pinfo)
			get_tree().create_timer(3.4, false).timeout.connect(func() -> void:
				var clave := Guantes.clave_nombre("dorado_" + guantes if dorado else guantes)
				hud.mostrar_cartel(tr("GUANTES_ROBADOS"), tr(clave), 3.5)
				if primera:
					get_tree().create_timer(4.5, false).timeout.connect(_tras_vencer_al_jefe))
			figura_jefe.visible = true
			_jefe_junto_a_la_puerta()
			figura_jefe.pose(Poses.aturdido(), 0.0)
	pelea = null
	_actualizar_contador()
	_actualizar_marcas()
	if tipo == "punto" and _liberado():
		get_tree().create_timer(3.5, false).timeout.connect(func() -> void:
			hud.mostrar_cartel(tr("HUD_LIBERADO"), tr("MAESTRO_EN_EL_MAPA"), 3.5))
	_guardar_posicion()
	Partida.guardar()


## Se abre la calle al barrio siguiente o, si es el último construido,
## sale «Continuará» (apartado 14) y se puede seguir jugando.
func _tras_vencer_al_jefe() -> void:
	var siguiente := str(cfg.get_value("barrio", "siguiente", ""))
	if siguiente != "" and siguiente in Barrios.lista():
		_abrir_salidas()
		_actualizar_marcas()
		hud.mostrar_cartel(tr("CAMINO_ABIERTO"), tr("BARRIO_" + siguiente.to_upper()), 4.0)
		Sonido.efecto("victoria", -2.0, 1.1, 0.0)
		_mensaje(id)
	elif bool(cfg.get_value("barrio", "final", false)):
		_elegir_corona()
	elif not bool(Partida.d.final_visto):
		_continuara()


## El final: qué hace con la corona, una frase y la última escena.
func _elegir_corona() -> void:
	_cinematica = true
	jugador.control = false
	Entrada.capturar(false)
	var e := ElegirCorona.new()
	hud.add_child(e)
	var cual: String = await e.elegido
	Partida.d.corona = cual
	if float(Partida.d.get("tiempo_final", -1.0)) < 0.0:
		Partida.d.tiempo_final = Estadisticas.valor("tiempo")  # el de la clasificación
	Partida.d.final_visto = true
	Partida.d.juego_terminado = true
	Partida.guardar()
	if not Captura.activa():
		Ajustes.leyenda_abierta = true
		Ajustes.guardar()
	Entrada.capturar(not Captura.activa())
	hud.decir_subtitulo(tr("CORONA_HECHO_" + cual.to_upper()), 3.4)
	await get_tree().create_timer(3.6, false).timeout
	hud.fundido(1.0, 1.2)
	await get_tree().create_timer(1.4, false).timeout
	final_del_juego.emit()


func _continuara() -> void:
	Partida.d.final_visto = true
	Partida.guardar()
	hud.mostrar_cartel(tr("CONTINUARA"), tr("CONTINUARA_SUB"), 6.0)
	Sonido.efecto("victoria", 0.0, 0.8, 0.0)


## Perder (apartado 4): un guante se aplasta en la cara, todo se queda en
## negro y el jugador despierta en el suelo con 1 de vida, comida al lado y
## un 10 % menos de dinero. Vuelven todos los matones de esa pelea.
func _derrota() -> void:
	_cinematica = true
	jugador.control = false
	await _guante_en_la_cara()
	var datos := pelea_actual
	if pelea:
		pelea.deshacer()
	pelea = null
	var perdido := int(floor(int(Partida.d.dinero) * Numeros.f("derrota", "dinero_que_se_pierde")))
	Partida.anadir_dinero(-perdido)
	Partida.d.derrotas_seguidas = int(Partida.d.derrotas_seguidas) + 1
	Estadisticas.sumar("derrotas")
	var donde := _pos_tras_derrota(datos)
	match datos.get("tipo", ""):
		"punto":
			var info: Dictionary = puntos[datos.id]
			info.bloqueado = true
			_poner_figuras(info)
		"maestro":
			figura_maestro.visible = true
			figura_maestro.pose(_pose_maestro(false), 0.0)
			if str(cfg.get_value("personajes", "maestro")) == "enterrado":
				figura_maestro.position.y = -1.45  # se vuelve a enterrar
			pelea_actual["bloqueado_maestro"] = true
		"jefe", "revancha":
			figura_jefe.visible = true
			_jefe_junto_a_la_puerta()
			figura_jefe.pose(Poses.reirse(), 0.0)
			pelea_actual["bloqueado_jefe"] = true
			if not bool(Partida.barrio(id).jefe_vencido):
				for info in puntos.values():
					if not info.ganado and info.figuras.is_empty():
						_poner_figuras(info)
	var bloqueos := {}
	for k in ["bloqueado_jefe", "bloqueado_maestro"]:
		if pelea_actual.has(k):
			bloqueos[k] = true
	pelea_actual = bloqueos
	Partida.d.pelea_en_curso = {}
	_actualizar_contador()
	_actualizar_marcas()
	await get_tree().create_timer(0.8).timeout
	_despertar(donde)


func _guante_en_la_cara() -> void:
	var g := Materiales.malla_con(ModelosObjetos.guante_fp("campeon", false), Materiales.personaje())
	jugador.camara.add_child(g)
	g.position = Vector3(0.05, -0.05, -3.2)
	g.rotation_degrees = Vector3(80, 180, 0)
	g.scale = Vector3.ONE * 2.2
	Tiempo.factor_extra = 0.35
	var tw := create_tween()
	tw.tween_property(g, "position", Vector3(0, -0.02, -0.18), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Tiempo.factor_extra = 1.0
	Sonido.efecto("ko", 2.0, 0.9, 0.0)
	hud.fundido(1.0, 0.05)
	await get_tree().create_timer(1.3).timeout
	g.queue_free()


func _pos_tras_derrota(datos: Dictionary) -> Vector3:
	var centro := Vector3.ZERO
	var radio := 6.0
	match datos.get("tipo", ""):
		"punto":
			centro = puntos[datos.id].pos
			radio = float(cfg.get_value("mapa", "radio_pelea"))
		"maestro":
			return sitios.puerta_sala + (sitios.sala_n as Vector3) * 2.5
		_:
			centro = cfg.get_value("mapa", "jefe")
			radio = float(cfg.get_value("mapa", "radio_jefe"))
	var desde := jugador.global_position - centro
	desde.y = 0
	if desde.length() < 0.5:
		desde = Vector3(0, 0, -1)
	# Fuera del corro, hacia una calle abierta
	var mejor := centro + desde.normalized() * (radio + 2.5)
	for k in 8:
		var a := TAU * k / 8.0
		var p := centro + Vector3(sin(a), 0, cos(a)) * (radio + 2.5)
		if _abierto(p) and not _abierto(mejor):
			mejor = p
	return mejor


func _abierto(p: Vector3) -> bool:
	for d in [Vector3.ZERO, Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)]:
		if not ConstructorBarrio.libre(plano, p + d):
			return false
	return true


func _pos_despertar_guardada() -> Vector3:
	var pc: Dictionary = Partida.d.pelea_en_curso
	var datos := {"tipo": pc.get("tipo", "punto"), "id": pc.get("id", "")}
	if datos.tipo == "punto" and not puntos.has(datos.id):
		return jugador.global_position
	if pc.has("pos"):
		jugador.global_position = Vector3(pc.pos[0], 0.05, pc.pos[2])
	Partida.anadir_dinero(-int(floor(int(Partida.d.dinero) * Numeros.f("derrota", "dinero_que_se_pierde"))))
	Partida.d.derrotas_seguidas = int(Partida.d.derrotas_seguidas) + 1
	Estadisticas.sumar("derrotas")
	if datos.tipo == "punto":
		puntos[datos.id].bloqueado = true
	elif datos.tipo == "maestro":
		pelea_actual["bloqueado_maestro"] = true
	else:
		pelea_actual["bloqueado_jefe"] = true
	var p := _pos_tras_derrota(datos)
	Partida.d.pelea_en_curso = {}
	return p


func _despertar(donde: Vector3) -> void:
	_cinematica = true
	jugador.control = false
	jugador.global_position = donde + Vector3(0, 0.05, 0)
	jugador.velocity = Vector3.ZERO
	jugador.r.vida = Numeros.f("derrota", "vida_al_despertar")
	jugador.r.vida_cambiada.emit(jugador.r.vida, jugador.r.vida_max)
	jugador.r.energia = jugador.r.energia_max
	jugador.tumbado = 1.0
	Partida.d.despertar_en_el_suelo = false
	Partida.d.vida = jugador.r.vida
	ComidaSuelo.soltar(mundo, donde + jugador.global_basis.x * 0.5 - jugador.global_basis.z * 1.6, "recuperacion")
	var ch := Chiribitas.poner(mundo, jugador, 0.55)
	hud.modo_pelea(false)
	hud.fundido(0.0, 1.4)
	_guardar_posicion()
	Partida.guardar()
	await get_tree().create_timer(1.2).timeout
	hud.decir_subtitulo(tr("DESPERTAR_DONDE_ESTOY"), 2.4)
	await get_tree().create_timer(1.8).timeout
	var tw := create_tween()
	tw.tween_property(jugador, "tumbado", 0.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	ch.quitar()
	jugador.control = true
	_cinematica = false


# ---------------------------------------------------------------------
#  Menús, mapa y guardado
# ---------------------------------------------------------------------

func _pausar(si: bool) -> void:
	if si:
		hud.ocultar_cartel()
	get_tree().paused = si
	Entrada.capturar(not si and not Captura.activa())
	Entrada.bloqueada = si


func _abrir_pausa() -> void:
	var m := MenuPausa.new()
	m.en_pelea = pelea != null and pelea.fase != "fin"
	_menu = m
	hud.add_child(m)
	_pausar(true)
	m.seguir.connect(_cerrar_menu)
	m.guardar.connect(func() -> void:
		_guardar_posicion()
		Partida.guardar()
		hud.mostrar_mensaje(tr("PARTIDA_GUARDADA"), 2.0)
		_cerrar_menu())
	m.salir.connect(_salir)


func _abrir_inventario() -> void:
	var inv := Inventario.new()
	inv.se_puede_cambiar = pelea == null or pelea.fase == "presentacion"
	_menu = inv
	hud.add_child(inv)
	_pausar(true)
	inv.cambiado.connect(func() -> void: jugador.actualizar_guantes())
	inv.cerrado.connect(func() -> void:
		_menu = null
		_pausar(false))


func _cerrar_menu() -> void:
	if _menu:
		_menu.queue_free()
	_menu = null
	_pausar(false)


## Mapa de la ciudad (tecla M): todos los barrios; clic en uno para verlo de
## cerca con su ficha.
func _alternar_mapa() -> void:
	if mapa and is_instance_valid(mapa):
		mapa.queue_free()
		mapa = null
		_menu = null
		_pausar(false)
		return
	if _menu != null:
		return
	mapa = MapaCiudad.new()
	mapa.entradas = _entradas_mapa()
	for rv in ConstructorBarrio.ciudad().get("reservados", []):
		mapa.reservados.append({"rect": Rect2(float(rv.origen[0]), float(rv.origen[1]), float(rv.tam[0]), float(rv.tam[1])), "campeon": str(rv.id) == "campeon"})
	mapa.jugador_pos = Vector2(jugador.global_position.x, jugador.global_position.z) + (ciudad[id].origen as Vector2)
	mapa.jugador_yaw = jugador.global_rotation.y
	mapa.actual = id
	mapa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mapa.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.raiz.add_child(mapa)
	mapa.cerrar.connect(_alternar_mapa)
	_menu = mapa
	_pausar(true)


## Los barrios de la cadena y, si no está en ella, el activo: un barrio al
## que aún no se llega andando (Superhéroes antes de que exista Ajedrez) se
## entra directo, con la prueba, y también sale en la ciudad y en su mapa.
func _lista_ciudad() -> Array:
	var lista := Barrios.lista()
	if not id in lista:
		lista.append(id)
	return lista


## Lo que el mapa de la ciudad sabe de cada barrio construido.
func _entradas_mapa() -> Array:
	var r: Array = []
	var lista := _lista_ciudad()
	for k in lista.size():
		var bid: String = lista[k]
		if not ciudad.has(bid):
			continue
		var e: Dictionary = ciudad[bid]
		var c: ConfigFile = e.cfg
		var b := Partida.barrio(bid)
		var anterior: String = lista[k - 1] if k > 0 else ""
		var abierto := anterior == "" or bool(Partida.barrio(anterior).jefe_vencido)
		var conocido := bool(b.visitado) or bid == id
		var marcas: Array = []
		if conocido:
			var ex: Dictionary = minimapa.explorado if bid == id else e.explorado
			for mk in _marcas_de(bid):
				var celda := Vector2i(floori(mk.pos.x / minimapa.celda), floori(mk.pos.z / minimapa.celda))
				if not mk.tipo in ["jefe", "gimnasio", "maestro", "salida"] and not ex.has(celda):
					continue  # como en el minimapa: solo lo ya visto
				marcas.append({"pos": Vector2(mk.pos.x, mk.pos.z) + (e.origen as Vector2), "tipo": mk.tipo})
		var estado := ""
		var color := Estilo.CREMA
		if bool(b.jefe_vencido):
			estado = tr("MAPA_LIBERADO")
			color = Color(0.45, 0.9, 0.45)
		elif not abierto:
			# En la casilla, corto (en alemán no cabía); el porqué, en la ficha.
			estado = tr("MAPA_CERRADO_CORTO")
			color = Estilo.ROJO
		elif not conocido:
			estado = tr("MAPA_SIN_VISITAR")
			color = Estilo.CIAN
		else:
			var quedan := Barrios.matones_restantes(bid).size()
			estado = tr("MAPA_QUEDAN") % quedan if quedan > 0 else tr("MAPA_JEFE_ESPERA")
			color = Estilo.AMARILLO
		r.append({
			"id": bid, "rect": e.rect, "tex": _textura(bid), "explorado": e.explorado, "marcas": marcas,
			"nombre": tr(c.get_value("barrio", "nombre")) if conocido or abierto else "???",
			"capitulo": tr(c.get_value("barrio", "capitulo", "CAPITULO_1")),
			"conocido": conocido, "abierto": abierto, "estado": estado, "color": color,
			"info": _info_barrio(bid) if conocido else [["", tr("MAPA_AUN_NO") if abierto
				else tr("MAPA_CERRADO") % tr(Barrios.valor(anterior, "barrio", "nombre"))]],
		})
	return r


## La ficha de un barrio: líneas [etiqueta, valor].
func _info_barrio(bid: String) -> Array:
	var e: Dictionary = ciudad[bid]
	var c: ConfigFile = e.cfg
	var b := Partida.barrio(bid)
	var r: Array = []
	var total := Barrios.total_matones(bid)
	var quedan := Barrios.matones_restantes(bid).size()
	r.append([tr("MAPA_MATONES"), "%d / %d" % [total - quedan, total]])
	var n_puntos := (e.puntos as Dictionary).size()
	var ganadas := 0
	for info in (e.puntos as Dictionary).values():
		if info.ganado:
			ganadas += 1
	r.append([tr("MAPA_PELEAS"), "%d / %d" % [ganadas, n_puntos]])
	var jefe := str(c.get_value("personajes", "jefe"))
	r.append([tr("MAPA_JEFE"), tr(Barrios.nombre_personaje(jefe)) + " · " + (tr("MAPA_VENCIDO") if bool(b.jefe_vencido) else tr("MAPA_TE_ESPERA"))])
	var g := str(c.get_value("personajes", "guantes_jefe"))
	var col: Dictionary = Partida.d.coleccion.get(g, {})
	var estado_g := tr("MAPA_POR_CONSEGUIR")
	if not col.is_empty():
		estado_g = tr("MAPA_DORADOS") if bool(col.get("dorado", false)) else tr("MAPA_CONSEGUIDOS")
	r.append([tr("MAPA_GUANTES"), tr(Guantes.clave_nombre(g)) + " · " + estado_g])
	var maestro := str(c.get_value("personajes", "maestro", ""))
	var tec := str(c.get_value("personajes", "tecnica_maestro", ""))
	if maestro == "":
		pass  # barrio final: no hay maestro
	elif bool(b.maestro_vencido):
		r.append([tr("MAPA_MAESTRO"), tr(Barrios.nombre_personaje(maestro)) + " · " + tr("MAPA_TE_ENSENO") % tr(Tecnicas.clave_nombre(tec))])
	elif _liberado(bid):
		r.append([tr("MAPA_MAESTRO"), tr("MAPA_MAESTRO_VISIBLE")])
	else:
		r.append([tr("MAPA_MAESTRO"), tr("MAPA_MAESTRO_OCULTO")])
	var regla := str(c.get_value("barrio", "regla", ""))
	r.append([tr("MAPA_PELIGRO"), tr({"caen_objetos": "MAPA_REGLA_CAEN", "arena_en_los_ojos": "MAPA_REGLA_ARENA", "amagos": "MAPA_REGLA_AMAGOS", "dentaduras": "MAPA_REGLA_DENTADURAS", "billetes": "MAPA_REGLA_BILLETES", "aterrizajes": "MAPA_REGLA_ATERRIZAJES", "transparentes": "MAPA_REGLA_TRANSPARENTES"}.get(regla, "MAPA_REGLA_NINGUNA"))])
	var escondidos: Array = (e.sitios as Dictionary).get("escondidos", [])
	var rotos := 0
	for o in b.objetos_rotos:
		if str(o).begins_with("e"):
			rotos += 1
	r.append([tr("MAPA_ESCONDITES"), "%d / %d" % [rotos, escondidos.size()]])
	r.append([tr("MAPA_EXPLORADO"), "%d %%" % _explorado_pct(bid)])
	return r


## Parte de las calles del barrio que ya se ha visto.
func _explorado_pct(bid: String) -> int:
	var e: Dictionary = ciudad[bid]
	var celda := Numeros.f("mapa", "tamano_celda")
	if not e.has("celdas_calle"):
		var lista: Array[Vector2i] = []
		var r: Rect2 = e.rect
		for cx in int(ceil(r.size.x / celda)):
			for cz in int(ceil(r.size.y / celda)):
				if ConstructorBarrio.libre(e.plano, Vector3((cx + 0.5) * celda, 0, (cz + 0.5) * celda)):
					lista.append(Vector2i(cx, cz))
		e["celdas_calle"] = lista
	var calles: Array[Vector2i] = e.celdas_calle
	if calles.is_empty():
		return 0
	var vistas := 0
	var ex: Dictionary = minimapa.explorado if bid == id else e.explorado
	for k in calles:
		if ex.has(k):
			vistas += 1
	return roundi(100.0 * vistas / calles.size())


## Salir al menú. En plena pelea cuenta como derrota: se ve el guante en la
## cara y, al volver, el jugador está en el suelo.
func _salir() -> void:
	var en_pelea := pelea != null and pelea.fase != "fin"
	_cerrar_menu()
	if en_pelea:
		Partida.d.despertar_en_el_suelo = true
		Partida.guardar()
		_cinematica = true
		jugador.control = false
		await _guante_en_la_cara()
	else:
		_guardar_posicion()
		Partida.guardar()
		await hud.fundido(1.0, 0.4).finished
	salir_al_menu.emit()


func _guardar_posicion() -> void:
	var p := jugador.global_position
	Partida.d.posicion = [p.x, 0.0, p.z]
	Partida.d.yaw = jugador.rotation.y
	Partida.d.vida = jugador.r.vida
	_guardar_explorado()


func _guardar_explorado() -> void:
	var lista: Array = []
	for k: Vector2i in minimapa.explorado:
		lista.append("%d,%d" % [k.x, k.y])
	Partida.barrio(id).explorado = lista


# ---------------------------------------------------------------------
#  Pruebas: saltar a una fase (Pruebas.gd) y provocar la regla con F6/F7
# ---------------------------------------------------------------------

func probar_fase(fase: String) -> void:
	var tipos_reserva := RepartoBarrio.tipos(Numeros.i("jefe", "matones_reservados"), cfg.get_value("personajes", "matones"), str(Partida.d.skin))
	match fase:
		"maestro":
			jugador.global_position = sitios.puerta_sala + (sitios.sala_n as Vector3) * 2.0
			_empezar_maestro()
		"jefe":
			jugador.global_position = (cfg.get_value("mapa", "jefe") as Vector3) + Vector3(0, 0.05, 5.0)
			_empezar_jefe(false)
		"inyeccion", "gigante1", "gigante2", "gigante3":
			# Barrio final: el campeón solo; se inyecta enseguida o empieza ya
			# gigante en la fase pedida.
			var b := Partida.barrio(id)
			for info in puntos.values():
				if not info.ganado:
					b.peleas_ganadas.append(info.id)
					info.ganado = true
					_quitar_figuras(info)
			jugador.global_position = (cfg.get_value("mapa", "jefe") as Vector3) + Vector3(0, 0.05, 8.0)
			await _empezar_jefe(false, ["-"], fase)
			if fase.begins_with("gigante") and pelea and pelea.jefe is EnemigoCampeon:
				(pelea.jefe as EnemigoCampeon).probar_gigante(int(fase.substr(7)))
		"grua", "capataz", "pirata", "arbitro", "costurera", "torero", "morado", "casa":
			# El jefe con sus 5 reservados, sin relevos delante.
			var b := Partida.barrio(id)
			for info in puntos.values():
				if not info.ganado:
					b.peleas_ganadas.append(info.id)
					info.ganado = true
					_quitar_figuras(info)
			jugador.global_position = (cfg.get_value("mapa", "jefe") as Vector3) + Vector3(0, 0.05, 5.0)
			_empezar_jefe(false, tipos_reserva, "capataz" if fase == "capataz" else "")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and jugador:
		# Cerrar en plena pelea: «pelea_en_curso» sigue marcado y al volver
		# cuenta como derrota.
		if pelea == null:
			_guardar_posicion()
		Partida.guardar()
