class_name Enemigo
extends CharacterBody3D
## Rival de pelea. Ronda alrededor del jugador y, cuando le toca turno,
## se acerca, hace el gesto de aviso y pega. Los tipos concretos
## (Tambaleante, Cuñado...) cambian partes de este comportamiento.

signal vencido(e: Enemigo)
signal golpeado(e: Enemigo, dano: float)

var tipo := "maton"
var cuerpo: Cuerpo
var vida := 60.0
var vida_max := 60.0
var dano := 8.0
var es_jefe := false
var es_maestro := false
var radio_golpe := 0.45
var pelea: Pelea
var jugador: Jugador
var estado := "rondar"
var t_estado := 0.0
var tiene_turno := false
var descanso := 0.0
var ataque: Ataque = null
var combo_restante := 0
var caido_del_todo := false
var en_combate := true  ## false: quieto (cinemáticas, público)
var _angulo_ronda := 0.0
var _orbita := 1.0
var _vel_y := 0.0
var _chiribitas: Chiribitas
var _ultima_mano := "izquierda"
var _lado_proximo := ""
var _aviso_actual := 1.0
var _golpes_recientes := 0
var _t_ultimo_golpe := -99.0
var _segundos_clavado := 0.0
var ataque_anterior_castigo := false  ## el último golpe era del combo por picar en un amago
var _recuperar_extra := 0.0  ## segundos de más aturdido (vendido tras un amago, La Ovación...)
## Dentaduras y muñecos de lana: no cuentan en el contador del barrio, no dan
## botín y no sueltan dentadura.
var extra := false
## Guantes de lana: segundos que le quedan con las manos atadas (no pega).
var atado := 0.0
var _lana_manos: Array[MeshInstance3D] = []
## Cayetano: ya se ha levantado una vez con un billete.
var levantado_con_billete := false
## Maestros: fases, series de golpes y guardia (ver maestria.gd).
var maestria: Maestria = null
var _tono_voz := 1.0  ## cada uno se queja con su voz
var _segundos_rodilla := 0.0  ## Superhéroes: recién aterrizado (un golpe lo tumba)
var tumbado_de_rodillas := false  ## estadísticas (pruebas)
var fantasma: Transparencia = null
var poseido: Posesion = null  ## Fantasma: la Posesión del jugador  ## Fantasma: transparente a ratos (la regla del barrio)


func _ready() -> void:
	_tono_voz = randf_range(0.85, 1.2)
	add_to_group("golpeable")
	add_to_group("enemigo")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var f := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.38
	c.height = 1.8
	f.shape = c
	f.position.y = 0.9
	add_child(f)
	cuerpo = Cuerpo.new()
	add_child(cuerpo)
	cuerpo.construir(_aspecto())
	cuerpo.en_guardia = true
	_angulo_ronda = randf() * TAU
	_orbita = 1.0 if randf() < 0.5 else -1.0
	_al_crear()
	cuerpo.pose(_pose_guardia(), 0.0)


## Para los tipos: ajustes al crearse.
func _al_crear() -> void:
	pass


## Aspecto del modelo (los muñecos de lana copian el de otro tipo).
func _aspecto() -> Dictionary:
	return Aspectos.de(tipo)


func _pose_guardia() -> Dictionary:
	return Poses.guardia()


func se_puede_golpear() -> bool:
	# (Un poseído pelea a tu favor: tus puñetazos no van a por él, salvo la
	# Médium, que se queda quieta y es el momento de pegarle.)
	return estado != "ko" and not caido_del_todo and visible and (fantasma == null or fantasma.solido) \
		and (poseido == null or poseido.quieto)


## ¿Se le puede poseer? (Fantasma: la Casa no se deja.) Transparente sí.
func se_puede_poseer() -> bool:
	return estado != "ko" and not caido_del_todo and visible


func cambiar(e: String) -> void:
	estado = e
	t_estado = 0.0


# ---------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	t_estado += delta
	descanso = maxf(descanso - delta, 0.0)
	if atado > 0.0:
		atado -= delta
		if atado <= 0.0:
			_desatar()
	if not en_combate or jugador == null:
		_frenar(delta)
		return
	if poseido:
		# Poseído: lo mueve la Posesión (pelea a favor del jugador).
		poseido.proceso(delta)
		cuerpo.velocidad_andar = Vector2(velocity.x, velocity.z).length()
		move_and_slide()
		_limitar_arena()
		return
	var hacia := jugador.global_position - global_position
	hacia.y = 0
	var dist := hacia.length()
	if estado not in ["ko", "volando", "caido_solo", "dormido", "clavado", "barrido"]:
		_mirar_a(hacia, delta, 10.0 if estado != "aviso" else 6.0)
	if not _proceso_tipo(delta, dist):
		match estado:
			"rondar":
				_rondar(delta, dist)
			"acercarse":
				_acercarse(delta, dist)
			"aviso":
				_frenar(delta)
				if t_estado >= _aviso_actual:
					_lanzar_golpe()
			"golpe":
				_frenar(delta)
				if ataque and pelea.reloj >= ataque.t_impacto:
					_resolver(ataque)
			"recuperar", "aturdido":
				_frenar(delta)
				if t_estado >= _duracion_recuperar():
					_fin_ataque()
			"rodilla":
				_frenar(delta)
				if t_estado >= _segundos_rodilla:
					cambiar("rondar")
					descanso = 0.4
					cuerpo.pose(_pose_guardia(), 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
					cuerpo.aplastar(-2.0)
			"clavado":
				_frenar(delta)
				if t_estado >= _segundos_clavado:
					cambiar("rondar")
					descanso = 0.6
					cuerpo.pose(_pose_guardia(), 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
					cuerpo.aplastar(-3.0)
					Efectos.polvo(get_parent(), global_position, 10)
			"cubierto":
				_proceso_cubierto(delta)
			"empujar":
				_empujar(delta, dist)
			"volando":
				_volando(delta)
			"barrido":
				velocity = _barrido
				if t_estado >= _segundos_barrido:
					velocity = Vector3.ZERO
					cambiar("aturdido")
					cuerpo.pose(Poses.aturdido(), 0.25)
			"ko":
				_frenar(delta)
				if t_estado >= Numeros.f("enemigos", "segundos_en_el_suelo") and not caido_del_todo:
					_desaparecer()
			_:
				_frenar(delta)
	cuerpo.velocidad_andar = Vector2(velocity.x, velocity.z).length()
	move_and_slide()
	_limitar_arena()


## Para los tipos: devuelve true si ya se ha encargado del estado actual.
func _proceso_tipo(_delta: float, _dist: float) -> bool:
	return false


func _mirar_a(dir: Vector3, delta: float, vel: float) -> void:
	if dir.length() < 0.01:
		return
	var objetivo := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, objetivo, 1.0 - exp(-vel * delta))


func _frenar(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-12.0 * delta))
	velocity.z = lerpf(velocity.z, 0.0, 1.0 - exp(-12.0 * delta))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta


func _ir_hacia(punto: Vector3, vel: float, delta: float) -> void:
	var d := punto - global_position
	d.y = 0
	var v := Vector3.ZERO
	if d.length() > 0.15:
		v = d.normalized() * minf(vel, d.length() * 4.0)
	# Nunca encima del jugador
	if jugador:
		var dj := global_position - jugador.global_position
		dj.y = 0
		if dj.length() < 1.5 and dj.length() > 0.01:
			v += dj.normalized() * (1.5 - dj.length()) * 6.0
	# Separación con los demás enemigos
	if pelea:
		for o in pelea.enemigos_activos():
			if o == self:
				continue
			var s: Vector3 = global_position - o.global_position
			s.y = 0
			var l := s.length()
			if l < 1.3 and l > 0.01:
				v += s.normalized() * (1.3 - l) * 3.0
	velocity.x = lerpf(velocity.x, v.x, 1.0 - exp(-8.0 * delta))
	velocity.z = lerpf(velocity.z, v.z, 1.0 - exp(-8.0 * delta))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta


func _limitar_arena() -> void:
	if pelea == null or estado == "volando":
		return
	var off := global_position - pelea.centro
	off.y = 0
	var rad := pelea.radio - 0.5
	if off.length() > rad:
		global_position = pelea.centro + off.normalized() * rad + Vector3(0, global_position.y - pelea.centro.y, 0)


func _rondar(delta: float, dist: float) -> void:
	_angulo_ronda += _orbita * delta * 0.35
	if randf() < delta * 0.25:
		_orbita = -_orbita
	var espera := Numeros.f("enemigos", "distancia_espera")
	var punto := jugador.global_position + Vector3(sin(_angulo_ronda), 0, cos(_angulo_ronda)) * espera
	if pelea:
		var fuera := punto - pelea.centro
		fuera.y = 0
		if fuera.length() > pelea.radio - 1.0:
			# El sitio de ronda se sale del corro: gira hacia dentro.
			var al_centro := pelea.centro - jugador.global_position
			var ang_c := atan2(al_centro.x, al_centro.z)
			_angulo_ronda = lerp_angle(_angulo_ronda, ang_c, delta * 1.5)
			punto = pelea.centro + fuera.normalized() * (pelea.radio - 1.0)
	# Que no se quede detrás del jugador sin necesidad: tiende a ponerse delante
	var vel := Numeros.f("enemigos", "velocidad") * 0.7
	if dist < espera - 0.8:
		vel *= 1.3
	_ir_hacia(punto, vel, delta)
	if tiene_turno and descanso <= 0.0:
		cambiar("acercarse")


func _acercarse(delta: float, dist: float) -> void:
	_acercarse_cuerpo(delta, dist)


## Acercarse para pegar cuerpo a cuerpo (lo normal). Los tipos que a veces
## lanzan cosas (el árbitro) lo usan cuando no les toca lanzar.
func _acercarse_cuerpo(delta: float, dist: float) -> void:
	if not tiene_turno:
		cambiar("rondar")
		return
	var alcance := _alcance()
	if detras_del_jugador():
		# Nunca pega por la espalda: primero empuja (si se puede) o se pone delante.
		if pelea.puede_empujar():
			pelea.empujon_usado()
			cambiar("empujar")
			cuerpo.pose(Poses.guardia(), 0.15)
			return
		var lado := jugador.global_basis.x * (1.0 if (global_position - jugador.global_position).dot(jugador.global_basis.x) > 0 else -1.0)
		_ir_hacia(jugador.global_position - jugador.global_basis.z * 2.0 + lado * 1.5, Numeros.f("enemigos", "velocidad"), delta)
		return
	if dist > alcance * 0.95:
		var dir := (jugador.global_position - global_position)
		dir.y = 0
		_ir_hacia(jugador.global_position - dir.normalized() * alcance * 0.85, Numeros.f("enemigos", "velocidad"), delta)
		return
	empezar_ataque()


## Distancia desde la que pega (la señal de obra llega más lejos).
func _alcance() -> float:
	return Numeros.f("enemigos", "alcance_golpe")


func detras_del_jugador() -> bool:
	var off := global_position - jugador.global_position
	off.y = 0
	var adelante := -jugador.global_basis.z
	adelante.y = 0
	return rad_to_deg(adelante.normalized().angle_to(off.normalized())) > Numeros.f("enemigos", "cono_frontal_grados")


# ---------------------------------------------------------------------
#  Atacar
# ---------------------------------------------------------------------

func empezar_ataque() -> void:
	# Los maestros encadenan golpes con sus series (maestria.gd), no con esto.
	combo_restante = 0 if maestria else maxi(Dificultad.golpes_seguidos() - 1, 0)
	if randf() < _prob_amago():
		combo_restante = 0
		_preparar_golpe(_elegir_lado(), "", 1.0, true)
		return
	_preparar_golpe(_elegir_lado())


## Para los tipos: probabilidad de que un ataque sea un amago (0 = nunca).
func _prob_amago() -> float:
	# Barrio final: en las peleas en que vuelve la regla de los amagos,
	# amaga cualquiera.
	if pelea and pelea.opciones.get("amagos", false):
		return Numeros.f("rotativa", "prob_amago")
	return 0.0


func _elegir_lado() -> String:
	if _lado_proximo != "":
		var l := _lado_proximo
		_lado_proximo = ""
		return l
	var opciones := ["derecha", "izquierda", "alto", "bajo"]
	return opciones[randi() % opciones.size()]


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	if atado > 0.0:
		_forcejear()
		return
	var dur := _duracion_aviso() * factor_aviso
	if maestria:
		dur *= maestria.factor_aviso()
		maestria.serie_activa = true
		maestria.nuevo_ataque()
	_aviso_actual = dur
	ataque = Ataque.new(self, lado, pelea.reloj + dur + Numeros.f("enemigos", "duracion_golpe"), Dificultad.dano_recibido(dano))
	ataque.especial = especial
	ataque.amago = amago
	if amago:
		pelea.amago_empezado(self)
	ataque.pos_jugador_inicio = jugador.global_position
	pelea.registrar_ataque(ataque)
	cambiar("aviso")
	cuerpo.pose(_pose_aviso(lado, especial), dur * 0.85, Tween.TRANS_QUAD, Tween.EASE_OUT)
	Sonido.efecto("aviso", -16.0, 1.0, 0.15)


func _pose_aviso(lado: String, _especial: String) -> Dictionary:
	return Poses.aviso(lado)


func _pose_golpe(lado: String, _especial: String) -> Dictionary:
	return Poses.golpe(lado)


func _duracion_aviso() -> float:
	return Dificultad.aviso()


func _duracion_recuperar() -> float:
	if maestria and maestria.en_mitad_de_serie() and _recuperar_extra <= 0.0:
		return Maestria.N("pausa_serie")
	if estado == "aturdido":
		return Numeros.f("enemigos", "recuperacion_si_lo_esquivan") + _recuperar_extra
	return Numeros.f("enemigos", "recuperacion_tras_golpe")


func _lanzar_golpe() -> void:
	cambiar("golpe")
	if ataque and ataque.amago:
		# El amago: arranca el golpe y lo frena a medias.
		cuerpo.pose(_pose_aviso(ataque.lado, ""), Numeros.f("enemigos", "duracion_golpe"), Tween.TRANS_BACK, Tween.EASE_OUT)
		cuerpo.aplastar(-1.5)
		Sonido.efecto("zas", -14.0, 1.3, 0.1)
		return
	if ataque:
		cuerpo.pose(_pose_golpe(ataque.lado, ataque.especial), Numeros.f("enemigos", "duracion_golpe"), Tween.TRANS_EXPO, Tween.EASE_OUT)
	Sonido.efecto("zas", -6.0, 0.8, 0.1)


## El golpe llega: ¿acierta?
func _resolver(a: Ataque) -> void:
	pelea.quitar_ataque(a)
	ataque = null
	ataque_anterior_castigo = a.especial == "combo_amago"
	if a.amago:
		_resolver_amago(a)
		return
	var acierta := golpe_acierta(a)
	if acierta:
		jugador.recibir_golpe(a.dano, self, a.lado)
		_al_acertar(a)
		if estado == "golpe":
			cambiar("recuperar")
			cuerpo.pose(_pose_guardia(), 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
	else:
		_al_fallar(a)
		if estado == "golpe":
			cambiar("aturdido" if a.resuelto == "esquivado" else "recuperar")
			if a.resuelto != "esquivado":
				cuerpo.pose(_pose_guardia(), 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)


## Un amago nunca hace daño. Si el jugador no pulsó nada, el enemigo queda
## vendido un momento; si picó, mete el combo entero (salvo el primer matón
## que los usa, que solo amaga para que se aprendan).
func _resolver_amago(a: Ataque) -> void:
	if a.resuelto == "fallado":
		if pelea.amago_con_combo(self):
			_combo_castigo()
			return
		cambiar("recuperar")
		cuerpo.pose(_pose_guardia(), 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
		return
	_recuperar_extra = Numeros.f("amagos", "segundos_vendido") - Numeros.f("enemigos", "recuperacion_si_lo_esquivan")
	cambiar("aturdido")
	cuerpo.pose(Poses.aturdido(), 0.25)
	Sonido.efecto("fallo", -6.0)
	pelea.amago_aguantado(self)


## El castigo por picar en un amago: el combo entero, golpe tras golpe, sin
## posibilidad de esquivarlo (ya se ha pulsado).
func _combo_castigo() -> void:
	combo_restante = maxi(Numeros.i("amagos", "golpes_combo") - 1, 0)
	_preparar_golpe(_elegir_lado(), "combo_amago", Numeros.f("amagos", "aviso_combo") / maxf(_duracion_aviso(), 0.05))
	if ataque:
		ataque.resuelto = "fallado"
		ataque.dano *= Numeros.f("amagos", "dano_combo")


func golpe_acierta(a: Ataque) -> bool:
	if a.resuelto == "esquivado":
		return false
	if a.resuelto == "fallado":
		return true
	if jugador.r.vida <= 0.0:
		return false
	# Nunca llega un golpe por la espalda.
	if detras_del_jugador():
		return false
	var off := jugador.global_position - global_position
	off.y = 0
	if off.length() > _alcance() + 0.45:
		return false
	if a.lado == "alto" and jugador.agachado():
		return false
	# Apartarse andando, sin concentración.
	var mov := jugador.global_position - a.pos_jugador_inicio
	mov.y = 0
	var lateral := mov.dot(global_basis.x)  # + = hacia la derecha del enemigo = izquierda del jugador
	var umbral := Numeros.f("esquiva", "distancia_para_esquivar_andando")
	if a.lado == "derecha" and lateral >= umbral:
		return false
	if a.lado == "izquierda" and -lateral >= umbral:
		return false
	return true


func _al_acertar(_a: Ataque) -> void:
	pass


func _al_fallar(a: Ataque) -> void:
	if a.resuelto == "esquivado":
		cuerpo.pose(Poses.aturdido(), 0.25)
		Sonido.efecto("fallo", -6.0)
		if maestria:
			maestria.al_esquivado()


func _fin_ataque() -> void:
	var tras_aturdir := _recuperar_extra > 0.0
	_recuperar_extra = 0.0
	if maestria and not tras_aturdir and maestria.otro_golpe():
		# Serie: el siguiente golpe enseguida, aunque hayan esquivado el anterior.
		_preparar_golpe(_elegir_lado(), "", Maestria.N("aviso_serie"))
		return
	if maestria:
		maestria.fin_serie()
	if combo_restante > 0 and estado != "aturdido":
		combo_restante -= 1
		var castigo := ataque_anterior_castigo
		_preparar_golpe(_elegir_lado(), "combo_amago" if castigo else "", (Numeros.f("amagos", "aviso_combo") / maxf(_duracion_aviso(), 0.05)) if castigo else Numeros.f("jefe", "aviso_golpes_seguidos"))
		if castigo and ataque:
			ataque.resuelto = "fallado"
		return
	pelea.devolver_turno(self)
	descanso = Numeros.f("enemigos", "descanso_entre_ataques") * randf_range(0.8, 1.3) * Dificultad.ritmo()
	if Barrios.regla_actual == "pegan_sin_ritmo":
		descanso += randf() * Numeros.f("tambaleante", "retraso_extra_maximo")
	cambiar("rondar")
	cuerpo.pose(_pose_guardia(), 0.3)


func cancelar_ataque() -> void:
	if ataque:
		pelea.quitar_ataque(ataque)
		ataque = null
	combo_restante = 0
	if maestria:
		maestria.fin_serie()


func _empujar(delta: float, dist: float) -> void:
	if dist > 1.1 and t_estado < 2.0:
		_ir_hacia(jugador.global_position, Numeros.f("enemigos", "velocidad") * 1.2, delta)
		return
	_frenar(delta)
	cuerpo.pose(Poses.empujar(), 0.1, Tween.TRANS_EXPO, Tween.EASE_OUT)
	if not Tiempo.lento:
		jugador.empujado(global_position)
	cambiar("recuperar")


# ---------------------------------------------------------------------
#  Recibir
# ---------------------------------------------------------------------

## Devuelve false si el golpe ha sido parado (guardia, bandeja...).
func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	if not se_puede_golpear():
		return false
	if fantasma:
		Transparencia.golpes_en_solido += 1
	if estado == "rodilla" and cantidad > 0.0:
		# Superhéroes: recién aterrizado, con la rodilla en el suelo: un golpe lo tumba.
		cantidad = maxf(cantidad, vida + 1.0)
		tumbado_de_rodillas = true
		if pelea and pelea.hud:
			pelea.hud.bocadillos.decir(self, tr("ATERRIZAJE_TUMBADO"), 1.0)
	var original := cantidad
	if maestria:
		# Maestros: guardia que para golpes de frente, o rota (más daño).
		var m := maestria.antes_de_recibir(cantidad, desde, tipo_golpe)
		if m < 0.0:
			cuerpo.aplastar(1.0)
			return false
		cantidad = m
	var final := _defensa(cantidad, desde, tipo_golpe)
	# Anti-machaque: tras varios puñetazos normales seguidos, se cubre.
	var ahora := pelea.reloj if pelea else Time.get_ticks_msec() / 1000.0
	if tipo_golpe == "normal" and estado not in ["aviso", "golpe", "aturdido", "volando", "clavado"]:
		if ahora - _t_ultimo_golpe > Numeros.f("enemigos", "ventana_golpes_seguidos"):
			_golpes_recientes = 0
		_golpes_recientes += 1
		_t_ultimo_golpe = ahora
		if estado == "cubierto":
			final *= 1.0 - Numeros.f("enemigos", "reduccion_dano_cubierto")
			_t_ultimo_golpe = ahora
		elif _golpes_recientes > Numeros.i("enemigos", "golpes_para_cubrirse"):
			final *= 1.0 - Numeros.f("enemigos", "reduccion_dano_cubierto")
			_cubrirse()
	var parado := final < original * 0.3
	vida -= final
	golpeado.emit(self, final)
	var fuerte := tipo_golpe != "normal"
	var dir := global_position - desde.global_position
	dir.y = 0
	dir = dir.normalized()
	var lado := signf(dir.dot(desde.global_basis.x))
	var zona := str(desde.get("zona_golpe")) if desde.get("zona_golpe") != null else "cara"
	cuerpo.golpeado(0.4 if parado else (1.6 if fuerte else 1.0), lado, zona)
	var alto := 0.25 if zona == "cara" else 0.75
	Efectos.impacto(get_parent(), cuerpo.pos_cabeza() - Vector3(0, alto, 0) - dir * 0.2, dir + Vector3(0, 0.4, 0), fuerte)
	if not parado:
		_sonar_golpe(fuerte)
	if vida <= 0.0:
		morir(dir, tipo_golpe)
		return true
	if tipo_golpe.begins_with("tecnica_"):
		var ef := Tecnicas.efecto(tipo_golpe.substr(8))
		if ef == "levantar":
			levantar()
			return true
		if ef == "barrer":
			# La Ola: aparta hacia el lado que dibujó el jugador.
			var hacia_ola := str(desde.get("lado_ola")) if desde else ""
			barrer(desde.global_basis.x * (1.0 if hacia_ola == "derecha" else -1.0), Tecnicas.numero("la_ola", "metros_apartar"), Tecnicas.numero("la_ola", "segundos_apartar"), true)
			return true
		if ef == "aturdir":
			# La Ovación: aturde; jefes y maestros se recuperan enseguida.
			var id_t := tipo_golpe.substr(8)
			aturdir(Tecnicas.numero(id_t, "segundos_aturdido_jefe" if (es_jefe or es_maestro) else "segundos_aturdido"))
			return true
		if ef == "clavar":
			var seg := Tecnicas.numero("clavo", "segundos_clavado_jefe" if (es_jefe or es_maestro) else "segundos_clavado")
			clavar(seg)
			return true
	if fuerte and estado in ["aviso", "golpe"] and maestria == null:
		# (Los maestros aguantan: su serie no se corta con un contraataque.)
		cancelar_ataque()
		cambiar("aturdido")
		cuerpo.pose(Poses.aturdido(), 0.15)
	elif estado not in ["aviso", "golpe", "cubierto", "clavado"]:
		var empuje := Numeros.f("efectos", "retroceso_enemigo") * (2.2 if fuerte else 1.0) * 10.0
		if tiene_turno and not fuerte:
			empuje *= Numeros.f("enemigos", "retroceso_con_turno")
		velocity += dir * empuje
	return not parado


## Capas de sonido del golpe recibido: su quejido (con su voz, no siempre)
## y, en los fuertes, el «¡uy!» del público.
func _sonar_golpe(fuerte: bool) -> void:
	if randf() < Numeros.f("sensacion", "prob_quejido") or fuerte or vida <= 0.0:
		var tono := _tono_voz * (0.8 if es_jefe or es_maestro else 1.0)
		get_tree().create_timer(0.04, false).timeout.connect(func() -> void:
			Sonido.efecto("quejido", -5.0, tono, 0.05))
	if fuerte and pelea and pelea.get("publico") != null:
		pelea.publico.vitorear(0.4)
		Sonido.efecto("publico_uy", -7.0, 1.0, 0.08)


func _cubrirse() -> void:
	cambiar("cubierto")
	cuerpo.pose(Poses.cubierto(), 0.1, Tween.TRANS_BACK, Tween.EASE_OUT)
	Sonido.efecto("bloqueo", -2.0)


func _proceso_cubierto(delta: float) -> void:
	_frenar(delta)
	_mirar_a(jugador.global_position - global_position, delta, 10.0)
	if t_estado >= Numeros.f("enemigos", "segundos_cubierto"):
		_golpes_recientes = 0
		cuerpo.pose(_pose_guardia(), 0.2, Tween.TRANS_BACK, Tween.EASE_OUT)
		# Al bajar la guardia, si le toca, contraataca enseguida.
		if tiene_turno and not detras_del_jugador() and global_position.distance_to(jugador.global_position) < _alcance() + 0.6:
			descanso = 0.0
			empezar_ataque()
		else:
			cambiar("rondar")


func _defensa(cantidad: float, _desde: Node3D, _tipo: String) -> float:
	return cantidad


## Escudo por delante (la tabla del Surfista, la pizarra del Entrenador): de
## frente para casi todo; de lado, por detrás, tras esquivarle o con una
## técnica, entra entero.
func _defensa_escudo(cantidad: float, desde: Node3D, tipo_golpe: String, angulo: float, reduccion: float, tono: float) -> float:
	if estado in ["aturdido", "golpe", "clavado"] or tipo_golpe.begins_with("tecnica_"):
		return cantidad
	var hacia := desde.global_position - global_position
	hacia.y = 0
	if rad_to_deg((-global_basis.z).angle_to(hacia.normalized())) < angulo:
		Sonido.efecto("bandeja", -4.0, tono)
		cuerpo.aplastar(1.0)
		return cantidad * (1.0 - reduccion)
	return cantidad


## El Clavo: se queda hundido en el suelo sin poder moverse ni pegar.
func clavar(segundos: float) -> void:
	cancelar_ataque()
	pelea.devolver_turno(self)
	_segundos_clavado = segundos
	cambiar("clavado")
	velocity = Vector3.ZERO
	cuerpo.pose(Poses.clavado(), 0.08, Tween.TRANS_EXPO, Tween.EASE_OUT)
	cuerpo.aplastar(5.0)
	Efectos.polvo(get_parent(), global_position + Vector3(0, 0.05, 0), 22)
	Sonido.efecto("caida", 0.0, 0.7)


var _barrido := Vector3.ZERO
var _segundos_barrido := 0.3


## Lo desplaza "metros" en "dir" en "segundos" y se queda aturdido: La Ola
## (con agua) y el tirón de los guantes de garfio.
func barrer(dir: Vector3, metros: float, segundos: float, con_agua: bool = false) -> void:
	cancelar_ataque()
	if pelea:
		pelea.devolver_turno(self)
	dir.y = 0
	_barrido = dir.normalized() * metros / maxf(segundos, 0.05)
	_segundos_barrido = segundos
	cambiar("barrido")
	var s := signf(dir.dot(global_basis.x))
	cuerpo.pose(Poses.mezclar(Poses.aturdido(), {"raiz_rot": Vector3(0, 0, -22 * s)}), 0.1)
	cuerpo.aplastar(3.0)
	if con_agua:
		Efectos.agua(get_parent(), global_position + Vector3(0, 0.8, 0), dir.normalized() + Vector3(0, 0.5, 0), 12)


func levantar() -> void:
	cancelar_ataque()
	pelea.devolver_turno(self)
	cambiar("volando")
	_vel_y = sqrt(2.0 * 20.0 * Numeros.f("tecnicas", "altura_gancho"))
	cuerpo.pose(Poses.mezclar(Poses.aturdido(), {"raiz_rot": Vector3(-30, 0, 0)}), 0.2)
	Efectos.polvo(get_parent(), global_position, 10)


func _volando(delta: float) -> void:
	_vel_y -= 20.0 * delta
	global_position.y += _vel_y * delta
	velocity.x = lerpf(velocity.x, 0.0, delta)
	velocity.z = lerpf(velocity.z, 0.0, delta)
	velocity.y = 0
	cuerpo.j.raiz.rotation.x -= delta * 6.0
	if global_position.y <= 0.0 and _vel_y < 0.0:
		global_position.y = 0.0
		Efectos.polvo(get_parent(), global_position, 18)
		Sonido.efecto("caida", 0.0)
		cuerpo.aplastar(4.0)
		if vida <= 0.0:
			cambiar("aturdido")
			morir(-global_basis.z * -1.0, "tecnica")
		else:
			cambiar("aturdido")
			cuerpo.pose(Poses.aturdido(), 0.3)


func morir(dir: Vector3, tipo_golpe: String) -> void:
	if poseido:
		poseido.terminar(false)
	cancelar_ataque()
	pelea.devolver_turno(self)
	if estado == "volando":
		return  # muere al caer al suelo
	cambiar("ko")
	if es_maestro:
		# Pose final: cae de rodillas, aguanta un momento y se desploma.
		velocity = dir * 1.5
		cuerpo.pose(Poses.rodilla(), 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
		get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
			if is_inside_tree():
				cuerpo.pose(Poses.ko(), 0.5, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
				Sonido.efecto("caida", -2.0))
	else:
		velocity = dir * 6.0
		cuerpo.pose(Poses.ko(), 0.45, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
	cuerpo.en_guardia = false
	cuerpo.respirar = 0.3
	_chiribitas = Chiribitas.poner(get_parent(), self, 0.55)
	Sonido.efecto("ko", 0.0)
	get_tree().create_timer(0.45, false).timeout.connect(func() -> void:
		if is_inside_tree():
			Efectos.polvo(get_parent(), global_position + dir * 0.8, 16))
	vencido.emit(self)
	_al_morir(tipo_golpe)


func _al_morir(_tipo_golpe: String) -> void:
	pass


func _desaparecer() -> void:
	caido_del_todo = true
	_desatar()
	if _chiribitas:
		_chiribitas.quitar()
	Efectos.polvo(get_parent(), global_position + Vector3(0, 0.3, 0), 20)
	var tw := create_tween()
	tw.tween_property(cuerpo, "scale", cuerpo.scale * Vector3(1.3, 0.1, 1.3), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: visible = false)
	collision_layer = 0
	collision_mask = 0


## Superhéroes: acaba de aterrizar desde el cielo. Se queda "segundos" con
## la rodilla en el suelo (no ataca) y un golpe en ese tiempo lo tumba.
func aterrizar(segundos: float) -> void:
	cancelar_ataque()
	tiene_turno = false
	_segundos_rodilla = segundos
	cambiar("rodilla")
	cuerpo.pose(Poses.mezclar(Poses.rodilla(), {"hombro_d": Vector3(-20, 0, 30), "codo_d": Vector3(30, 0, 0)}), 0.0)
	cuerpo.aplastar(5.0)


## Guantes de cuernos: sale por los aires hacia "dir" y cae a "metros".
func lanzar_por_aire(dir: Vector3, metros: float) -> void:
	cancelar_ataque()
	if pelea:
		pelea.devolver_turno(self)
	cambiar("volando")
	_vel_y = sqrt(2.0 * 20.0 * 0.9)
	var t := 2.0 * _vel_y / 20.0
	# En el aire la velocidad se va frenando (ver _volando): se compensa.
	velocity = dir * metros / (1.0 - exp(-t))
	cuerpo.pose(Poses.mezclar(Poses.aturdido(), {"raiz_rot": Vector3(-30, 0, 0)}), 0.2)
	Efectos.polvo(get_parent(), global_position, 8)


## Cayetano: le han tirado un billete y se levanta con parte de la vida.
func revivir(fraccion: float) -> void:
	vida = vida_max * fraccion
	caido_del_todo = false
	if _chiribitas:
		_chiribitas.quitar()
		_chiribitas = null
	cambiar("rondar")
	descanso = 1.0
	cuerpo.en_guardia = true
	cuerpo.respirar = 1.0
	cuerpo.pose(_pose_guardia(), 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
	cuerpo.aplastar(-3.0)
	Efectos.polvo(get_parent(), global_position, 14)


## Pruebas: hace un amago ahora mismo (provocar «amago»).
func forzar_amago() -> void:
	if not se_puede_golpear() or estado in ["aviso", "golpe"]:
		return
	tiene_turno = true
	combo_restante = 0
	_preparar_golpe(_elegir_lado(), "", 1.0, true)


## Guantes de lana ([DOC] Jubilados): le atan las manos con lana y no puede
## pegar en un rato. Los jefes y maestros se desatan enseguida.
func atar(segundos: float) -> void:
	if not se_puede_golpear():
		return
	var nuevo := atado <= 0.0
	atado = maxf(atado, segundos)
	if estado in ["aviso"] or (estado == "golpe" and ataque and not ataque.amago):
		cancelar_ataque()
		cambiar("rondar")
	if nuevo:
		for lado in ["d", "i"]:
			var m := cuerpo.sostener(ModelosObjetos.jubilados("lana_manos"), lado, Vector3(0, -0.02, 0), Vector3.ZERO, 1.0)
			_lana_manos.append(m)
		cuerpo.aplastar(2.0)
		Efectos.lana(get_parent(), cuerpo.pos_cabeza() - Vector3(0, 0.6, 0), 14)
		Sonido.efecto("agarre", -2.0, 1.3)
		if pelea and pelea.hud:
			pelea.hud.bocadillos.decir(self, tr("ATADO_CON_LANA"), 1.4)


func _desatar() -> void:
	atado = 0.0
	if _lana_manos.is_empty():
		return
	for m in _lana_manos:
		if is_instance_valid(m):
			m.queue_free()
	_lana_manos.clear()
	if is_inside_tree() and se_puede_golpear():
		Efectos.lana(get_parent(), cuerpo.pos_cabeza() - Vector3(0, 0.6, 0), 8)
		Sonido.efecto("soltarse", -4.0)


## Con las manos atadas no puede pegar: forcejea y deja el turno.
func _forcejear() -> void:
	ataque = null
	if pelea:
		pelea.devolver_turno(self)
	descanso = 0.8
	cambiar("rondar")
	cuerpo.pose(Poses.mezclar(Poses.guardia(), {"hombro_d": Vector3(60, 0, -20), "hombro_i": Vector3(60, 0, 20), "codo_d": Vector3(70, 0, 0), "codo_i": Vector3(70, 0, 0), "torso": Vector3(-10, 0, 0)}), 0.12)
	cuerpo.aplastar(1.5)
	Sonido.efecto("forcejeo", -8.0, 1.2)


## Aturdido unos segundos (La Ovación): suelta lo que estuviera haciendo.
func aturdir(segundos: float) -> void:
	if estado in ["ko", "volando"]:
		return
	cancelar_ataque()
	combo_restante = 0
	_recuperar_extra = segundos - Numeros.f("enemigos", "recuperacion_si_lo_esquivan")
	cambiar("aturdido")
	cuerpo.pose(Poses.aturdido(), 0.15)
	Efectos.estrellas(get_parent(), cuerpo.pos_cabeza() + Vector3(0, 0.35, 0))
