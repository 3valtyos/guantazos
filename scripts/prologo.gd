class_name Prologo
extends Node
## Prólogo (apartado 2): al protagonista lo echan del gimnasio, el
## entrenador le tira por error los guantes del campeón, vuelve a casa
## andando, se le acerca una pandilla, se pone los guantes (desde aquí los
## puños se ven siempre) y pelea contra alguien aún peor que él mientras
## los bocadillos explican pegar, la energía y esquivar.

signal terminado

const ID_BARRIO := "borrachos"

var cfg: ConfigFile
var marco: MarcoMundo
var mundo: Node3D
var jugador: Jugador
var hud: Hud
var sitios := {}
var plano := {}
var n_puerta := Vector3(0, 0, 1)  ## hacia dónde da la puerta del gimnasio
var eje := Vector3(0, 0, 1)  ## hacia dónde se va andando (donde aparece la pandilla)
var entrenador: Cuerpo
var pandilla: Array[Cuerpo] = []
var pelea: Pelea
var fase := "inicio"  ## inicio, andar, pandilla, pelea, fin
var _bolsa: Node3D
var _consejos := {}  ## qué tutoriales de la pelea se han enseñado
var _t_pelea := 0.0
var _golpes_dados := 0
var flechas: FlechasCamino  ## el camino a casa


func _ready() -> void:
	cfg = Barrios.cargar(ID_BARRIO)
	Barrios.regla_actual = ""
	Dificultad.nivel_barrio = str(cfg.get_value("barrio", "nivel", "primeros"))
	Dificultad.barrio = ""
	marco = MarcoMundo.new()
	add_child(marco)
	mundo = Node3D.new()
	marco.vista.add_child(mundo)
	Ambiente.crear(mundo)
	var r := ConstructorBarrio.new().construir(ID_BARRIO, mundo)
	sitios = r.sitios
	plano = r.plano
	n_puerta = sitios.gimnasio_n
	Partida.d.guantes_puestos = false
	jugador = Jugador.new()
	mundo.add_child(jugador)
	var puerta: Vector3 = sitios.gimnasio
	# Empieza en la puerta, mirando hacia dentro: le están echando.
	jugador.global_position = puerta + n_puerta * 1.5 + Vector3(0, 0.05, 0)
	jugador.rotation.y = atan2(n_puerta.x, n_puerta.z)  # mirando a la puerta
	jugador.control = false
	hud = Hud.new()
	# En el prólogo aún no escribe el «entrenador»: los consejos son del juego.
	hud.remitente_ayudas = "TELEFONO_CONSEJOS"
	add_child(hud)
	hud.marco = marco
	hud.bocadillos.camara = jugador.camara
	hud.bocadillos.marco = marco
	hud.conectar(jugador)
	hud.modo_pelea(false)
	hud.caja_barrio.visible = false
	entrenador = Cuerpo.new()
	mundo.add_child(entrenador)
	entrenador.construir(Aspectos.de("entrenador"))
	entrenador.global_position = puerta + n_puerta * 0.75
	entrenador.rotation.y = atan2(-n_puerta.x, -n_puerta.z)  # mirando al jugador; los modelos miran hacia -Z
	Sonido.musica(str(cfg.get_value("barrio", "musica", ID_BARRIO)))
	Entrada.capturar(not Captura.activa())
	hud.fundido(1.0, 0.0)
	_echar()


# ---------------------------------------------------------------------
#  1. Le echan del gimnasio
# ---------------------------------------------------------------------

func _echar() -> void:
	await _esperar(0.3)
	hud.fundido(0.0, 0.8)
	entrenador.pose(Poses.empujar(), 0.25)
	await _esperar(0.35)
	Sonido.efecto("empujon", 0.0)
	Sonido.efecto("puerta", -4.0)
	jugador.camara.temblor(0.6)
	var tw := create_tween()
	var atras := jugador.global_position + n_puerta * 2.4
	tw.tween_property(jugador, "global_position", atras, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(jugador, "tumbado", 0.22, 0.45)
	tw.parallel().tween_method(func(a: float) -> void: jugador.cabeza.rotation.x = a, 0.0, deg_to_rad(7.0), 0.45)
	await tw.finished
	Sonido.efecto("caida", -2.0)
	jugador.camara.temblor(0.4)
	entrenador.pose(Poses.reposo(), 0.4)
	await _esperar(0.3)
	await _decir_entrenador("PROLOGO_ENTRENADOR_1")
	await _esperar(0.2)
	await _decir_entrenador("PROLOGO_ENTRENADOR_2")
	# Le tira la bolsa... con los guantes del campeón (por error).
	entrenador.pose(Poses.lanzar(), 0.2)
	_bolsa = Node3D.new()
	mundo.add_child(_bolsa)
	for k in 2:
		var g := Materiales.malla_con(ModelosObjetos.guante_fp("campeon", k == 0), Materiales.personaje())
		_bolsa.add_child(g)
		g.position = Vector3(-0.18 + k * 0.36, 0, 0)
		g.rotation_degrees = Vector3(90, 0, 20 - k * 40)
		g.scale = Vector3.ONE * 0.9
	_bolsa.global_position = entrenador.global_position + Vector3(0, 1.6, 0.3)
	var lat := Vector3(n_puerta.z, 0, -n_puerta.x)
	var destino := jugador.global_position * Vector3(1, 0, 1) + lat * 0.3 - n_puerta * 1.5 + Vector3(0, 0.12, 0)
	var arco := create_tween()
	arco.tween_method(func(t: float) -> void:
		_bolsa.global_position = _bolsa.global_position.lerp(destino, t * 0.5) + Vector3(0, sin(t * PI) * 0.08, 0)
		_bolsa.rotation.x = t * TAU, 0.0, 1.0, 0.6)
	await arco.finished
	_bolsa.global_position = destino
	Sonido.efecto("golpe_objeto", -3.0, 0.8)
	jugador.camara.temblor(0.2)
	# El entrenador vuelve dentro y desaparece tras la puerta.
	entrenador.pose(Poses.reposo(), 0.3)
	entrenador.rotation.y = atan2(n_puerta.x, n_puerta.z)  # se da la vuelta hacia la puerta
	entrenador.velocidad_andar = 1.5
	var dentro := create_tween()
	dentro.tween_property(entrenador, "global_position", (sitios.gimnasio as Vector3) + n_puerta * 0.05, 0.8)
	await dentro.finished
	entrenador.visible = false
	Sonido.efecto("puerta", -2.0, 0.8)
	await _esperar(0.4)
	# Se levanta y mira la bolsa.
	var arriba := create_tween()
	arriba.tween_property(jugador, "tumbado", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	arriba.parallel().tween_method(func(a: float) -> void: jugador.cabeza.rotation.x = a, deg_to_rad(7.0), deg_to_rad(-30.0), 0.9)
	await arriba.finished
	hud.decir_subtitulo(tr("PROLOGO_GUANTES"), 3.2)
	await _esperar(3.0)
	var coger := create_tween()
	coger.tween_property(_bolsa, "global_position", jugador.camara.global_position + Vector3(0, -0.6, -0.4), 0.35)
	coger.parallel().tween_property(_bolsa, "scale", Vector3.ONE * 0.3, 0.35)
	await coger.finished
	_bolsa.queue_free()
	Sonido.efecto("agarre", -4.0)
	var hacia := _calle_abajo()
	jugador.rotation.y = atan2(-hacia.x, -hacia.z)
	jugador.cabeza.rotation.x = deg_to_rad(-4.0)
	jugador.control = true
	fase = "andar"
	# Flechas en el suelo: por aquí se va a casa (y ahí espera la pandilla).
	flechas = FlechasCamino.new()
	mundo.add_child(flechas)
	flechas.jugador = jugador
	if flechas.trazar(plano, jugador.global_position, _primer_punto(), Numeros.f("prologo", "metros_hasta_pandilla")):
		flechas.llegado.connect(func() -> void:
			if fase == "andar":
				eje = flechas.direccion_final()
				eje.y = 0
				eje = eje.normalized()
				fase = "pandilla"
				_pandilla())
	var teclas := "%s %s %s %s" % [Ajustes.nombre_tecla("mover_adelante"), Ajustes.nombre_tecla("mover_izquierda"), Ajustes.nombre_tecla("mover_atras"), Ajustes.nombre_tecla("mover_derecha")]
	if Entrada.tactil:
		teclas = tr("TACTIL_JOYSTICK")
	hud.mostrar_tutorial(Entrada.texto("PROLOGO_A_CASA") % teclas, 8.0)


## Hacia dónde sigue la calle al salir del gimnasio: hacia la pelea más
## cercana (con el plano nuevo la calle sale en diagonal de la plaza).
func _calle_abajo() -> Vector3:
	var d := _primer_punto() - (sitios.gimnasio as Vector3)
	d.y = 0
	return d.normalized()


## La pelea más cercana calle abajo: hacia allí llevan las flechas.
func _primer_punto() -> Vector3:
	var puerta: Vector3 = sitios.gimnasio
	var mejor := puerta + n_puerta * 30.0
	var dist := INF
	for pt in cfg.get_value("puntos", "lista", []):
		var d: Vector3 = (pt.pos as Vector3) - puerta
		d.y = 0
		if d.length() < dist and d.normalized().dot(n_puerta) > 0.3:
			dist = d.length()
			mejor = pt.pos
	return mejor


func _decir_entrenador(clave: String) -> void:
	entrenador.aplastar(-2.0)
	hud.bocadillos.decir(entrenador, tr(clave), 2.4)
	await _esperar(2.3)


# ---------------------------------------------------------------------
#  2. De camino a casa: la pandilla
# ---------------------------------------------------------------------

func _process(delta: float) -> void:
	Estadisticas.sumar("tiempo", Tiempo.real_delta)
	match fase:
		"andar":
			var lejos := jugador.global_position - (sitios.gimnasio as Vector3)
			lejos.y = 0
			if lejos.length() > Numeros.f("prologo", "metros_hasta_pandilla"):
				eje = lejos.normalized()
				fase = "pandilla"
				_pandilla()
		"pelea":
			_tutoriales_pelea(delta)


func _pandilla() -> void:
	jugador.control = false
	hud.ocultar_tutorial()
	if flechas:
		flechas.quitar()
		flechas = null
	var p := jugador.global_position
	p.y = 0
	var lat := Vector3(eje.z, 0, -eje.x)
	var centro := p + eje * 4.5
	# La pandilla llega por la calle; más cerca si delante hay edificios.
	var lejos := 16.0
	while lejos > 7.0 and not ConstructorBarrio.libre(plano, p + eje * lejos):
		lejos -= 1.0
	var tipos := ["peor_que_tu", "tambaleante", "cunado", "camarero"]
	for k in tipos.size():
		var c := Cuerpo.new()
		mundo.add_child(c)
		c.construir(Aspectos.de(tipos[k]))
		var x := -3.0 + k * 2.0
		c.global_position = p + eje * (lejos + float(k % 2) * 1.5) + lat * x
		c.rotation.y = atan2(eje.x, eje.z)  # andan hacia el jugador
		c.velocidad_andar = 1.6
		pandilla.append(c)
		var tw := create_tween()
		var hasta := centro + lat * (x * 0.8) + eje * (1.6 + float(k % 2) * 0.8)
		if k == 0:
			hasta = centro + eje * 0.6
		tw.tween_property(c, "global_position", hasta, 3.4).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			c.velocidad_andar = 0.0
			c.pose(Poses.reirse(), 0.3) if k > 0 else c.pose(Poses.guardia(), 0.3))
	jugador.mirar_hacia(centro + eje * 6.0)
	hud.decir_subtitulo(tr("PROLOGO_PANDILLA"), 3.0)
	Sonido.intensidad(0.5)
	await _esperar(3.6)
	var espera := Dialogo.decir(hud, Dialogo.frase_de("peor_que_tu"), Dialogo.voz_de("peor_que_tu"), pandilla[0])
	pandilla[0].aplastar(-2.0)
	await _esperar(espera)
	# Se pone los guantes: desde aquí los puños se ven siempre.
	Partida.d.guantes_puestos = true
	jugador.punos.mostrar = true
	jugador.punos.entrar()
	Sonido.efecto("agarre", 0.0)
	Sonido.efecto("golpe", -6.0, 0.7)
	hud.decir_subtitulo(tr("PROLOGO_PONERSE"), 2.2)
	await _esperar(1.6)
	_empezar_pelea(centro)


func _empezar_pelea(centro: Vector3) -> void:
	# Los de la pandilla se apartan y hacen de público; pelea solo el peor.
	for c in pandilla:
		c.queue_free()
	pandilla.clear()
	pelea = Pelea.new()
	mundo.add_child(pelea)
	pelea.configurar(jugador, hud, centro, float(cfg.get_value("mapa", "radio_pelea", 5.5)), ["peor_que_tu"], {"posiciones": [centro + eje * 1.2]})
	pelea.terminada.connect(_al_terminar)
	if not jugador.golpe_acertado.is_connected(_al_acertar):
		jugador.golpe_acertado.connect(_al_acertar)
	pelea.empezar_sin_presentacion()
	jugador.control = true
	jugador.bloquear_punos(0.25)
	# Al principio solo para golpes: primero se aprende a pegar.
	for e in pelea.enemigos:
		e.en_combate = false
		e.cuerpo.pose(Poses.guardia(), 0.2)
	_consejos = {}
	_t_pelea = 0.0
	_golpes_dados = 0
	fase = "pelea"
	hud.mostrar_tutorial(Entrada.texto("TUTORIAL_PEGAR") % [Ajustes.nombre_tecla("punetazo_izquierdo"), Ajustes.nombre_tecla("punetazo_derecho")], 60.0)
	_consejos["pegar"] = true


## Bocadillos de la pelea, en orden: pegar → energía → esquivar.
func _tutoriales_pelea(delta: float) -> void:
	if pelea == null or pelea.fase != "pelea":
		return
	_t_pelea += delta
	# No cae hasta que el jugador haya visto cómo se esquiva.
	if not _consejos.has("probado"):
		for e in pelea.enemigos:
			e.vida = maxf(e.vida, e.vida_max * Numeros.f("prologo", "vida_minima_hasta_esquivar"))
	if not _consejos.has("energia") and (_golpes_dados >= Numeros.i("prologo", "golpes_antes_de_energia") or jugador.r.energia < jugador.r.energia_max * 0.6):
		_consejos["energia"] = true
		_consejos["t_energia"] = _t_pelea
		hud.mostrar_tutorial(tr("TUTORIAL_ENERGIA"), 60.0)
	if _consejos.has("energia") and not _consejos.has("ataca") and _t_pelea - float(_consejos.t_energia) > Numeros.f("prologo", "segundos_antes_de_atacar"):
		_consejos["ataca"] = true
		for e in pelea.enemigos:
			e.en_combate = true
	if _consejos.has("ataca") and not _consejos.has("esquivar") and not pelea.ataques_pendientes().is_empty():
		_consejos["esquivar"] = true
		hud.mostrar_tutorial(Entrada.texto("TUTORIAL_ESQUIVAR") % Ajustes.nombre_tecla("concentrar"), 60.0)
		jugador.golpe_recibido.connect(func(_d: float) -> void: _consejos["probado"] = true, CONNECT_ONE_SHOT)
		if not jugador.esquiva.is_connected(_al_esquivar):
			jugador.esquiva.connect(_al_esquivar)


func _al_acertar(_o: Node, _d: float) -> void:
	_golpes_dados += 1


func _al_esquivar(acierto: bool) -> void:
	_consejos["probado"] = true
	if acierto and fase == "pelea" and not _consejos.has("contra"):
		_consejos["contra"] = true
		hud.mostrar_tutorial(tr("TUTORIAL_CONTRAATACAR"), 5.0)


func _al_terminar(ganada: bool, _info: Dictionary) -> void:
	hud.ocultar_tutorial()
	if not ganada:
		# Contra el peor no se pierde el prólogo: se levanta y repite.
		fase = "fin"
		await _esperar(1.0)
		hud.fundido(1.0, 0.4)
		await _esperar(0.6)
		var centro := pelea.centro
		pelea.deshacer()
		jugador.tumbado = 0.0
		jugador.control = true
		jugador.r.vida = jugador.r.vida_max
		jugador.r.energia = jugador.r.energia_max
		jugador.global_position = centro - eje * 4.0 + Vector3(0, 0.05, 0)
		jugador.rotation.y = atan2(-eje.x, -eje.z)
		hud.fundido(0.0, 0.6)
		hud.mostrar_mensaje(tr("PROLOGO_OTRA_VEZ"), 3.0)
		_empezar_pelea(centro)
		return
	fase = "fin"
	await _esperar(3.4)
	hud.ocultar_mensaje()
	var frase := Dialogo.del_protagonista()
	var espera := Dialogo.decir(hud, frase, Dialogo.voz_de(str(Partida.d.skin)), null)
	await _esperar(espera)
	await _esperar(0.6)
	var tw := hud.fundido(1.0, 1.0)
	await tw.finished
	Partida.d.prologo_hecho = true
	Partida.d.vida = jugador.r.vida
	Partida.d.posicion = [jugador.global_position.x, 0.0, jugador.global_position.z]
	Partida.d.yaw = jugador.rotation.y
	Partida.guardar()
	terminado.emit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
