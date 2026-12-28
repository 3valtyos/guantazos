class_name EnemigoJefeBorracho
extends Enemigo
## El borracho, jefe del capítulo 1.
## Botellazo: se lleva la mano a la espalda (el aviso), saca una botella y
## golpea. Si el jugador lo esquiva entero, la botella se rompe y el
## borracho queda indefenso un momento.

var botella: MeshInstance3D
var _cola_botellazo: Array = []
var _botellazo_esquivado := true
var _indefenso := false


func _al_crear() -> void:
	cuerpo.borracho = 0.45
	botella = Materiales.malla_con(ModelosObjetos.botella(), cuerpo.mat)
	botella.position = Vector3(0, -0.2, 0)
	botella.rotation_degrees = Vector3(180, 0, 0)
	botella.visible = false
	cuerpo.agarrar(botella, "d")


func empezar_ataque() -> void:
	if Dificultad.tecnicas_jefe() >= 1 and randf() < Numeros.f("jefe", "probabilidad_botellazo"):
		var dirs: Array = Numeros.n("jefe", "botellazo_direcciones")
		_cola_botellazo = dirs.slice(1)
		_botellazo_esquivado = true
		combo_restante = 0
		_preparar_golpe(str(dirs[0]), "botellazo")
		Sonido.efecto("botella_saca", -2.0)
		get_tree().create_timer(_aviso_actual * 0.7, false).timeout.connect(func() -> void:
			if is_inside_tree() and estado == "aviso":
				botella.visible = true
				botella.scale = Vector3(0.3, 0.3, 0.3)
				create_tween().tween_property(botella, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
		return
	super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial == "botellazo" and not botella.visible:
		return Poses.mano_a_la_espalda()
	return super(lado, especial)


func _resolver(a: Ataque) -> void:
	if a.especial != "botellazo":
		super(a)
		return
	pelea.quitar_ataque(a)
	ataque = null
	if golpe_acierta(a):
		_botellazo_esquivado = false
		jugador.recibir_golpe(a.dano, self, a.lado)
	else:
		Sonido.efecto("fallo", -4.0)
	if not _cola_botellazo.is_empty() and jugador.r.vida > 0.0:
		var siguiente: String = str(_cola_botellazo.pop_front())
		_preparar_golpe(siguiente, "botellazo", Numeros.f("jefe", "aviso_golpes_seguidos"))
		return
	# Fin del botellazo: la botella se rompe.
	botella.visible = false
	Efectos.cristales(get_parent(), botella.global_position)
	Sonido.efecto("cristal_roto", 2.0)
	if _botellazo_esquivado:
		_indefenso = true
		cambiar("aturdido")
		cuerpo.pose(Poses.aturdido(), 0.25)
		Chiribitas.poner(get_parent(), self, 2.55)
		if pelea.hud and not Partida.d.tutoriales.has("botellazo"):
			Partida.d.tutoriales["botellazo"] = true
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_BOTELLAZO"), 3.0)
	else:
		cambiar("recuperar")
		cuerpo.pose(_pose_guardia(), 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)


func _duracion_recuperar() -> float:
	if _indefenso:
		return Numeros.f("jefe", "segundos_indefenso_botellazo")
	return super()


func _fin_ataque() -> void:
	_indefenso = false
	for n in get_parent().get_children():
		if n is Chiribitas and (n as Chiribitas).objetivo == self and estado != "ko":
			(n as Chiribitas).quitar()
	super()


func morir(dir: Vector3, tipo_golpe: String) -> void:
	botella.visible = false
	super(dir, tipo_golpe)
