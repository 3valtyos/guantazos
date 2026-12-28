class_name EnemigoPirata
extends Enemigo
## El pirata, jefe de Playa ([DOC] capítulo 3 provisional): barba negra, pata
## de palo, garfio, parche, tatuaje y un loro. El garfio llega a 5 m con 1 s de
## aviso: si engancha, acerca al jugador y termina con un cabezazo (daño 18).
## Se esquiva de lado (A o D) como cualquier golpe. El loro va aparte
## (LoroPirata).

var loro: LoroPirata
var cadena: Linea3D
var _con_garfio := false
var _ya_tiro := false  ## ya decidió si lanza el garfio en este turno
## Estadísticas (pruebas)
var garfios := 0
var enganches := 0


## Pone el garfio y la pata de palo (y un loro quieto si no pelea).
static func vestir(c: Cuerpo, con_loro_quieto: bool) -> void:
	c.cambiar_pieza("mano_i", ModelosObjetos.playa("garfio"), Vector3(0, -0.02, 0))
	c.cambiar_pieza("rodilla_i", ModelosObjetos.playa("pata_palo"), Vector3(0, -0.07, 0))
	if con_loro_quieto:
		var l := Materiales.malla_con(ModelosObjetos.playa("loro"), c.mat)
		l.position = (c.j.hombro_d as Node3D).position + Vector3(0.02, 0.14, 0.02)
		c.j.torso.add_child(l)


func _al_crear() -> void:
	vestir(cuerpo, false)
	cadena = Linea3D.new(0.035, Color(0.5, 0.5, 0.55))
	cadena.visible = false
	add_child(cadena)
	loro = LoroPirata.new()
	add_child(loro)
	loro.montar(self)


func _alcance() -> float:
	return Numeros.f("pirata", "garfio_alcance") if _con_garfio else super()


func _acercarse(delta: float, dist: float) -> void:
	if tiene_turno and not _ya_tiro and not detras_del_jugador():
		_ya_tiro = true
		var lejos := dist >= Numeros.f("pirata", "garfio_minimo") and dist <= Numeros.f("pirata", "garfio_alcance")
		if lejos and randf() < Numeros.f("pirata", "prob_garfio"):
			_frenar(delta)
			combo_restante = 0
			_con_garfio = true
			var lado := "derecha" if randf() < 0.5 else "izquierda"
			# [DOC] 1 s de aviso, sea cual sea la dificultad.
			_preparar_golpe(lado, "garfio", Numeros.f("pirata", "garfio_aviso") / maxf(_duracion_aviso(), 0.05))
			if ataque:
				ataque.dano = Dificultad.dano_recibido(Numeros.f("pirata", "garfio_dano"))
				garfios += 1
			return
	super(delta, dist)


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "garfio":
		return super(lado, especial)
	# Echa atrás el brazo del garfio, girando el cuerpo.
	return Poses.espejo(Poses.mezclar(Poses.tirar(true), {"torso": Vector3(4, -25, 0)}))


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "garfio":
		return super(lado, especial)
	return Poses.espejo(Poses.tirar(false))


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "garfio":
		Sonido.efecto("garfio", -2.0)


func _proceso_tipo(_delta: float, _dist: float) -> bool:
	# La cadena va del garfio al jugador mientras vuela (o lo trae).
	if estado in ["golpe", "tirando"] and _con_garfio:
		var desde: Vector3 = cuerpo.j.mano_i.global_position
		var hasta := jugador.global_position + Vector3(0, 1.3, 0)
		if estado == "golpe" and ataque:
			var k := clampf(1.0 - (ataque.t_impacto - pelea.reloj) / Numeros.f("enemigos", "duracion_golpe"), 0.0, 1.0)
			if ataque.resuelto == "esquivado":
				hasta = ataque.pos_jugador_inicio + Vector3(0, 1.3, 0) + global_basis.x * (1.2 if ataque.lado == "derecha" else -1.2)
			hasta = desde.lerp(hasta, k)
		hasta += (desde - hasta).normalized() * 0.35
		cadena.tender(desde, hasta)
	else:
		cadena.visible = false
	if estado == "tirando":
		_frenar(_delta)
		return true
	return false


func _resolver(a: Ataque) -> void:
	if a.especial != "garfio":
		super(a)
		return
	var acierta := golpe_acierta(a)
	if not acierta:
		_con_garfio = false
		super(a)
		return
	pelea.quitar_ataque(a)
	ataque = null
	_tirar(a)


## Engancha: trae al jugador hasta delante y le da un cabezazo.
func _tirar(a: Ataque) -> void:
	enganches += 1
	cambiar("tirando")
	Sonido.efecto("agarre", 0.0, 0.8)
	jugador.camara.temblor(0.3)
	var desde := jugador.global_position
	var hacia := desde - global_position
	hacia.y = 0
	var hasta := global_position + hacia.normalized() * Numeros.f("pirata", "distancia_cabezazo")
	hasta.y = desde.y
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(jugador) and estado == "tirando":
			jugador.global_position = desde.lerp(hasta, t * t)
		, 0.0, 1.0, Numeros.f("pirata", "segundos_tirar"))
	tw.tween_callback(func() -> void:
		if estado != "tirando":
			return
		cadena.visible = false
		_con_garfio = false
		cuerpo.pose(Poses.mezclar(Poses.guardia(), {"torso": Vector3(28, 0, 0), "cabeza": Vector3(30, 0, 0)}), 0.08, Tween.TRANS_EXPO, Tween.EASE_OUT)
		cuerpo.aplastar(3.0)
		if jugador.r.vida > 0.0:
			jugador.recibir_golpe(a.dano, self, "alto")
			jugador.camara.temblor(0.6)
			Sonido.efecto("golpe_fuerte", 2.0, 0.7)
		cambiar("recuperar"))


func cancelar_ataque() -> void:
	_con_garfio = false
	if cadena:
		cadena.visible = false
	if estado == "tirando":
		cambiar("recuperar")
	super()


func _fin_ataque() -> void:
	_ya_tiro = false
	_con_garfio = false
	super()


func _al_morir(_t: String) -> void:
	cadena.visible = false
	if loro:
		loro.irse()


## Pruebas: F7 suelta al loro ya.
func provocar(cosa: String) -> void:
	if loro and is_instance_valid(loro):
		loro.provocar(cosa)
