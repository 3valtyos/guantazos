class_name EnemigoAbrazafarolas
extends Enemigo
## El Abrazafarolas: agarra al jugador para que otros le peguen.
## El agarre se avisa con los brazos abiertos y se esquiva saltando
## hacia atrás (W). Si atrapa, hay que soltarse alternando clics.

func empezar_ataque() -> void:
	if randf() < 0.65:
		combo_restante = 0
		_preparar_golpe("bajo", "agarre")
		if ataque:
			ataque.dano = Dificultad.dano_recibido(Numeros.f("abrazafarolas", "dano_agarre"))
	else:
		super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	return Poses.brazos_abiertos() if especial == "agarre" else super(lado, especial)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	return Poses.abrazar() if especial == "agarre" else super(lado, especial)


func _al_acertar(a: Ataque) -> void:
	if a.especial != "agarre" or jugador.agarrado():
		return
	jugador.agarrar(self)
	cambiar("agarrando")
	cuerpo.pose(Poses.abrazar(), 0.15)
	Sonido.efecto("agarre", 0.0)
	if pelea and pelea.hud and not Partida.d.tutoriales.has("agarre"):
		Partida.d.tutoriales["agarre"] = true
		pelea.hud.mostrar_tutorial(Entrada.texto("TUTORIAL_AGARRE"), 4.0)


func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "agarrando":
		return false
	_frenar(delta)
	var adelante := -jugador.global_basis.z
	adelante.y = 0
	global_position = global_position.lerp(jugador.global_position + adelante.normalized() * 1.15, 1.0 - exp(-12.0 * delta))
	cuerpo.aplastar(sin(t_estado * 20.0) * 0.08)
	if t_estado >= Numeros.f("abrazafarolas", "segundos_maximos_agarrado"):
		jugador.soltar()
		_soltar(false)
	return true


func soltado_por_jugador() -> void:
	_soltar(true)


func _soltar(por_jugador: bool) -> void:
	cambiar("aturdido" if por_jugador else "recuperar")
	cuerpo.pose(Poses.aturdido() if por_jugador else _pose_guardia(), 0.2, Tween.TRANS_BACK, Tween.EASE_OUT)
	var atras := global_position - jugador.global_position
	atras.y = 0
	velocity = atras.normalized() * (7.0 if por_jugador else 3.0)
	if por_jugador:
		Sonido.efecto("soltarse", 0.0)
		jugador.camara.temblor(0.3)


func morir(dir: Vector3, tipo_golpe: String) -> void:
	if jugador and jugador.agarrado():
		jugador.soltar()
	super(dir, tipo_golpe)
