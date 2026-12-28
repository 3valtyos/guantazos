class_name Jugador
extends CharacterBody3D
## El protagonista en primera persona: movimiento, cámara, puños,
## esquiva, técnicas, comer y recibir golpes.

signal golpe_acertado(objetivo: Node, dano: float)
signal golpe_recibido(dano: float)
signal derrotado
signal tecnica_lanzada(id: String)
signal sin_energia
signal comio(tipo: String)
signal esquiva(acierto: bool)
## Una maniobra en cámara lenta no ha salido. razón: sin_energia,
## sin_concentracion, mal_ejecutada, sin_alcance, sin_golpe,
## esquiva_equivocada, no_equipada, sin_tecnicas, manos_ocupadas,
## agarrado.
signal maniobra_fallida(razon: String)

var r := RecursosJugador.new()
var cabeza: Node3D
var camara: CamaraJugador
var punos: Punos
var pelea: Node = null  ## la pelea en curso (Pelea) o null
var control := true  ## false en cinemáticas y menús
var aturdido := 0.0  ## segundos sin poder moverse ni pegar (tarjeta roja)
var puede_correr := true
var trazo := Trazo.new()

var _bloqueo_lento := false
var _contraataque := 0.0
var _esquiva_t := 0.0
var _esquiva_dir := Vector3.ZERO  ## hacia dónde se aparta la cabeza (local)
var _esquiva_cuerpo := Vector3.ZERO  ## pequeño paso del cuerpo (global)
var _esquiva_agacharse := 0.0
var _objetivo_tecnica: Node = null
var golpes_por_detras := 0  ## para las pruebas
var _sin_punos := 0.0
var tumbado := 0.0  ## 0 de pie, 1 en el suelo (al despertar tras perder)
var _giro_objetivo := NAN  ## giro automático hacia quien empuja
var _empujon := Vector3.ZERO
var _empuje := Vector3.ZERO  ## metros que quedan de un empujón fijo (empujar_metros)
var _comiendo := 0.0
var _comida_tipo := ""
var _agarrado_por: Node = null
var _clics_agarre := 0
var _ultimo_clic_agarre := ""
var _golpes_cristal := {"d": 0, "i": 0}
var _pasos := 0.0
var comidas_en_pelea := 0
var zona_golpe := "cara"  ## dónde da el golpe en curso (lo lee el enemigo)
var borron := 0.0      ## visión borrosa al recibir (la lee el HUD)
var aberracion := 0.0  ## separación de color en los golpes fuertes
var _pulsado := {"d": -1.0, "i": -1.0}  ## pulsación recordada (reloj real)


func _ready() -> void:
	add_to_group("jugador")
	collision_layer = 2
	collision_mask = 1 | 4
	var forma := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	forma.shape = cap
	forma.position.y = 0.9
	add_child(forma)
	cabeza = Node3D.new()
	cabeza.name = "Cabeza"
	cabeza.position.y = Numeros.f("jugador", "altura_ojos")
	add_child(cabeza)
	camara = CamaraJugador.new()
	cabeza.add_child(camara)
	punos = Punos.new()
	camara.add_child(punos)
	punos.construir(Aspectos.de(Partida.d.skin))
	punos.impacto.connect(_on_impacto)
	actualizar_guantes()
	r.vida = float(Partida.d.get("vida", r.vida_max))


var _luz_2 := ""


func actualizar_guantes() -> void:
	for lado in ["d", "i"]:
		var id: String = Partida.d.guantes[lado]
		punos.poner_estilo(lado, Guantes.estilo(id, _golpes_cristal[lado]))
	punos.mostrar = bool(Partida.d.guantes_puestos)


## Gira solo hacia un punto (presentación de una pelea, cinemáticas).
func mirar_hacia(p: Vector3) -> void:
	var hacia := p - global_position
	hacia.y = 0
	if hacia.length() > 0.1:
		_giro_objetivo = atan2(-hacia.x, -hacia.z)
	create_tween().tween_property(cabeza, "rotation:x", deg_to_rad(-4.0), 0.4)


## Evita que el clic que empieza la pelea dé un puñetazo.
func bloquear_punos(segundos: float) -> void:
	_sin_punos = segundos


func en_pelea() -> bool:
	return pelea != null and is_instance_valid(pelea)


func concentrando() -> bool:
	return Tiempo.lento


## La estrella con círculo de la Posesión es larga de dibujar: mientras se
## dibuja un trazo con ella equipada, la concentración baja a la mitad
## ([DOC] Fantasma). (No se sabe qué forma es hasta soltar el clic.)
func _factor_concentracion(lento: bool) -> float:
	# Barrio final: en los combos del gigante la concentración se gasta a la mitad.
	if lento and en_pelea() and pelea.combo_gigante:
		return Numeros.f("combos_campeon", "factor_concentracion")
	if lento and trazo.activo():
		for id: String in Partida.d.tecnicas_equipadas:
			if id != "" and Tecnicas.forma(id) == "estrella":
				return Tecnicas.numero(id, "factor_concentracion")
	return 1.0


# ---------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	# Tiempo real de este paso de física. (Antes se usaba el del fotograma,
	# que se contaba una vez por paso: a menos de 60 fps la concentración
	# bajaba más deprisa de lo que dice [concentracion], y a más, más despacio.)
	var dt_real := minf(delta / maxf(Engine.time_scale, 0.0001), 0.1)
	var raton := Entrada.consumir_raton()
	var lento := _actualizar_lento()
	r.actualizar(delta, dt_real, lento, _factor_concentracion(lento))
	_contraataque = maxf(_contraataque - delta, 0.0)
	_sin_punos = maxf(_sin_punos - delta, 0.0)
	borron = move_toward(borron, 0.0, dt_real * 2.2)
	aberracion = move_toward(aberracion, 0.0, dt_real * 3.0)
	aturdido = maxf(aturdido - delta, 0.0)
	punos.brillo(clampf(_contraataque * 1.5, 0.0, 1.2))
	if aturdido > 0.0:
		# Aturdido: la vista se tambalea un poco.
		cabeza.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.06 * minf(aturdido, 1.0)
	elif cabeza.rotation.z != 0.0:
		cabeza.rotation.z = 0.0
	if control:
		if lento and en_pelea():
			_trazo(raton, dt_real)
		else:
			_mirar(raton)
	_giro_automatico(delta)
	_mover(delta, dt_real)
	if control and aturdido <= 0.0:
		_acciones()
	_comer_proceso(delta)
	if Guantes.lleva_2() and Guantes.luz_2() != _luz_2:
		# Guantes 2.0: cambia la luz (y su efecto).
		_luz_2 = Guantes.luz_2()
		actualizar_guantes()
		Sonido.efecto("luces", -10.0, 1.0, 0.05)
	punos.velocidad_andar = Vector2(velocity.x, velocity.z).length()
	punos.en_guardia = en_pelea()
	punos.movimiento = Ajustes.movimiento_camara


func _actualizar_lento() -> bool:
	var quiere: bool = control and aturdido <= 0.0 and en_pelea() and Input.is_action_pressed("concentrar") and r.concentracion > 0.0
	if control and en_pelea() and Input.is_action_pressed("concentrar") and r.concentracion <= 0.0:
		# Al pulsar sin concentración, o al acabarse mientras se mantiene.
		if Input.is_action_just_pressed("concentrar") or Tiempo.lento:
			maniobra_fallida.emit("sin_concentracion")
	if control and en_pelea() and _agarrado_por != null and Input.is_action_just_pressed("concentrar"):
		maniobra_fallida.emit("agarrado")
	if not Input.is_action_pressed("concentrar"):
		_bloqueo_lento = false
	if _bloqueo_lento or _agarrado_por != null:
		quiere = false
	if quiere != Tiempo.lento:
		Tiempo.lento = quiere
		if quiere:
			trazo.empezar()
			Sonido.efecto("lento_entrar", -4.0, 1.0, 0.0)
	return quiere


func _mirar(raton: Vector2) -> void:
	if raton == Vector2.ZERO:
		return
	var s := 0.0024 * Ajustes.sensibilidad
	rotate_y(-raton.x * s)
	cabeza.rotation.x = clampf(cabeza.rotation.x - raton.y * s, deg_to_rad(-80), deg_to_rad(80))
	punos.empujar_mirada(raton)
	_giro_objetivo = NAN


func _mover(delta: float, dt_real: float) -> void:
	var entrada := Vector2.ZERO
	if control and aturdido <= 0.0 and _agarrado_por == null and not Tiempo.lento:
		entrada = Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	var vel_max := Numeros.f("jugador", "velocidad_andar")
	if en_pelea():
		vel_max = Numeros.f("jugador", "velocidad_andar_en_pelea")
	elif puede_correr and Input.is_action_pressed("concentrar"):
		vel_max = Numeros.f("jugador", "velocidad_correr")
	var dir := (transform.basis * Vector3(entrada.x, 0, entrada.y)).normalized()
	var objetivo := dir * vel_max
	var h := Vector3(velocity.x, 0, velocity.z)
	h = h.lerp(objetivo, 1.0 - exp(-(14.0 if objetivo != Vector3.ZERO else 18.0) * delta))
	# Esquiva: casi no se mueve el cuerpo; se aparta la cabeza y vuelve.
	# Va en tiempo de juego, así la cabeza sigue fuera mientras pasa el puño.
	# En cámara lenta no dura más de ~1 s real, para no quedarse torcido.
	var cabeza_fuera := Vector3.ZERO
	var paso_cuerpo := Vector3.ZERO
	if _esquiva_t > 0.0:
		var dur := Numeros.f("esquiva", "duracion")
		var p_antes := 1.0 - _esquiva_t / dur
		var real := delta / maxf(Engine.time_scale, 0.01)
		_esquiva_t = maxf(_esquiva_t - maxf(delta, real * 0.4), 0.0)
		var p := 1.0 - _esquiva_t / dur
		var cuanto := smoothstep(0.0, 0.18, p) * (1.0 - smoothstep(0.65, 1.0, p))
		cabeza_fuera = _esquiva_dir * cuanto
		# El cuerpo da un pasito al principio, sin velocidad que se acumule.
		paso_cuerpo = _esquiva_cuerpo * (smoothstep(0.0, 0.3, p) - smoothstep(0.0, 0.3, p_antes))
	if _empujon != Vector3.ZERO:
		h += _empujon * 8.0
		_empujon = _empujon.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
		if _empujon.length() < 0.02:
			_empujon = Vector3.ZERO
	velocity.x = h.x
	velocity.z = h.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()
	if paso_cuerpo != Vector3.ZERO:
		move_and_collide(paso_cuerpo)
	if _empuje != Vector3.ZERO:
		var paso := _empuje * (1.0 - exp(-9.0 * delta))
		if _empuje.length() < 0.03:
			paso = _empuje
		_empuje -= paso
		move_and_collide(paso)
	_limitar_arena()
	# Agacharse (esquiva con S)
	_esquiva_agacharse = move_toward(_esquiva_agacharse, 0.0, dt_real * 2.2)
	cabeza.position.y = Numeros.f("jugador", "altura_ojos") * (1.0 - tumbado * 0.82) - sin(clampf(_esquiva_agacharse, 0, 1) * PI) * Numeros.f("esquiva", "agacharse")
	cabeza.rotation.z = tumbado * 1.25
	cabeza.position.x = cabeza_fuera.x
	cabeza.position.z = cabeza_fuera.z
	# Pasos
	var v := Vector2(velocity.x, velocity.z).length()
	if v > 0.5 and is_on_floor():
		_pasos += delta * v
		if _pasos > 1.6:
			_pasos = 0.0
			Sonido.efecto("paso", -14.0, 1.0, 0.15)


func _limitar_arena() -> void:
	if not en_pelea():
		return
	var c: Vector3 = pelea.centro
	var rad: float = pelea.radio - 0.4
	var off := global_position - c
	off.y = 0
	if off.length() > rad:
		global_position = c + off.normalized() * rad + Vector3(0, global_position.y - c.y, 0)


func _giro_automatico(delta: float) -> void:
	if is_nan(_giro_objetivo):
		return
	var actual := rotation.y
	var diff := wrapf(_giro_objetivo - actual, -PI, PI)
	if absf(diff) < 0.02:
		_giro_objetivo = NAN
		return
	rotation.y = actual + diff * (1.0 - exp(-Numeros.f("grupos", "velocidad_giro_automatico") * delta))


func _acciones() -> void:
	if _agarrado_por != null:
		for lado in ["i", "d"]:
			if Input.is_action_just_pressed("punetazo_izquierdo" if lado == "i" else "punetazo_derecho"):
				_clic_agarre(lado)
		return
	if Tiempo.lento:
		for t in [["mover_izquierda", "A"], ["mover_derecha", "D"], ["mover_adelante", "W"], ["mover_atras", "S"]]:
			if Input.is_action_just_pressed(t[0]):
				_esquivar(t[1])
		return
	if bool(Partida.d.guantes_puestos) and _sin_punos <= 0.0:
		if Input.is_action_just_pressed("punetazo_izquierdo"):
			_punetazo("i")
		if Input.is_action_just_pressed("punetazo_derecho"):
			_punetazo("d")
		# Pulsación recordada: si se pulsó un poco antes de que la mano
		# estuviera lista, el golpe sale en cuanto puede.
		for lado in ["i", "d"]:
			if _pulsado[lado] >= 0.0:
				if Tiempo.reloj_real - _pulsado[lado] > Numeros.f("sensacion", "segundos_recordar_pulsacion"):
					_pulsado[lado] = -1.0
				elif not punos.ocupada(lado):
					_pulsado[lado] = -1.0
					_punetazo(lado)
	if Input.is_action_just_pressed("comer"):
		intentar_comer()


# ---------------------------------------------------------------------
#  Pegar
# ---------------------------------------------------------------------

func _punetazo(lado: String) -> void:
	if _comiendo > 0.0:
		return
	if punos.ocupada(lado):
		_pulsado[lado] = Tiempo.reloj_real
		return
	if not r.gastar(Numeros.f("energia", "coste_punetazo")):
		r.intento_sin_energia()
		sin_energia.emit()
		punos.destello(0.0)
		Sonido.efecto("sin_energia", -6.0)
		return
	Estadisticas.sumar("punetazos_dados")
	var id_g := str(Partida.d.guantes[lado])
	var vel := Guantes.velocidad(id_g)
	if Guantes.tortazo(id_g):
		punos.tortazo(lado, Guantes.factor_recarga(id_g))
	else:
		punos.punetazo(lado, vel)
	Sonido.efecto("zas", -8.0, vel, 0.12)


func _on_impacto(lado: String) -> void:
	var es_tecnica: bool = punos.get_meta("tecnica", "") != ""
	if not es_tecnica and Guantes.vuela(str(Partida.d.guantes[lado])) and en_pelea():
		_lanzar_martillo(lado)
		return
	var objetivo := buscar_objetivo(Guantes.alcance(str(Partida.d.guantes[lado])), Numeros.f("punetazo", "cono_grados"))
	var gancho := Guantes.alcance_gancho(str(Partida.d.guantes[lado]))
	if objetivo == null and gancho > 0.0 and not es_tecnica:
		# Guantes de garfio: engancha de más lejos y lo trae.
		objetivo = buscar_objetivo(gancho, Numeros.f("punetazo", "cono_grados"))
		if objetivo and objetivo.has_method("barrer"):
			_enganchar(lado, objetivo)
	var id_tec := str(punos.get_meta("tecnica", ""))
	if es_tecnica:
		objetivo = buscar_objetivo(Tecnicas.numero(id_tec, "alcance"), Tecnicas.numero(id_tec, "cono_apuntado"))
		if is_instance_valid(_objetivo_tecnica) and _objetivo_tecnica.se_puede_golpear() and _objetivo_tecnica.global_position.distance_to(global_position) < Tecnicas.numero(id_tec, "alcance") + 0.6:
			objetivo = _objetivo_tecnica
		if Tecnicas.efecto(id_tec) != "poseer":  # (la Posesión lo usa en _poseer)
			_objetivo_tecnica = null
	if es_tecnica and Tecnicas.efecto(id_tec) == "barrer":
		punos.set_meta("tecnica", "")
		_soltar_ola()
		return
	if es_tecnica and Tecnicas.efecto(id_tec) == "lluvia":
		punos.set_meta("tecnica", "")
		_soltar_lluvia(id_tec)
		return
	if es_tecnica and Tecnicas.efecto(id_tec) == "bandeja":
		punos.set_meta("tecnica", "")
		_lanzar_bandeja(id_tec, objetivo)
		return
	if es_tecnica and Tecnicas.efecto(id_tec) == "piedras":
		punos.set_meta("tecnica", "")
		_soltar_piedras(id_tec, objetivo)
		return
	if es_tecnica and Tecnicas.efecto(id_tec) == "poseer":
		punos.set_meta("tecnica", "")
		_poseer(id_tec)
		return
	if objetivo == null:
		if es_tecnica:
			punos.set_meta("tecnica", "")
		else:
			_atraviesa_fantasma(Guantes.alcance(str(Partida.d.guantes[lado])))
		return
	if not es_tecnica and Guantes.cadenas(str(Partida.d.guantes[lado])):
		_puno_con_cadena(lado, objetivo)
	var id_guante: String = Partida.d.guantes[lado]
	var dano := Numeros.f("punetazo", "dano") * Guantes.multiplicador_dano(id_guante)
	var fuerte := false
	if es_tecnica:
		dano = Tecnicas.numero(id_tec, "dano")
		fuerte = true
	if _contraataque > 0.0:
		dano *= Numeros.f("contraataque", "multiplicador_dano")
		fuerte = true
	if Guantes.golpes_para_romperse(id_guante) > 0 or Guantes.velocidad(id_guante) < 1.0:
		fuerte = true
	var tipo := "tecnica_" + str(punos.get_meta("tecnica")) if es_tecnica else ("contra" if _contraataque > 0.0 else "normal")
	punos.set_meta("tecnica", "")
	zona_golpe = "cara" if es_tecnica and Tecnicas.efecto(id_tec) in ["levantar", "clavar"] else _zona_de(objetivo)
	var acerto: bool = objetivo.recibir_golpe(dano, self, tipo)
	if acerto and objetivo is Enemigo:
		Estadisticas.sumar("punetazos_acertados")
	var zona := zona_golpe
	zona_golpe = "cara"
	if not acerto:
		Sonido.efecto("bloqueo", -2.0)
		camara.temblor(0.15)
		return
	r.acierto()
	golpe_acertado.emit(objetivo, dano)
	if not es_tecnica and objetivo.is_in_group("enemigo"):
		_cargar_ola()
	var e := Numeros
	# Parón según la fuerza: casi nada en un puñetazo, más en un golpe
	# fuerte y bastante en una técnica (el último KO lo alarga la pelea).
	var fuerza := 2.2 if es_tecnica else (1.6 if fuerte else 1.0)
	Tiempo.parada(e.f("sensacion", "parada_tecnica") if es_tecnica else e.f("sensacion", "parada_medio" if fuerte else "parada_flojo"))
	camara.temblor(e.f("efectos", "temblor_golpe") * (1.6 if fuerte else 1.0))
	camara.empuje_fov(-e.f("efectos", "empuje_fov_golpe") * (1.5 if fuerte else 1.0))
	# La cámara acompaña al golpe: hacia el centro desde la mano que pega,
	# y hacia abajo si es al cuerpo.
	if es_tecnica:
		_gesto_tecnica(id_tec, str(punos.get_meta("forma", "")), fuerza)
	else:
		camara.empujar(-0.6 if lado == "d" else 0.6, -0.6 if zona == "cuerpo" else -0.2, fuerza)
	if fuerte:
		aberracion = 0.6 if not es_tecnica else 1.0
	if zona == "cuerpo":
		Sonido.efecto("golpe_fuerte" if fuerte else "golpe_cuerpo", 0.0 if fuerte else -1.0)
	else:
		Sonido.efecto("golpe_fuerte" if fuerte else "golpe", 0.0 if fuerte else -2.0)
	if objetivo.is_in_group("enemigo"):
		_golpe_cristal(lado)
		if not es_tecnica:
			_cargar_lana(lado, objetivo)
			if Guantes.cuernos(id_guante) and objetivo is Enemigo:
				_cornada(lado, objetivo as Enemigo)
	var soltar := Guantes.segundos_soltar(str(Partida.d.guantes[lado]))
	if soltar > 0.0 and not es_tecnica:
		punos.retener(lado, soltar)


## Fantasma: el puño pasa a través de un fantasma transparente que estaba
## delante (se nota: suena hueco, se deforma y sale «¡Lo atraviesas!»).
func _atraviesa_fantasma(alcance: float) -> void:
	if not en_pelea():
		return
	var adelante := -camara.global_basis.z
	adelante.y = 0
	for n in get_tree().get_nodes_in_group("enemigo"):
		var e := n as Enemigo
		if e == null or e.fantasma == null or e.fantasma.solido or e.estado == "ko":
			continue
		var off := e.global_position - global_position
		off.y = 0
		if off.length() - e.radio_golpe > alcance + 0.3:
			continue
		if rad_to_deg(adelante.normalized().angle_to(off.normalized())) > Numeros.f("punetazo", "cono_grados"):
			continue
		e.fantasma.atravesado()
		if pelea.hud:
			pelea.hud.mostrar_fallo("atraviesa")
		return


## ¿Cara o cuerpo? Según a qué altura mira la cámara a la distancia del
## rival: mirando un poco hacia abajo se pega al cuerpo.
func _zona_de(obj: Node) -> String:
	var c: Variant = obj.get("cuerpo")
	if c == null or not obj is Node3D:
		return "cara"
	var cab: Vector3 = (c as Cuerpo).pos_cabeza()
	var fwd := -camara.global_basis.z
	var hor := maxf(Vector2(fwd.x, fwd.z).length(), 0.05)
	var o := (obj as Node3D).global_position
	var d := Vector2(o.x - camara.global_position.x, o.z - camara.global_position.z).length()
	var y := camara.global_position.y + fwd.y * d / hor
	return "cara" if y > cab.y - Numeros.f("sensacion", "altura_cara") else "cuerpo"


## Gesto propio de la cámara para cada técnica.
func _gesto_tecnica(id: String, forma: String, fuerza: float) -> void:
	match Tecnicas.animacion(id):
		"martillazo":  # El Clavo: de arriba abajo
			camara.empujar(0.0, -1.4, fuerza)
		"barrido":  # La Ola: barre hacia un lado
			camara.empujar(1.4 if forma == "derecha" else -1.4, 0.0, fuerza)
		"aplauso":  # La Ovación: golpe seco hacia delante
			camara.empuje_fov(-6.0)
			camara.empujar(0.0, -0.5, fuerza)
		"lanzar_bolso":  # Lluvia de caramelos: mira al cielo
			camara.empujar(0.0, 1.2, fuerza)
		"lanzar_bandeja":
			camara.empujar(-0.9, 0.1, fuerza)
		"poseer":  # La Posesión: un empujoncito suave hacia delante
			camara.empuje_fov(-4.0)
			camara.empujar(0.0, 0.2, fuerza * 0.6)
		"puno_suelo":  # Puño al suelo: la cámara cae y tiembla
			camara.empujar(0.0, -1.8, fuerza)
			camara.temblor(0.45)
		_:  # Gancho al cielo: hacia arriba
			camara.empujar(-0.3, 1.5, fuerza)


## Lluvia de caramelos ([DOC] Jubilados): el bolso sube al cielo y llueven
## caramelos sobre todos los rivales a menos de 5 m. Los que quedan en el
## suelo curan un poco al recogerlos (no hacen daño al jugador).
func _soltar_lluvia(id: String) -> void:
	var dano := Tecnicas.numero(id, "dano")
	var radio := Tecnicas.numero(id, "alcance")
	var tocados := 0
	for n in get_tree().get_nodes_in_group("enemigo"):
		if not n.has_method("recibir_golpe") or not n.se_puede_golpear():
			continue
		var off: Vector3 = n.global_position - global_position
		off.y = 0
		if off.length() > radio:
			continue
		var e: Node3D = n
		get_tree().create_timer(0.45 + off.length() * 0.05, false).timeout.connect(func() -> void:
			if is_instance_valid(e) and e.se_puede_golpear():
				if e.recibir_golpe(dano, self, "tecnica_" + id):
					golpe_acertado.emit(e, dano)
				Efectos.caramelos(e.get_parent(), e.global_position + Vector3(0, 2.0, 0), 8))
		tocados += 1
	lluvias += 1
	lluvia_tocados = tocados
	# El bolso sube y se abre.
	var bolso := Materiales.malla_con(ModelosObjetos.jubilados("bolso"), punos.mat)
	get_parent().add_child(bolso)
	bolso.global_position = (punos.guante["d"] as Node3D).global_position
	var arriba := global_position + Vector3(0, 7.0, 0) - global_basis.z * 1.5
	var tw := bolso.create_tween()
	tw.tween_property(bolso, "global_position", arriba, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bolso, "rotation", Vector3(4.0, 6.0, 0), 0.4)
	tw.tween_callback(func() -> void:
		Efectos.caramelos(get_parent(), arriba, 40)
		Sonido.efecto("moneda", 0.0, 1.4)
		bolso.queue_free())
	if pelea:
		for k in int(Tecnicas.numero(id, "caramelos_al_suelo")):
			var a := randf() * TAU
			var hasta := global_position + Vector3(sin(a), 0, cos(a)) * randf_range(1.0, radio * 0.6)
			get_tree().create_timer(0.4 + randf() * 0.4, false).timeout.connect(func() -> void:
				if pelea:
					Caramelo.soltar(pelea, arriba, hasta))
	camara.temblor(0.25)
	if tocados > 0:
		r.acierto()


## Guantes martillo ([DOC] Superhéroes): el puñetazo lanza el martillo, que
## vuela hacia donde se mira (o al rival más cercano del cono) y vuelve.
func _lanzar_martillo(lado: String) -> void:
	var id := str(Partida.d.guantes[lado])
	var dir := -camara.global_basis.z
	dir.y = 0
	var obj := buscar_objetivo(Numeros.f("guantes", "trueno_alcance"), Numeros.f("guantes", "trueno_cono"))
	var desde: Vector3 = punos.mano[lado].global_position
	if obj is Node3D:
		dir = (obj as Node3D).global_position + Vector3(0, 1.0, 0) - desde
		dir.y *= 0.3
	var dano := Numeros.f("punetazo", "dano") * Guantes.multiplicador_dano(id)
	if _contraataque > 0.0:
		dano *= Numeros.f("contraataque", "multiplicador_dano")
	MartilloVolador.lanzar(self, lado, id, dir, dano)
	camara.empujar(-0.6 if lado == "d" else 0.6, 0.0, 1.2)
	var hud_p: Variant = pelea.get("hud") if pelea else null
	if hud_p and not Partida.d.tutoriales.has("guantes_trueno"):
		Partida.d.tutoriales["guantes_trueno"] = true
		hud_p.mostrar_tutorial(tr("TUTORIAL_GUANTES_TRUENO"), 6.0)


## Puño al suelo ([DOC] Superhéroes): un puñetazo al suelo que lanza piedras
## hacia delante, en línea, hasta 6 m. Daña a cada rival que pille en el
## reguero (25), según le van llegando las piedras.
var piedras_lanzadas := 0  ## estadísticas (pruebas)
var piedras_tocados := 0


func _soltar_piedras(id: String, objetivo: Node) -> void:
	piedras_lanzadas += 1
	piedras_tocados = 0
	var dir := -global_basis.z
	if objetivo is Node3D:
		dir = (objetivo as Node3D).global_position - global_position
	dir.y = 0
	dir = dir.normalized()
	var alcance := Tecnicas.numero(id, "alcance")
	var ancho := Tecnicas.numero(id, "ancho")
	var vel := Tecnicas.numero(id, "velocidad")
	var suelo := Vector3(global_position.x, global_position.y, global_position.z)
	Piedras.soltar(get_parent(), suelo + dir * 0.6, dir, alcance, vel, ancho)
	Sonido.efecto("piedras", 2.0)
	_gesto_tecnica(id, "", 2.2)
	Tiempo.parada(Numeros.f("sensacion", "parada_tecnica"))
	var dano := Tecnicas.numero(id, "dano")
	for n in get_tree().get_nodes_in_group("enemigo"):
		if not n.has_method("se_puede_golpear") or not n.se_puede_golpear():
			continue
		var off: Vector3 = (n as Node3D).global_position - suelo
		off.y = 0
		var adelante := off.dot(dir)
		var lateral := (off - dir * adelante).length()
		if adelante <= 0.0 or adelante > alcance + 0.4 or lateral > ancho * 0.5 + 0.45:
			continue
		var e: Node3D = n
		get_tree().create_timer(adelante / vel, false).timeout.connect(func() -> void:
			if is_instance_valid(e) and e.se_puede_golpear():
				if e.recibir_golpe(dano, self, "tecnica_" + id):
					golpe_acertado.emit(e, dano)
					piedras_tocados += 1
					r.acierto()
				if e.has_method("barrer") and e.se_puede_golpear() and not (e.get("es_jefe") or e.get("es_maestro")):
					e.barrer(dir, 1.2, 0.25))


## La Bandeja ([DOC] Cayetano): sale de la mano, va al primer rival, rebota
## de uno a otro (hasta 4 rivales, cada uno una vez) y vuelve a la mano.
var bandejas := 0  ## estadísticas (pruebas)
var bandeja_tocados := 0


func _lanzar_bandeja(id: String, primero: Node) -> void:
	bandejas += 1
	bandeja_tocados = 0
	var b := Materiales.malla_con(ModelosObjetos.bandeja(), punos.mat)
	get_parent().add_child(b)
	b.global_position = (punos.guante["d"] as Node3D).global_position
	Sonido.efecto("zas", 0.0, 0.8)
	var tocados: Array = []
	if primero == null or not primero.has_method("recibir_golpe"):
		# Nadie a tiro: sale recta unos metros y vuelve.
		var lejos := global_position - global_basis.z * Tecnicas.numero(id, "alcance") * 0.6 + Vector3(0, 1.2, 0)
		_bandeja_ir(b, id, null, lejos, tocados)
		return
	_bandeja_ir(b, id, primero, Vector3.ZERO, tocados)


## Un tramo del vuelo de la bandeja: hacia "obj" (que se mueve) o hacia el
## punto fijo "p". Al llegar pega y busca al siguiente, o vuelve.
func _bandeja_ir(b: MeshInstance3D, id: String, obj: Node3D, p: Vector3, tocados: Array) -> void:
	var desde := b.global_position
	var destino := p if obj == null else obj.global_position + Vector3(0, 1.2, 0)
	var dur := maxf(desde.distance_to(destino) / Tecnicas.numero(id, "velocidad"), 0.08)
	var tw := b.create_tween()
	tw.tween_method(func(t: float) -> void:
		var hasta := p if obj == null or not is_instance_valid(obj) else obj.global_position + Vector3(0, 1.2, 0)
		b.global_position = desde.lerp(hasta, t)
		b.rotation.y += 0.5
		, 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		if obj != null and is_instance_valid(obj) and obj.has_method("se_puede_golpear") and obj.se_puede_golpear():
			var dano := Tecnicas.numero(id, "dano")
			if obj.recibir_golpe(dano, self, "tecnica_" + id):
				golpe_acertado.emit(obj, dano)
				r.acierto()
			tocados.append(obj)
			bandeja_tocados = tocados.size()
			Sonido.efecto("bandeja", 0.0, 1.0 + tocados.size() * 0.1)
			Efectos.impacto(get_parent(), b.global_position, Vector3.UP, false)
		var siguiente: Node3D = null
		if obj != null and tocados.size() < int(Tecnicas.numero(id, "rebotes")):
			var mejor := Tecnicas.numero(id, "alcance_rebote")
			for n in get_tree().get_nodes_in_group("enemigo"):
				if n in tocados or not n.has_method("se_puede_golpear") or not n.se_puede_golpear():
					continue
				var d: float = (n as Node3D).global_position.distance_to(b.global_position)
				if d < mejor:
					mejor = d
					siguiente = n
		if siguiente:
			_bandeja_ir(b, id, siguiente, Vector3.ZERO, tocados)
		else:
			_bandeja_volver(b, id))


func _bandeja_volver(b: MeshInstance3D, id: String) -> void:
	var desde := b.global_position
	var dur := maxf(desde.distance_to(global_position) / Tecnicas.numero(id, "velocidad"), 0.1)
	var tw := b.create_tween()
	tw.tween_method(func(t: float) -> void:
		b.global_position = desde.lerp((punos.guante["d"] as Node3D).global_position, t)
		b.rotation.y += 0.5
		, 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		Sonido.efecto("recoger", -2.0, 1.2)
		b.queue_free())


## Guantes de cuernos ([DOC] Cayetano): cada golpe lanza al matón por los
## aires (3 m; no a jefes ni maestros). 1 de cada 5 golpes el cuerno se queda
## clavado y esa mano tarda 1,2 s en soltarse (hay que tirar).
var cornadas := 0  ## estadísticas (pruebas)
var cuernos_clavados := 0
var lanzados_cuernos := 0


func _cornada(lado: String, e: Enemigo) -> void:
	cornadas += 1
	if randf() < Numeros.f("guantes", "cuernos_prob_clavarse"):
		cuernos_clavados += 1
		punos.retener(lado, Numeros.f("guantes", "cuernos_segundos_clavado"))
		Sonido.efecto("forcejeo", -2.0)
		if pelea and pelea.hud:
			pelea.hud.bocadillos.decir(e, tr("CUERNO_CLAVADO"), 1.1)
		return
	if e.es_jefe or e.es_maestro or e.vida <= 0.0 or e.estado in ["ko", "volando"]:
		return
	var dir := e.global_position - global_position
	dir.y = 0
	lanzados_cuernos += 1
	e.lanzar_por_aire(dir.normalized() if dir.length() > 0.05 else -global_basis.z, Numeros.f("guantes", "cuernos_metros_lanzar"))


var lluvias := 0  ## estadísticas (pruebas)
var lluvia_tocados := 0


## Guantes de lana ([DOC] Jubilados): cada mano carga por separado. Cada 10
## golpes de esa mano, le ata las manos con lana al rival al que pega.
var carga_lana := {"d": 0, "i": 0}
var atados := 0  ## estadísticas (pruebas)


func _cargar_lana(lado: String, objetivo: Node) -> void:
	var id: String = Partida.d.guantes[lado]
	var limite := Guantes.golpes_para_atar(id)
	if limite <= 0:
		return
	carga_lana[lado] += 1
	if carga_lana[lado] >= limite:
		carga_lana[lado] = 0
		if objetivo.has_method("atar") and objetivo.se_puede_golpear():
			var jefe: bool = objetivo.get("es_jefe") or objetivo.get("es_maestro")
			objetivo.atar(Numeros.f("guantes", "lana_segundos_atado_jefe" if jefe else "lana_segundos_atado"))
			atados += 1
	punos.lana(lado, float(carga_lana[lado]) / float(limite))


var _cadena_garfio: Linea3D


## Guantes de garfio: el garfio sale, engancha al matón y lo acerca.
func _enganchar(lado: String, e: Node3D) -> void:
	var off := global_position - e.global_position
	off.y = 0
	var metros := maxf(off.length() - Numeros.f("guantes", "garfio_distancia_deja"), 0.0)
	var seg := 0.22
	e.barrer(off, metros, seg)
	Sonido.efecto("garfio", -2.0, 1.1)
	if _cadena_garfio == null:
		_cadena_garfio = Linea3D.new(0.02, Color(0.55, 0.55, 0.6))
		add_child(_cadena_garfio)
	var g: Node3D = punos.guante[lado]
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(e) and is_instance_valid(g):
			_cadena_garfio.tender(g.global_position + (-camara.global_basis.z) * 0.12, e.global_position + Vector3(0, 1.2, 0))
		, 0.0, 1.0, seg)
	tw.tween_callback(func() -> void: _cadena_garfio.visible = false)


## Guantes de cadenas (Fantasma): si el rival está más lejos que un puñetazo
## normal, el puño sale disparado atado a su cadena, le da y vuelve.
func _puno_con_cadena(lado: String, objetivo: Node3D) -> void:
	hud_p_tutorial("guantes_cadenas", "TUTORIAL_GUANTES_CADENAS")
	var off := objetivo.global_position - global_position
	off.y = 0
	if off.length() <= Numeros.f("punetazo", "alcance") + 0.2:
		Sonido.efecto("cadenas", -10.0, 1.2)
		return
	Sonido.efecto("cadenas", -2.0, 1.0)
	if _cadena_garfio == null:
		_cadena_garfio = Linea3D.new(0.02, Color(0.55, 0.55, 0.6))
		add_child(_cadena_garfio)
	_cadena_garfio.visible = true
	var g: Node3D = punos.guante[lado]
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(objetivo) and is_instance_valid(g):
			var fin := g.global_position.lerp(objetivo.global_position + Vector3(0, 1.3, 0), sin(t * PI))
			_cadena_garfio.tender(g.global_position + (-camara.global_basis.z) * 0.12, fin)
		, 0.0, 1.0, 0.25)
	tw.tween_callback(func() -> void: _cadena_garfio.visible = false)


## Muestra un tutorial la primera vez (en pelea). Devuelve si lo ha mostrado.
func hud_p_tutorial(clave: String, texto: String) -> bool:
	if pelea == null or pelea.hud == null or Partida.d.tutoriales.has(clave):
		return false
	Partida.d.tutoriales[clave] = true
	pelea.hud.mostrar_tutorial(tr(texto), 6.0)
	return true


func _golpe_cristal(lado: String) -> void:
	var id: String = Partida.d.guantes[lado]
	var limite := Guantes.golpes_para_romperse(id)
	if limite <= 0:
		return
	_golpes_cristal[lado] += 1
	if _golpes_cristal[lado] >= limite:
		_golpes_cristal[lado] = 0
		Sonido.efecto("cristal_roto", 2.0)
		Efectos.cristales(get_parent(), camara.global_position + camara.global_basis * Vector3(0.2 if lado == "d" else -0.2, -0.15, -0.6))
		camara.temblor(0.3)
		punos.cambiar_guante_roto(lado, Numeros.f("guantes", "cristal_segundos_sin_pegar"), Guantes.estilo(id, 0))
		return
	Sonido.efecto("cristal_grieta", -4.0)
	punos.poner_estilo(lado, Guantes.estilo(id, _golpes_cristal[lado]))


## Busca a quién pegar delante: el más centrado dentro del alcance.
## La Posesión apunta también a los fantasmas transparentes (al poseerlos se
## vuelven sólidos), pero no a la Casa ni a uno ya poseído.
func _buscar_poseible(id: String) -> Enemigo:
	var mejor: Enemigo = null
	var mejor_ang := deg_to_rad(Tecnicas.numero(id, "cono_apuntado"))
	var adelante := -camara.global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	for n in get_tree().get_nodes_in_group("enemigo"):
		var en := n as Enemigo
		if en == null or not en.se_puede_poseer() or en.poseido != null:
			continue
		var off := en.global_position - global_position
		off.y = 0
		if off.length() - 0.3 > Tecnicas.numero(id, "alcance"):
			continue
		var ang := adelante.angle_to(off.normalized()) if off.length() > 0.01 else 0.0
		if ang < mejor_ang:
			mejor_ang = ang
			mejor = en
	if mejor == null:
		# ¿Solo estaba la Casa delante? Se avisa de que no se deja.
		for n in get_tree().get_nodes_in_group("enemigo"):
			if n is Enemigo and not (n as Enemigo).se_puede_poseer() and (n as Enemigo).estado != "ko" \
					and (n as Node3D).global_position.distance_to(global_position) < Tecnicas.numero(id, "alcance") + 6.0:
				maniobra_fallida.emit("no_poseible")
				break
	return mejor


var poseidos_por_mi := 0  ## estadísticas (pruebas)


func _poseer(id: String) -> void:
	var obj := _objetivo_tecnica as Enemigo
	_objetivo_tecnica = null
	if obj == null or not is_instance_valid(obj) or not obj.se_puede_poseer() or obj.poseido != null:
		obj = _buscar_poseible(id)
	if obj == null:
		return
	var medium := obj.es_maestro or obj.es_jefe  # maestros y jefes: quietos y poco rato
	Posesion.poseer(obj, Tecnicas.numero(id, "segundos_medium" if medium else "segundos"), medium)
	poseidos_por_mi += 1
	r.acierto()
	Tiempo.parada(Numeros.f("sensacion", "parada_tecnica"))
	camara.temblor(0.2)


func buscar_objetivo(alcance: float, cono: float) -> Node:
	var mejor: Node = null
	var mejor_ang := deg_to_rad(cono)
	var adelante := -camara.global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	for n in get_tree().get_nodes_in_group("golpeable"):
		if not n.has_method("recibir_golpe") or (n.has_method("se_puede_golpear") and not n.se_puede_golpear()):
			continue
		if en_pelea() and not (n.is_in_group("enemigo") or n.is_in_group("objetivo_pelea")):
			continue
		var p: Vector3 = n.global_position
		var off := p - global_position
		off.y = 0
		var dist := off.length() - float(n.get("radio_golpe") if n.get("radio_golpe") != null else 0.3)
		if dist > alcance:
			continue
		var ang := adelante.angle_to(off.normalized()) if off.length() > 0.01 else 0.0
		if ang < mejor_ang:
			mejor_ang = ang
			mejor = n
	return mejor


# ---------------------------------------------------------------------
#  Esquivar y técnicas (en cámara lenta)
# ---------------------------------------------------------------------

func _esquivar(tecla: String) -> void:
	# (En los combos del gigante, una tecla tras otra sin esperar a que
	# acabe el gesto: si no, las de 0,6 s no darían tiempo.)
	if _esquiva_t > 0.0 and not (en_pelea() and pelea.combo_gigante):
		return
	var res := "nada"
	if en_pelea():
		res = pelea.intentar_esquiva(tecla)
	var b := global_basis
	var lado := Numeros.f("esquiva", "cabeza_lateral")
	var atras := Numeros.f("esquiva", "cabeza_atras")
	var paso := Numeros.f("esquiva", "paso_cuerpo")
	var inclina := Numeros.f("esquiva", "inclinacion")
	match tecla:
		"A":
			_esquiva_dir = Vector3(-lado, 0, 0)
			_esquiva_cuerpo = -b.x * paso
			punos.esquivar(Vector3(0.08, 0, 0))
			camara.inclinar(inclina)
		"D":
			_esquiva_dir = Vector3(lado, 0, 0)
			_esquiva_cuerpo = b.x * paso
			punos.esquivar(Vector3(-0.08, 0, 0))
			camara.inclinar(-inclina)
		"W":
			_esquiva_dir = Vector3(0, 0, atras)
			_esquiva_cuerpo = b.z * paso
			punos.esquivar(Vector3(0, 0.04, 0.08))
		"S":
			_esquiva_dir = Vector3.ZERO
			_esquiva_cuerpo = Vector3.ZERO
			_esquiva_agacharse = 1.0
			punos.esquivar(Vector3(0, 0.08, 0))
	_esquiva_cuerpo.y = 0
	_esquiva_t = Numeros.f("esquiva", "duracion")
	Sonido.efecto("esquiva", -4.0)
	if res == "acierto":
		Estadisticas.sumar("esquivas")
		_contraataque = Numeros.f("contraataque", "duracion")
		esquiva.emit(true)
		Sonido.efecto("esquiva_perfecta", -2.0, 1.0, 0.0)
	elif res == "fallo":
		Estadisticas.sumar("esquivas_falladas")
		_bloqueo_lento = true
		Tiempo.lento = false
		esquiva.emit(false)
		maniobra_fallida.emit("esquiva_equivocada")
	elif res == "amago":
		# Ha picado en un amago: sale de la cámara lenta y le cae el combo.
		_bloqueo_lento = true
		Tiempo.lento = false
		esquiva.emit(false)
		maniobra_fallida.emit("amago")
		Sonido.efecto("no", -4.0)
	elif res == "nada" and en_pelea() and Tiempo.lento:
		maniobra_fallida.emit("sin_golpe")


func agachado() -> bool:
	return _esquiva_agacharse > 0.25


## En cámara lenta se dibuja manteniendo pulsado un clic (cualquiera) y el
## trazo se cierra al soltarlo. Sin clic, el ratón no hace nada.
func _trazo(raton: Vector2, _dt_real: float, pulsado: Variant = null) -> void:
	if pulsado == null:
		pulsado = Input.is_action_pressed("punetazo_izquierdo") or Input.is_action_pressed("punetazo_derecho")
	# El trazo se compara solo con las formas de las técnicas equipadas ([DOC]).
	var candidatas: Array = []
	for id: String in Partida.d.tecnicas_equipadas:
		if id != "":
			candidatas.append(Tecnicas.forma(id))
	var forma := trazo.mover(raton, pulsado, candidatas)
	if forma == "":
		return
	if forma == Trazo.MAL_HECHO:
		maniobra_fallida.emit("no_equipada" if _es_forma_no_equipada() else "mal_ejecutada")
		return
	for id: String in Partida.d.tecnicas_equipadas:
		if id != "" and Tecnicas.coincide(id, forma):
			lanzar_tecnica(id, forma)
			return
	# Trazo bien hecho, pero no hay técnica equipada con esa forma.
	if (Partida.d.tecnicas as Array).is_empty():
		maniobra_fallida.emit("sin_tecnicas")
		return
	for id: String in Partida.d.tecnicas:
		if Tecnicas.coincide(id, forma):
			maniobra_fallida.emit("no_equipada")
			return
	maniobra_fallida.emit("mal_ejecutada")


## Solo para el aviso: el último dibujo no era ninguna técnica equipada, pero
## sí la forma de una aprendida que no está equipada (no se lanza nada).
func _es_forma_no_equipada() -> bool:
	var otras: Array = []
	for id: String in Partida.d.tecnicas:
		if not id in Partida.d.tecnicas_equipadas:
			otras.append(Tecnicas.forma(id))
	return not otras.is_empty() and Trazo.reconocer_curva(trazo.ultimo, Numeros.f("tecnicas", "longitud_minima_trazo"), otras) != ""


## La Ola ([DOC] Playa): cada puñetazo acertado la carga (+3 de daño, hasta
## 45) y pone los guantes más azules; al usarla vuelve a cero.
var carga_ola := 0
var lado_ola := ""  ## hacia dónde aparta la última Ola: el lado que se dibujó


func _cargas_ola_max() -> int:
	return int((Tecnicas.numero("la_ola", "dano_maximo") - Tecnicas.numero("la_ola", "dano")) / maxf(Tecnicas.numero("la_ola", "dano_por_puno"), 0.1))


func _cargar_ola() -> void:
	if not "la_ola" in Partida.d.tecnicas_equipadas:
		return
	carga_ola = mini(carga_ola + 1, _cargas_ola_max())
	punos.azul(float(carga_ola) / maxf(_cargas_ola_max(), 1.0))


## Suelta La Ola: barre a todos los que hay delante y los aparta hacia el
## lado dibujado. Se desprende agua de los puños.
func _soltar_ola() -> void:
	var dano := minf(Tecnicas.numero("la_ola", "dano") + carga_ola * Tecnicas.numero("la_ola", "dano_por_puno"), Tecnicas.numero("la_ola", "dano_maximo"))
	var alcance := Tecnicas.numero("la_ola", "alcance")
	var cono := deg_to_rad(Tecnicas.numero("la_ola", "cono_barrido"))
	var adelante := -global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	var tocados := 0
	for n in get_tree().get_nodes_in_group("enemigo"):
		if not n.has_method("recibir_golpe") or not n.se_puede_golpear():
			continue
		var off: Vector3 = n.global_position - global_position
		off.y = 0
		if off.length() > alcance or adelante.angle_to(off.normalized()) > cono:
			continue
		if n.recibir_golpe(dano, self, "tecnica_la_ola"):
			tocados += 1
			golpe_acertado.emit(n, dano)
	carga_ola = 0
	punos.azul(0.0)
	var s := 1.0 if lado_ola == "derecha" else -1.0
	var lado := global_basis.x * s
	punos.soltar_agua((adelante + lado * 0.8).normalized())
	for k in 5:
		var p := global_position + Vector3(0, 1.1, 0) + adelante * 1.3 + lado * (-1.2 + k * 0.6)
		Efectos.agua(get_parent(), p, (adelante * 0.4 + lado).normalized() + Vector3(0, 0.3, 0), 18)
	Sonido.efecto("ola", 2.0)
	camara.temblor(0.35)
	camara.inclinar(-6.0 * s)
	if tocados > 0:
		r.acierto()
		Tiempo.parada(Numeros.f("efectos", "parada_golpe_fuerte"))
		Sonido.efecto("golpe_fuerte", 0.0)


func lanzar_tecnica(id: String, forma: String = "") -> void:
	if punos.ocupada("d") or (Tecnicas.animacion(id) in ["aplauso", "poseer"] and punos.ocupada("i")):
		maniobra_fallida.emit("manos_ocupadas")
		return
	# En cámara lenta el ratón dibuja y no apunta: la técnica busca sola
	# al rival más cercano que haya por delante y se gira hacia él. Si no
	# hay nadie a tiro no sale (y no gasta energía).
	var obj := buscar_objetivo(Tecnicas.numero(id, "alcance"), Tecnicas.numero(id, "cono_apuntado"))
	if Tecnicas.efecto(id) == "poseer":
		obj = _buscar_poseible(id)
	if obj == null:
		maniobra_fallida.emit("sin_alcance")
		Sonido.efecto("no", -8.0)
		return
	if not r.gastar(Tecnicas.numero(id, "coste_energia")):
		sin_energia.emit()
		maniobra_fallida.emit("sin_energia")
		Sonido.efecto("sin_energia", -6.0)
		return
	punos.set_meta("tecnica", id)
	punos.set_meta("forma", forma)
	if Tecnicas.efecto(id) == "barrer":
		lado_ola = forma
		punos.ensenar_azul(0.5)
	if obj:
		var hacia: Vector3 = obj.global_position - global_position
		_giro_objetivo = atan2(-hacia.x, -hacia.z)
		rotation.y = lerp_angle(rotation.y, _giro_objetivo, 0.6)
		_objetivo_tecnica = obj
	match Tecnicas.animacion(id):
		"martillazo":
			punos.martillazo("d")
		"barrido":
			punos.barrido(forma)
		"aplauso":
			punos.aplauso()
		"lanzar_bolso":
			punos.lanzar_arriba("d")
		"lanzar_bandeja":
			punos.lanzar_plano("d")
		"puno_suelo":
			punos.puno_suelo("d")
		"poseer":
			punos.poseer()
		_:
			punos.gancho("d")
	# Las que no pegan con el puño (ola, bolso, bandeja) hacen su gesto al salir.
	if Tecnicas.animacion(id) in ["barrido", "lanzar_bolso", "lanzar_bandeja"]:
		_gesto_tecnica(id, forma, 1.6)
	tecnica_lanzada.emit(id)
	Estadisticas.sumar("tecnicas_lanzadas")
	Sonido.efecto("tecnica", 0.0, 1.0, 0.0)


# ---------------------------------------------------------------------
#  Recibir
# ---------------------------------------------------------------------

func recibir_golpe(dano: float, desde: Node3D, lado: String = "") -> void:
	if r.vida <= 0.0:
		return
	r.danar(dano)
	Estadisticas.sumar("golpes_recibidos")
	golpe_recibido.emit(dano)
	if desde is Enemigo and (desde as Enemigo).detras_del_jugador():
		golpes_por_detras += 1  # comprobación del apartado 14: debe quedarse en 0
	camara.temblor(Numeros.f("efectos", "temblor_recibir"))
	var s := 0.0
	if lado == "derecha":
		s = 1.0
	elif lado == "izquierda":
		s = -1.0
	camara.golpeada(s)
	borron = maxf(borron, Numeros.f("sensacion", "borron_recibir"))
	punos.sacudir(Vector3(-s, 0.6, 0.4) * Numeros.f("sensacion", "desplazar_guantes"))
	punos.destello(0.0)
	Sonido.efecto("recibir", 0.0)
	Tiempo.parada(Numeros.f("efectos", "parada_golpe"))
	if _comiendo > 0.0:
		_se_cae_la_comida()
	if desde:
		var off := global_position - desde.global_position
		off.y = 0
		_empujon += off.normalized() * 0.12
	if r.vida <= 0.0:
		derrotado.emit()


## Se gira solo hacia "p" con el mismo giro que el empujón, sin empujarle
## (el loro del pirata que llega de lado).
func girar_hacia(p: Vector3) -> void:
	var hacia := p - global_position
	_giro_objetivo = atan2(-hacia.x, -hacia.z)


## Empujón de una distancia fija (el grito de la Vecina del Quinto: 3 m).
## Se reparte en unas décimas y respeta paredes y el corro.
func empujar_metros(desde: Vector3, metros: float) -> void:
	var off := global_position - desde
	off.y = 0
	if off.length() < 0.01:
		off = global_basis.z
	_empuje += off.normalized() * metros
	camara.temblor(0.35)


func empujado(desde: Vector3) -> void:
	var off := global_position - desde
	off.y = 0
	_empujon += off.normalized() * Numeros.f("grupos", "fuerza_empujon") * 0.12
	var hacia := desde - global_position
	_giro_objetivo = atan2(-hacia.x, -hacia.z)
	camara.temblor(0.3)
	Sonido.efecto("empujon", -2.0)


func agarrar(por: Node) -> void:
	_agarrado_por = por
	_clics_agarre = 0
	_ultimo_clic_agarre = ""
	punos.agarrado(true)
	Tiempo.lento = false


func soltar() -> void:
	_agarrado_por = null
	punos.agarrado(false)


func agarrado() -> bool:
	return _agarrado_por != null


func _clic_agarre(lado: String) -> void:
	punos.tiron(lado)
	camara.temblor(0.1)
	Sonido.efecto("forcejeo", -6.0)
	if lado != _ultimo_clic_agarre:
		_clics_agarre += 1
		_ultimo_clic_agarre = lado
	if _clics_agarre >= Numeros.i("abrazafarolas", "clics_para_soltarse") and is_instance_valid(_agarrado_por):
		_agarrado_por.soltado_por_jugador()
		soltar()


func progreso_agarre() -> float:
	return float(_clics_agarre) / float(Numeros.i("abrazafarolas", "clics_para_soltarse"))


# ---------------------------------------------------------------------
#  Comer
# ---------------------------------------------------------------------

func intentar_comer() -> bool:
	if _comiendo > 0.0 or (Partida.d.comida as Array).is_empty() or r.vida >= r.vida_max:
		return false
	if punos.cambiando_guante("i"):
		return false  # come con la izquierda: no mientras se pone otro guante
	if en_pelea() and comidas_en_pelea >= Numeros.i("comida", "maximo_por_pelea"):
		Sonido.efecto("no", -6.0)
		return false
	_comida_tipo = Comida.elegir(Partida.d.comida, r.vida_max - r.vida, r.vida_max)
	Partida.quitar_comida(_comida_tipo)
	_comiendo = Numeros.f("comida", "duracion_mordisco")
	punos.comer(_comida_tipo, _comiendo)
	if en_pelea():
		comidas_en_pelea += 1
	return true


func _comer_proceso(delta: float) -> void:
	if _comiendo <= 0.0:
		return
	_comiendo -= delta
	if _comiendo <= 0.0:
		r.curar(Comida.cura(_comida_tipo))
		Estadisticas.sumar("comida_usada")
		comio.emit(_comida_tipo)
		Sonido.efecto("tragar", -4.0)


func comiendo() -> bool:
	return _comiendo > 0.0


func _se_cae_la_comida() -> void:
	_comiendo = 0.0
	punos.soltar_comida()
	var pos := global_position - global_basis.z * 0.8
	ComidaSuelo.soltar(get_parent(), pos, _comida_tipo)
