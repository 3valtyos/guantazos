class_name EnemigoAlvaro
extends Enemigo
## Don Álvaro de la Viga, maestro de Obras ([DOC] capítulo 2 provisional):
## un arquitecto pijo con traje que no toca la obra. Pelea con su técnica,
## el Clavo (un puñetazo de arriba abajo: se esquiva con S). De frente se
## cubre, pero cada pocos golpes se para a limpiarse el traje: ese es el
## hueco para pegarle. Enseña el Clavo si pierde.

var _golpes := 0  ## suyos y recibidos desde la última limpieza
var _tutorial := false


func empezar_ataque() -> void:
	if randf() < Numeros.f("alvaro", "prob_clavo"):
		combo_restante = 0
		_preparar_golpe("alto", "clavo")
	else:
		super()


func _pose_guardia() -> Dictionary:
	# Guardia estirada, de señorito: un brazo delante, la barbilla alta.
	return Poses.mezclar(Poses.cubierto(), {"cabeza": Vector3(8, 0, 0), "torso": Vector3(-2, 0, 0)})


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(true) if especial == "clavo" else super(lado, especial)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(false) if especial == "clavo" else super(lado, especial)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "clavo":
		jugador.camara.golpeada(0.0)
		jugador.camara.temblor(0.45)
		Efectos.polvo(get_parent(), jugador.global_position, 14)


func _fin_ataque() -> void:
	_golpes += 1
	if _golpes >= Numeros.i("alvaro", "golpes_para_limpiarse") and estado != "aturdido":
		_limpiarse()
		return
	super()


func _limpiarse() -> void:
	_golpes = 0
	pelea.devolver_turno(self)
	cambiar("limpiandose")
	cuerpo.pose(Poses.limpiarse(), 0.3)
	if pelea.hud:
		pelea.hud.bocadillos.decir(self, tr("ALVARO_LIMPIA"), 1.6)
		if not _tutorial and not Partida.d.tutoriales.has("alvaro"):
			_tutorial = true
			Partida.d.tutoriales["alvaro"] = true
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_ALVARO"), 4.0)


func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "limpiandose":
		return false
	_frenar(delta)
	# Se sacude la manga: el brazo va y viene.
	var p := Poses.limpiarse()
	p["codo_d"] = (p["codo_d"] as Vector3) + Vector3(sin(t_estado * 14.0) * 18.0, 0, 0)
	cuerpo.pose(p, 0.05)
	if t_estado >= Numeros.f("alvaro", "segundos_limpiandose"):
		cambiar("rondar")
		descanso = 0.4
		cuerpo.pose(_pose_guardia(), 0.25, Tween.TRANS_BACK, Tween.EASE_OUT)
	return true


func _defensa(cantidad: float, desde: Node3D, tipo_golpe: String) -> float:
	if estado in ["limpiandose", "aturdido", "golpe", "clavado"] or tipo_golpe.begins_with("tecnica_"):
		return cantidad
	var hacia := desde.global_position - global_position
	hacia.y = 0
	if rad_to_deg((-global_basis.z).angle_to(hacia.normalized())) < 60.0:
		_golpes += 1
		Sonido.efecto("bloqueo", -3.0)
		if _golpes >= Numeros.i("alvaro", "golpes_para_limpiarse") and estado in ["rondar", "acercarse", "cubierto"]:
			# Tanto golpe le ha arrugado el traje: se para a limpiárselo.
			get_tree().create_timer(0.35, false).timeout.connect(func() -> void:
				if is_inside_tree() and estado in ["rondar", "acercarse", "cubierto"]:
					_limpiarse())
		return cantidad * (1.0 - Numeros.f("alvaro", "reduccion_dano"))
	return cantidad
