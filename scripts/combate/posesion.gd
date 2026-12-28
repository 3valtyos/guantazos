class_name Posesion
extends Node
## La Posesión ([DOC] Fantasma, la técnica de la Médium). Excepción cómica de
## este barrio: sin rayos ni brillos. El poseído se queda con los ojos en
## blanco y anda como un sonámbulo, con los brazos por delante. Durante 5 s
## pelea solo a favor del jugador (el jugador sigue con su cámara y sus
## puños): va a por el rival más cercano y le pega. Después vuelve a ser
## enemigo. En la Médium dura 2 s y se queda quieta sin atacar. La Casa no se
## deja poseer. Un poseído es siempre sólido. Números en [tecnica_posesion].

## Para las pruebas.
static var poseidos := 0
static var golpes_a_los_suyos := 0
static var vueltas := 0

var e: Enemigo
var t := 0.0
var dura := 5.0
var quieto := false  ## la Médium: quieta, sin atacar
var _objetivo: Enemigo
var _t_golpe := 0.6
var _ojos_antes := "normal"


static func poseer(en: Enemigo, segundos: float, quieta: bool) -> Posesion:
	if en.poseido:
		en.poseido.t = 0.0
		return en.poseido
	var p := Posesion.new()
	p.name = "Posesion"
	p.e = en
	p.dura = segundos
	p.quieto = quieta
	en.add_child(p)
	en.poseido = p
	p._empezar()
	return p


static func pose_sonambulo() -> Dictionary:
	return {"torso": Vector3(-6, 0, 0), "cabeza": Vector3(10, 0, 18),
		"hombro_d": Vector3(86, 0, 6), "codo_d": Vector3(6, 0, 0), "mano_d": Vector3(0, 0, 0),
		"hombro_i": Vector3(86, 0, -6), "codo_i": Vector3(6, 0, 0), "mano_i": Vector3(0, 0, 0)}


func _empezar() -> void:
	poseidos += 1
	e.cancelar_ataque()
	if e.pelea:
		e.pelea.devolver_turno(e)
	e.cambiar("poseido")
	e.velocity = Vector3.ZERO
	if e.fantasma:
		e.fantasma.poseido = true
	_ojos_antes = str(e.cuerpo.aspecto.get("ojos", "normal"))
	_poner_ojos("en_blanco")
	e.cuerpo.pose(Poses.mezclar(Poses.reposo(), pose_sonambulo()), 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
	e.cuerpo.aplastar(-3.0)
	Sonido.efecto("posesion", -2.0, 1.0)
	if e.pelea and e.pelea.hud:
		e.pelea.hud.bocadillos.decir(e, tr("POSESION_UUUH"), 1.2)


func _poner_ojos(tipo: String) -> void:
	var asp := e.cuerpo.aspecto.duplicate()
	asp["ojos"] = tipo
	e.cuerpo.cambiar_aspecto(asp)


## Lo llama el enemigo cada fotograma mientras está poseído (en lugar de su
## propia cabeza).
func proceso(delta: float) -> void:
	t += delta
	if t >= dura:
		terminar(true)
		return
	if quieto:
		e._frenar(delta)
		# Se balancea un poco, como dormido.
		e.cuerpo.rotation.z = sin(t * 3.0) * 0.06
		return
	if _objetivo == null or not is_instance_valid(_objetivo) or _objetivo.estado == "ko" or _objetivo.caido_del_todo:
		_objetivo = _buscar()
	if _objetivo == null:
		e._frenar(delta)
		e.rotation.y += delta * 1.5  # no encuentra a nadie: da vueltas, perdido
		return
	var hacia := _objetivo.global_position - e.global_position
	hacia.y = 0
	e._mirar_a(hacia, delta, 8.0)
	if hacia.length() > Numeros.f("tecnica_posesion", "distancia_golpe"):
		var v := hacia.normalized() * Numeros.f("tecnica_posesion", "velocidad")
		e.velocity.x = v.x
		e.velocity.z = v.z
		e.velocity.y = 0.0 if e.is_on_floor() else e.velocity.y - 20.0 * delta
	else:
		e._frenar(delta)
		_t_golpe -= delta
		if _t_golpe <= 0.0:
			_t_golpe = Numeros.f("tecnica_posesion", "segundos_entre_golpes")
			_pegar(_objetivo)


func _buscar() -> Enemigo:
	if e.pelea == null:
		return null
	var mejor: Enemigo = null
	var mejor_d := INF
	for o in e.pelea.enemigos_activos():
		if o == e or o.poseido != null or not o.se_puede_poseer():
			continue
		var d := o.global_position.distance_to(e.global_position)
		if d < mejor_d:
			mejor_d = d
			mejor = o
	return mejor


## Un puñetazo de sonámbulo a uno de los suyos. Entre fantasmas sí se tocan:
## el que recibe se vuelve sólido un momento (y el jugador puede pegarle).
func _pegar(o: Enemigo) -> void:
	var lado := "derecha" if randf() < 0.5 else "izquierda"
	e.cuerpo.pose(Poses.golpe(lado), 0.08, Tween.TRANS_EXPO, Tween.EASE_OUT)
	get_tree().create_timer(0.1, false).timeout.connect(func() -> void:
		if not is_instance_valid(e) or e.poseido != self:
			return
		if is_instance_valid(o) and o.estado != "ko" and o.global_position.distance_to(e.global_position) < Numeros.f("tecnica_posesion", "distancia_golpe") + 0.5:
			if o.fantasma:
				o.fantasma.tocar()
			if o.recibir_golpe(Numeros.f("tecnica_posesion", "dano_golpe"), e, "poseido"):
				golpes_a_los_suyos += 1
				if e.pelea and e.pelea.hud and golpes_a_los_suyos % 3 == 1:
					e.pelea.hud.bocadillos.decir(o, tr("POSESION_QUE_HACES"), 1.0)
		e.cuerpo.pose(Poses.mezclar(Poses.reposo(), pose_sonambulo()), 0.2))


## Se acaba: vuelve a ser enemigo (con un momento de «¿qué ha pasado?»).
func terminar(a_tiempo: bool) -> void:
	if not is_instance_valid(e) or e.poseido != self:
		queue_free()
		return
	e.poseido = null
	if e.fantasma:
		e.fantasma.poseido = false
	e.cuerpo.rotation.z = 0.0
	_poner_ojos(_ojos_antes)
	if a_tiempo:
		vueltas += 1
		e.cambiar("rondar")
		e.descanso = maxf(e.descanso, Numeros.f("tecnica_posesion", "descanso_al_volver"))
		e.cuerpo.pose(e._pose_guardia(), 0.25, Tween.TRANS_BACK, Tween.EASE_OUT)
		e.cuerpo.aplastar(2.0)
		Sonido.efecto("posesion", -8.0, 0.7)
		if e.pelea and e.pelea.hud:
			e.pelea.hud.bocadillos.decir(e, tr("POSESION_VUELTA"), 1.2)
	queue_free()
