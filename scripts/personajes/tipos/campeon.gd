class_name EnemigoCampeon
extends Enemigo
## El campeón, jefe del barrio final ([DOC] «Barrio final: Rico abandonado»).
##
## Al encontrarlo es de tu tamaño y pelea con sus últimos Aprendices, pero
## todavía no se deja tocar. Cuando cae el último, se inyecta la jeringa y se
## hace gigante (9 m). Contra el gigante se pelea a solas, en 3 fases de 300
## de vida, con unos segundos para comer entre fase y fase:
##   1. pisotones y manotazos;
##   2. puñetazos y cabezazos que rompen las mansiones;
##   3. combos larguísimos con golpes en plancha.
## Solo se le puede pegar en sus momentos: con el pie apoyado tras un
## pisotón, tirado en el suelo tras una plancha, o un instante tras esquivarle
## un golpe o acabar un combo. Cada golpe suyo es un Ataque normal: se
## esquiva con su tecla en cámara lenta (o apartándose a tiempo). Los combos
## enseñan por adelantado sus teclas (FilaCombo) y gastan la concentración a
## la mitad; si se falla una tecla, se recibe ese golpe y el combo sigue.
## No le quita la colección al jugador ni usa los guantes de los jefes: lleva
## los suyos, los 2.0, con luces. Números en [campeon] y [combos_campeon].

const VENTANAS := ["g_pie", "g_suelo", "g_aturdido", "g_cansado"]

var gigante := false
var fase_gigante := 0  ## 1, 2 o 3 (0: aún de tu tamaño)
var golpes_recibidos_gigante := 0  ## estadísticas (pruebas)
var golpes_esquivados := 0  ## estadísticas (pruebas)
var golpes_acertados := 0  ## estadísticas (pruebas)
var combos_hechos: Array[int] = []  ## teclas de cada combo terminado (pruebas)
var combos_concentracion: Array[int] = []  ## concentración que le quedaba al jugador al acabar cada combo (pruebas)
var combos_fallos: Array[int] = []  ## golpes recibidos en cada combo (pruebas)
var _fallos_combo := 0
var _sin_combo := 0
var _golpe := ""  ## el ataque en curso: manotazo, punetazo, pisoton, plancha, cabezazo
var _combo: Array[Dictionary] = []  ## {ataque, restante (s reales), golpe}
var _avisado_todavia := false
var _luces: Array[OmniLight3D] = []
var _escala := 1.0
var _forma: CollisionShape3D
var _aro: MeshInstance3D  ## aro amarillo en el suelo alrededor del pie apoyado: «¡pégale!»


static func C(clave: String) -> float:
	return Numeros.f("campeon", clave)


static func K(clave: String) -> float:
	return Numeros.f("combos_campeon", clave)


func _al_crear() -> void:
	for n in get_children():
		if n is CollisionShape3D:
			_forma = n
	# Las luces de sus guantes 2.0
	for lado in ["d", "i"]:
		var l := OmniLight3D.new()
		l.omni_range = 1.6
		l.light_energy = 1.4
		cuerpo.j["mano_" + lado].add_child(l)
		_luces.append(l)


func _aspecto() -> Dictionary:
	return Aspectos.de("campeon")


# ---------------------------------------------------------------------
#  De tu tamaño: pelea con sus Aprendices y aún no se deja tocar
# ---------------------------------------------------------------------

func se_puede_golpear() -> bool:
	if gigante:
		return estado in VENTANAS
	return super()


func _defensa(cantidad: float, desde: Node3D, tipo_golpe: String) -> float:
	if gigante:
		return cantidad
	# [SUSTITUTO] Mientras quedan Aprendices, para todo: «todavía no».
	cuerpo.aplastar(1.0)
	Sonido.efecto("bloqueo", -4.0)
	if not _avisado_todavia and pelea and pelea.hud:
		_avisado_todavia = true
		pelea.hud.bocadillos.decir(self, tr("CAMPEON_TODAVIA_NO"), 2.0)
	return 0.0


func _quedan_otros() -> bool:
	if not pelea.cola.is_empty() or not pelea.reserva_jefe.is_empty():
		return true
	if pelea.aterrizajes and is_instance_valid(pelea.aterrizajes) and pelea.aterrizajes.get("pendientes") is Array \
			and not (pelea.aterrizajes.get("pendientes") as Array).is_empty():
		return true
	for e in pelea.enemigos:
		if e != self and is_instance_valid(e) and e.estado != "ko" and not e.caido_del_todo:
			return true
	return false


func _proceso_tipo(delta: float, dist: float) -> bool:
	_luces_gamer()
	if estado == "g_inyeccion":
		_frenar(delta)
		return true
	if not gigante:
		if estado == "ko" or vida <= 0.0:
			return false
		if pelea.fase == "pelea" and estado not in ["aviso", "golpe"] and not _quedan_otros():
			_inyectarse()
			return true
		return false
	_gigante(delta, dist)
	return true


func _mirar_a(dir: Vector3, delta: float, vel: float) -> void:
	if estado in ["g_suelo", "g_inyeccion", "g_descanso", "g_ko"]:
		return
	super(dir, delta, vel * (0.35 if gigante else 1.0))


## Luces gamer: cambian de color a la vez que las de los guantes 2.0.
func _luces_gamer() -> void:
	var col := Guantes.color_luz_2(Guantes.luz_2())
	for l in _luces:
		l.light_color = col


# ---------------------------------------------------------------------
#  La jeringa
# ---------------------------------------------------------------------

func _inyectarse() -> void:
	cancelar_ataque()
	pelea.devolver_turno(self)
	cambiar("g_inyeccion")
	var j := jugador
	j.control = false
	Tiempo.lento = false
	# Mientras se inyecta, la regla de la pelea se para (no se puede esquivar).
	if pelea.caida:
		pelea.caida.activa = false
	j.mirar_hacia(global_position)
	var hud := pelea.hud
	var jer := cuerpo.sostener(ModelosObjetos.jeringa(), "d", Vector3(0, -0.12, 0), Vector3(0, 0, 0))
	cuerpo.pose(Poses.mazazo(true), 0.6)
	if hud:
		hud.bocadillos.decir(self, tr("CAMPEON_JERINGA"), 2.2)
	await get_tree().create_timer(1.6, false).timeout
	if not is_inside_tree():
		return
	cuerpo.pose(Poses.mezclar(Poses.guardia(), {"hombro_d": Vector3(60, 0, -60), "codo_d": Vector3(120, 0, 0)}), 0.15)
	Sonido.efecto("jeringa", 0.0, 1.0, 0.0)
	cuerpo.aplastar(2.0)
	await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree():
		return
	jer.queue_free()
	# Crece: de su tamaño a 9 m, temblando.
	Sonido.efecto("crecer", 0.0, 1.0, 0.0)
	Sonido.intensidad(1.0)
	j.empujar_metros(global_position, maxf(C("distancia") - global_position.distance_to(j.global_position), 0.0) + 1.0)
	var fin := C("altura_gigante") / 1.9
	var tw := create_tween()
	tw.tween_method(_poner_escala, 1.0, fin, C("segundos_crecer")).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for k in 6:
		get_tree().create_timer(k * C("segundos_crecer") / 6.0, false).timeout.connect(func() -> void:
			if is_instance_valid(j):
				j.camara.temblor(0.6))
	cuerpo.pose(Poses.mezclar(Poses.guardia(), {"hombro_d": Vector3(170, 0, 40), "hombro_i": Vector3(170, 0, -40), "torso": Vector3(10, 0, 0)}), C("segundos_crecer") * 0.5)
	await tw.finished
	if not is_inside_tree():
		return
	gigante = true
	radio_golpe = C("radio_golpe")
	_mirar_arriba()
	if hud:
		hud.mostrar_cartel(tr("CAMPEON_GIGANTE"), tr("CAMPEON_FASE") % 1, 3.0)
	await get_tree().create_timer(1.5, false).timeout
	if not is_inside_tree():
		return
	j.control = true
	if pelea.caida:
		pelea.caida.activa = true
	_empezar_fase(1)


## La cámara sube un poco para verle entero (luego se mira como siempre).
func _mirar_arriba() -> void:
	var cab: Node3D = jugador.cabeza
	create_tween().tween_property(cab, "rotation:x", deg_to_rad(C("mirar_arriba")), 0.8).set_trans(Tween.TRANS_SINE)


func _poner_escala(s: float) -> void:
	_escala = s
	cuerpo.scale = Vector3.ONE * s
	if _forma:
		_forma.scale = Vector3.ONE * s
		# La cápsula crece desde su centro: se sube con la escala para que
		# no se meta bajo el suelo (si no, el gigante flotaba en el aire y
		# el pie del pisotón no llegaba a tocar el suelo).
		_forma.position.y = 0.9 * s


## Pruebas: salta directamente al gigante en la fase pedida.
func probar_gigante(fase: int) -> void:
	_poner_escala(C("altura_gigante") / 1.9)
	gigante = true
	radio_golpe = C("radio_golpe")
	vida = C("vida_fase") * (4 - fase)
	Sonido.intensidad(1.0)
	_mirar_arriba()
	_empezar_fase(fase)


func _empezar_fase(f: int) -> void:
	fase_gigante = f
	_sin_combo = 0
	cambiar("g_espera")
	descanso = 1.2
	cuerpo.pose(_pose_guardia(), 0.4)


# ---------------------------------------------------------------------
#  El gigante
# ---------------------------------------------------------------------

func _gigante(delta: float, dist: float) -> void:
	_actualizar_aro()
	match estado:
		"g_espera":
			_colocarse(delta, dist)
			if descanso <= 0.0 and pelea.fase == "pelea" and jugador.control:
				_elegir_ataque()
		"g_aviso":
			# Da un paso hacia el jugador para que el golpe le llegue de verdad.
			if dist > C("distancia_golpe") + 0.3:
				var hacia := jugador.global_position - global_position
				hacia.y = 0
				_ir_hacia(jugador.global_position - hacia.normalized() * C("distancia_golpe"), C("velocidad") * 2.5, delta)
			else:
				_frenar(delta)
			if ataque and pelea.reloj >= ataque.t_impacto - Numeros.f("enemigos", "duracion_golpe"):
				cambiar("g_golpe")
				cuerpo.pose(_pose_de(_golpe, ataque.lado, false), Numeros.f("enemigos", "duracion_golpe"), Tween.TRANS_EXPO, Tween.EASE_OUT)
				Sonido.efecto("zas", -2.0, 0.5, 0.1)
		"g_golpe":
			_frenar(delta)
			if ataque and pelea.reloj >= ataque.t_impacto:
				_resolver_gigante(ataque)
		"g_combo":
			_frenar(delta)
			_proceso_combo()
		"g_pie", "g_aturdido", "g_cansado", "g_suelo":
			_frenar(delta)
			if t_estado >= _ventana(estado):
				_levantarse()
		"g_levantarse":
			_frenar(delta)
			if t_estado >= 0.6:
				cambiar("g_espera")
				descanso = randf_range(C("descanso_min"), C("descanso_max"))
		"g_descanso":
			_frenar(delta)
			if t_estado >= C("segundos_comer"):
				Sonido.efecto("presentacion_jefe", -2.0)
				jugador.camara.temblor(0.5)
				cuerpo.pose(_pose_guardia(), 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
				_empezar_fase(fase_gigante + 1)
		"g_ko":
			_frenar(delta)
		_:
			_frenar(delta)


## Se queda a su distancia del jugador (ni encima ni lejos).
func _colocarse(delta: float, dist: float) -> void:
	var quiere := C("distancia")
	if absf(dist - quiere) < 0.6:
		_frenar(delta)
		return
	var hacia := jugador.global_position - global_position
	hacia.y = 0
	var objetivo := jugador.global_position - hacia.normalized() * quiere
	_ir_hacia(objetivo, C("velocidad"), delta)


func _ventana(e: String) -> float:
	match e:
		"g_pie":
			return C("ventana_pisoton")
		"g_suelo":
			return C("ventana_plancha")
		"g_cansado":
			return C("ventana_tras_combo")
	return C("ventana_esquivado")


func _elegir_ataque() -> void:
	var f := fase_gigante
	var p_combo := K("prob_combo_%d" % f)
	if randf() < p_combo or _sin_combo >= int(K("maximo_sin_combo")):
		_sin_combo = 0
		_empezar_combo()
		return
	_sin_combo += 1
	var opciones: Array = (Barrios.valor("rico", "campeon", "ataques_fase_%d" % f, ["manotazo"]) as Array)
	_preparar_gigante(str(opciones[randi() % opciones.size()]))


func _lado_de(golpe: String) -> String:
	match golpe:
		"pisoton":
			return "bajo"  # se esquiva saltando atrás
		"cabezazo":
			return "alto"  # se esquiva agachándose
		"punetazo":
			return ["derecha", "izquierda", "alto"][randi() % 3]
	return "derecha" if randf() < 0.5 else "izquierda"


func _preparar_gigante(golpe: String) -> void:
	_golpe = golpe
	var lado := _lado_de(golpe)
	var aviso := C("aviso_" + golpe)
	ataque = Ataque.new(self, lado, pelea.reloj + aviso, Dificultad.dano_recibido(C("dano_" + golpe)))
	ataque.especial = "gigante_" + golpe
	ataque.pos_jugador_inicio = jugador.global_position
	pelea.registrar_ataque(ataque)
	cambiar("g_aviso")
	cuerpo.pose(_pose_de(golpe, lado, true), aviso * 0.8, Tween.TRANS_QUAD, Tween.EASE_OUT)
	Sonido.efecto("aviso", -8.0, 0.6, 0.1)


func _resolver_gigante(a: Ataque) -> void:
	pelea.quitar_ataque(a)
	ataque = null
	var acierta := _acierta_gigante(a)
	_efecto_golpe(_golpe, a)
	if acierta:
		golpes_acertados += 1
		jugador.recibir_golpe(a.dano, self, a.lado)
	else:
		golpes_esquivados += 1
		if a.resuelto == "esquivado":
			Sonido.efecto("fallo", -4.0, 0.6)
	match _golpe:
		"pisoton":
			# Apoya el pie: es el momento de pegarle.
			cambiar("g_pie")
		"plancha":
			cambiar("g_suelo")
		"cabezazo":
			if not acierta:
				_romper_mansion()
			cambiar("g_aturdido" if not acierta else "g_levantarse")
		_:
			cambiar("g_aturdido" if a.resuelto == "esquivado" else "g_levantarse")
	if estado == "g_levantarse":
		cuerpo.pose(_pose_guardia(), 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)


## ¿Le da? Con la tecla buena en cámara lenta, nunca. Sin cámara lenta, cada
## golpe se puede evitar apartándose a tiempo (o agachándose del cabezazo).
func _acierta_gigante(a: Ataque) -> bool:
	if a.resuelto == "esquivado":
		return false
	if a.resuelto == "fallado":
		return true
	if jugador.r.vida <= 0.0:
		return false
	var mov := jugador.global_position - a.pos_jugador_inicio
	mov.y = 0
	match _golpe:
		"pisoton":
			return mov.length() < C("radio_pisoton")
		"plancha":
			return mov.length() < C("radio_plancha")
		"cabezazo":
			return not jugador.agachado() and mov.length() < C("apartarse")
	if a.lado == "alto" and jugador.agachado():
		return false
	return mov.length() < C("apartarse")


func _efecto_golpe(golpe: String, a: Ataque) -> void:
	var cam := jugador.camara
	match golpe:
		"pisoton":
			Efectos.polvo(get_parent(), a.pos_jugador_inicio, 40)
			Sonido.efecto("pisoton", 0.0, 1.0, 0.05)
			cam.temblor(0.9)
		"plancha":
			Efectos.polvo(get_parent(), global_position.lerp(a.pos_jugador_inicio, 0.7), 70)
			Sonido.efecto("pisoton", 2.0, 0.7, 0.0)
			cam.temblor(1.2)
		_:
			Sonido.efecto("zas", 0.0, 0.5, 0.1)
			cam.temblor(0.4)


## [DOC] fase 2: los cabezazos rompen las mansiones. [SUSTITUTO] caen
## cascotes y polvo por detrás del jugador, en el borde de la explanada.
func _romper_mansion() -> void:
	var detras := jugador.global_position - global_position
	detras.y = 0
	var borde := pelea.centro + detras.normalized() * (pelea.radio + 2.0)
	Efectos.polvo(get_parent(), borde, 60)
	var malla := BoxMesh.new()
	malla.size = Vector3(0.7, 0.5, 0.6)
	for k in 8:
		var p := borde + Vector3(randf_range(-3, 3), 6.0 + randf() * 4.0, randf_range(-3, 3))
		Efectos.lanzar_objeto(get_parent(), malla, p, Vector3(randf_range(-2, 2), -2.0, randf_range(-2, 2)), 1.6)
	Sonido.efecto("armadura_rota", 0.0, 0.6, 0.0)
	jugador.camara.temblor(1.0)
	if pelea.hud and not Partida.d.tutoriales.has("campeon_mansion"):
		Partida.d.tutoriales["campeon_mansion"] = true
		pelea.hud.bocadillos.decir(self, tr("CAMPEON_MANSION"), 2.0)


## Mientras tiene el pie apoyado tras un pisotón, un aro amarillo que late
## alrededor del pie: ese es el momento de pegarle.
func _actualizar_aro() -> void:
	var ver := estado == "g_pie" and cuerpo.j.has("rodilla_d")
	if not ver:
		if _aro:
			_aro.visible = false
		return
	if _aro == null:
		_aro = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = C("aro_pie_radio") - 0.45
		t.outer_radius = C("aro_pie_radio")
		t.rings = 32
		_aro.mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Estilo.AMARILLO
		m.no_depth_test = false
		_aro.material_override = m
		_aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(_aro)
	var rodilla: Node3D = cuerpo.j["rodilla_d"]
	var pie := rodilla.global_transform * Vector3(0, -6.0 * Cuerpo.T, 0)
	_aro.global_position = Vector3(pie.x, global_position.y + 0.06, pie.z)
	var latido := 0.5 + 0.5 * sin(t_estado * 9.0)
	_aro.scale = Vector3.ONE * (1.0 + 0.12 * latido)
	(_aro.material_override as StandardMaterial3D).albedo_color.a = 0.55 + 0.45 * latido
	_aro.visible = true


func _exit_tree() -> void:
	if is_instance_valid(_aro):
		_aro.queue_free()


func _levantarse() -> void:
	cambiar("g_levantarse")
	cuerpo.pose(_pose_guardia(), 0.6, Tween.TRANS_BACK, Tween.EASE_OUT)


func _pose_de(golpe: String, lado: String, aviso: bool) -> Dictionary:
	match golpe:
		"pisoton":
			# Levanta la pierna y la deja caer hasta el suelo: zancada con la
			# espinilla derecha vertical (el pie plano en el suelo) y la otra
			# pierna estirada atrás; la cadera baja lo justo para que los dos
			# pies toquen el suelo (muslo 5 vóxeles, espinilla 6).
			if aviso:
				return Poses.mezclar(Poses.guardia(), {"pierna_d": Vector3(70, 0, 4), "rodilla_d": Vector3(-75, 0, 0), "torso": Vector3(-8, 0, 0)})
			var a := 45.0
			var baja := 5.0 * (1.0 - cos(deg_to_rad(a)))
			var atras := rad_to_deg(acos((11.0 - baja) / 11.0))
			return Poses.mezclar(Poses.guardia(), {"pierna_d": Vector3(a, 0, 4), "rodilla_d": Vector3(-a, 0, 0),
				"pierna_i": Vector3(-atras, 0, -3), "rodilla_i": Vector3.ZERO,
				"torso": Vector3(-16, 0, 0), "cadera_pos": Vector3(0, -baja * Cuerpo.T, 0)})
		"plancha":
			if aviso:
				return Poses.mazazo(true)
			# Todo el cuerpo encima, de frente.
			return Poses.mezclar(Poses.ko(), {"raiz_rot": Vector3(-84, 0, 0), "raiz_pos": Vector3(0, 0.12, 0),
				"hombro_d": Vector3(170, 0, 20), "hombro_i": Vector3(170, 0, -20)})
		"cabezazo":
			return Poses.embestida(aviso)
		"manotazo":
			if aviso:
				return Poses.aviso(lado)
			return Poses.mezclar(Poses.golpe(lado), {"codo_d": Vector3(10, 0, 0), "codo_i": Vector3(10, 0, 0)})
	return Poses.aviso(lado) if aviso else Poses.golpe(lado)


# ---------------------------------------------------------------------
#  Combos de esquivas
# ---------------------------------------------------------------------

## Una ristra de golpes seguidos. Se prepara un momento (con el aviso de
## combo) y luego llega un golpe cada «segundos_tecla» segundos reales:
## igual de largo con o sin cámara lenta. En la fase 3 acaba en plancha.
func _empezar_combo() -> void:
	var f := fase_gigante
	var n := int(K("teclas_%d" % f))
	var paso := K("segundos_tecla_%d" % f)
	_combo.clear()
	var lados := ["derecha", "izquierda", "alto", "bajo"]
	var antes := ""
	var repetido := 0
	for k in n:
		var golpe := "manotazo" if f == 1 else "punetazo"
		var lado: String = lados[randi() % lados.size()]
		# Nunca tres iguales seguidos
		if lado == antes:
			repetido += 1
			if repetido >= 2:
				lado = lados[(lados.find(lado) + 1 + randi() % 3) % 4]
				repetido = 0
		else:
			repetido = 0
		antes = lado
		if f == 3 and k == n - 1:
			golpe = "plancha"
			lado = "derecha" if randf() < 0.5 else "izquierda"
		var restante := K("preparacion") + paso * k
		var a := Ataque.new(self, lado, pelea.reloj + restante * Engine.time_scale, Dificultad.dano_recibido(C("dano_" + golpe)))
		a.especial = "combo_gigante"
		a.abierto = k == 0
		a.pos_jugador_inicio = jugador.global_position
		pelea.registrar_ataque(a)
		_combo.append({"ataque": a, "restante": restante, "golpe": golpe})
	pelea.combo_gigante = true
	cambiar("g_combo")
	cuerpo.pose(Poses.mazazo(true), K("preparacion") * 0.6)
	Sonido.efecto("presentacion_jefe", -4.0, 1.3)
	if pelea.hud:
		pelea.hud.fila_combo.empezar(self)
		if not Tiempo.lento and not Partida.d.tutoriales.has("combo_campeon"):
			Partida.d.tutoriales["combo_campeon"] = true
			pelea.hud.mostrar_tutorial(tr("CAMPEON_COMBO") % Ajustes.nombre_tecla("concentrar"), 5.0)


## Golpes del combo que quedan por llegar (para la fila de teclas).
func combo_pendiente() -> Array[Ataque]:
	var r: Array[Ataque] = []
	for c in _combo:
		r.append(c.ataque)
	return r


func _proceso_combo() -> void:
	var dt := get_physics_process_delta_time()  # tiempo de juego...
	var real := dt / maxf(Engine.time_scale, 0.01)  # ...pasado a real
	for c in _combo:
		c.restante = float(c.restante) - real
		(c.ataque as Ataque).t_impacto = pelea.reloj + maxf(float(c.restante), 0.0) * Engine.time_scale
	if _combo.is_empty():
		return
	var primero: Dictionary = _combo[0]
	var a: Ataque = primero.ataque
	a.abierto = true
	# El gesto: un poco antes de llegar
	if float(primero.restante) <= 0.12 and not primero.get("gesto", false):
		primero["gesto"] = true
		cuerpo.pose(_pose_de(str(primero.golpe), a.lado, false), 0.1, Tween.TRANS_EXPO, Tween.EASE_OUT)
		Sonido.efecto("zas", -4.0, 0.6, 0.15)
	if float(primero.restante) > 0.0:
		return
	_combo.pop_front()
	pelea.quitar_ataque(a)
	_golpe = str(primero.golpe)
	_efecto_golpe(_golpe, a)
	# Si falla una tecla, recibe ese golpe y el combo sigue desde la siguiente.
	if a.resuelto == "esquivado":
		golpes_esquivados += 1
	else:
		golpes_acertados += 1
		_fallos_combo += 1
		jugador.recibir_golpe(a.dano, self, a.lado)
	if not _combo.is_empty():
		var sig: Dictionary = _combo[0]
		cuerpo.pose(_pose_de(str(sig.golpe), (sig.ataque as Ataque).lado, true), 0.12)
		return
	combos_hechos.append(int(K("teclas_%d" % fase_gigante)))
	combos_concentracion.append(int(jugador.r.concentracion))
	combos_fallos.append(_fallos_combo)
	_fallos_combo = 0
	pelea.combo_gigante = false
	if pelea.hud:
		pelea.hud.fila_combo.terminar()
	if _golpe == "plancha":
		cambiar("g_suelo")
	else:
		cambiar("g_cansado")
		cuerpo.pose(Poses.aturdido(), 0.3)


func cancelar_ataque() -> void:
	super()
	for c in _combo:
		pelea.quitar_ataque(c.ataque)
	_combo.clear()
	if pelea:
		pelea.combo_gigante = false
		if pelea.hud:
			pelea.hud.fila_combo.terminar()


# ---------------------------------------------------------------------
#  Recibir: solo en sus momentos, y por fases
# ---------------------------------------------------------------------

func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	if not gigante:
		return super(cantidad, desde, tipo_golpe)
	if not se_puede_golpear():
		return false
	golpes_recibidos_gigante += 1
	var suelo := C("vida_fase") * (3 - fase_gigante)  # no pasa de fase de un golpe
	vida = maxf(vida - cantidad, suelo)
	golpeado.emit(self, cantidad)
	cuerpo.aplastar(0.6)
	var donde := jugador.global_position.lerp(global_position, 0.35) + Vector3(0, 1.2, 0)
	Efectos.impacto(get_parent(), donde, (global_position - jugador.global_position).normalized(), tipo_golpe != "normal")
	_sonar_golpe(tipo_golpe != "normal")
	if vida <= suelo + 0.01:
		if fase_gigante >= 3:
			_vencido_gigante()
		else:
			_fin_de_fase()
	return true


## Entre fases: se arrodilla, ruge y hay unos segundos para comer.
func _fin_de_fase() -> void:
	cancelar_ataque()
	cambiar("g_descanso")
	cuerpo.pose(Poses.rodilla(), 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
	Sonido.efecto("ko", 0.0, 0.6)
	jugador.camara.temblor(0.8)
	if pelea.hud:
		pelea.hud.mostrar_cartel(tr("CAMPEON_FASE") % (fase_gigante + 1), tr("CAMPEON_COME") % Ajustes.nombre_tecla("comer"), C("segundos_comer") * 0.8)


func _vencido_gigante() -> void:
	cancelar_ataque()
	cambiar("g_ko")
	cuerpo.pose(Poses.rodilla(), 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
	Sonido.efecto("ko", 2.0, 0.5)
	Sonido.intensidad(0.3)
	jugador.camara.temblor(1.2)
	# Se le pasa el efecto: vuelve a su tamaño y cae.
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_method(_poner_escala, _escala, 1.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if not is_inside_tree():
		return
	gigante = false
	radio_golpe = 0.6
	vida = 0.0
	cuerpo.pose(Poses.ko(), 0.45, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
	cuerpo.en_guardia = false
	Efectos.polvo(get_parent(), global_position, 20)
	Sonido.efecto("caida", 0.0)
	cambiar("ko")
	caido_del_todo = false
	vencido.emit(self)
