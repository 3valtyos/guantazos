class_name ToroJefe
extends Node3D
## El toro de Borja Mari ([DOC] capítulo 6 provisional). Cada 8 s el torero
## saca la capa a un lado del jugador; el toro se coloca por ese lado y, tras
## 1,2 s de aviso, embiste en línea recta por donde estaba el jugador. Se
## esquiva hacia el lado contrario (la tecla de ese lado) o saliendo de la
## línea marcada en el suelo. Daño 25 al jugador y 30 a los matones que se
## lleve por delante. No hay amagos: siempre que sale la capa, embiste. No
## se le puede pegar y no recibe daño: no es un enemigo de la pelea. Si falla,
## frena, se gira y vuelve a su sitio.

var pelea: Pelea
var toro: MeshInstance3D
var ataque: Ataque = null
var embestidas := 0  ## estadísticas (pruebas)
var esquivadas := 0
var aciertos := 0
var arrollados := 0
var sin_aviso := 0  ## comprobación: embestidas sin capa o sin aviso (debe ser 0)

var _estado := "esperando"  ## esperando, colocandose, aviso, embistiendo, frenando, volviendo
var _t := 0.0
var _siguiente := 0.0
var _lado := "derecha"
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _punto := Vector3.ZERO
var _dir := Vector3.FORWARD
var _vel := 0.0
var _resuelto := false
var _tocados: Array = []
var _linea: MeshInstance3D
var _mat_linea: StandardMaterial3D
var _reposo := Vector3.ZERO
var _pedido := false  ## pruebas: embestir en cuanto pueda


func montar(p: Pelea) -> void:
	pelea = p
	toro = Materiales.malla_con(ModelosObjetos.cayetano("toro"), Materiales.personaje())
	add_child(toro)
	_reposo = pelea.centro + Vector3(pelea.radio - 1.5, 0, 0)
	toro.global_position = _reposo
	_mirar(pelea.centro)
	_mat_linea = StandardMaterial3D.new()
	_mat_linea.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_linea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_linea.albedo_color = Color(1, 0.15, 0.1, 0.45)
	_linea = MeshInstance3D.new()
	_linea.mesh = BoxMesh.new()
	_linea.material_override = _mat_linea
	_linea.visible = false
	add_child(_linea)
	_siguiente = Numeros.f("toro", "primera_tras")


func _mirar(p: Vector3) -> void:
	var d := p - toro.global_position
	d.y = 0
	if d.length() > 0.05:
		toro.global_rotation.y = atan2(-d.x, -d.z)


func _torero() -> EnemigoTorero:
	if pelea and is_instance_valid(pelea.jefe) and pelea.jefe is EnemigoTorero:
		return pelea.jefe as EnemigoTorero
	return null


func _physics_process(delta: float) -> void:
	if pelea == null or not is_instance_valid(pelea):
		return
	if pelea.fase == "fin":
		_cancelar()
		return
	if pelea.fase != "pelea":
		return
	_t += delta
	var tr_ := _torero()
	match _estado:
		"esperando":
			toro.position.y = 0.0
			_mirar(pelea.jugador.global_position)
			if tr_ and tr_.vida > 0.0:
				_siguiente -= delta
				if _pedido and not tr_.puede_torear():
					tr_.cancelar_ataque()
					tr_.cambiar("rondar")
				if (_siguiente <= 0.0 or _pedido) and tr_.puede_torear():
					_pedido = false
					_colocarse()
		"colocandose":
			# Se ve venir: trota hasta su sitio, por el lado de la capa.
			if _andar_hacia(_desde, Numeros.f("toro", "velocidad_trote"), delta) or _t > 3.0:
				_empezar_aviso()
		"aviso":
			_mirar(_punto)
			toro.position.y = absf(sin(_t * 14.0)) * 0.05
			var u := clampf(_t / Numeros.f("toro", "aviso"), 0.0, 1.0)
			_mat_linea.albedo_color.a = 0.25 + 0.4 * absf(sin(_t * (6.0 + u * 18.0)))
			var recorrido := (_punto - _desde).length() / _vel
			if ataque and pelea.reloj >= ataque.t_impacto - recorrido:
				_estado = "embistiendo"
				_t = 0.0
				Sonido.efecto("empujon", 0.0, 0.6)
		"embistiendo":
			toro.global_position += _dir * _vel * delta
			toro.position.y = absf(sin(_t * 18.0)) * 0.12
			_arrollar()
			if ataque and not _resuelto and pelea.reloj >= ataque.t_impacto:
				_resolver()
			if (toro.global_position - _desde).dot(_dir) >= (_hasta - _desde).dot(_dir):
				_estado = "frenando"
				_t = 0.0
				_linea.visible = false
				Efectos.polvo(get_parent(), toro.global_position, 20)
		"frenando":
			var v := _vel * maxf(1.0 - _t / 0.6, 0.0)
			toro.global_position += _dir * v * delta
			if _t >= 0.6:
				_estado = "volviendo"
				_t = 0.0
		"volviendo":
			if _andar_hacia(_reposo, Numeros.f("toro", "velocidad_trote"), delta) or _t > 4.0:
				_estado = "esperando"
				_siguiente = Numeros.f("toro", "cada")


func _andar_hacia(p: Vector3, vel: float, delta: float) -> bool:
	var d := p - toro.global_position
	d.y = 0
	if d.length() < 0.3:
		return true
	_mirar(p)
	toro.global_position += d.normalized() * minf(vel * delta, d.length())
	toro.position.y = absf(sin(_t * 10.0)) * 0.08
	return false


## El torero saca la capa: el toro se pone por ese lado del jugador.
func _colocarse() -> void:
	var j := pelea.jugador
	_lado = ["derecha", "izquierda"].pick_random()
	var s := j.global_basis.x if _lado == "derecha" else -j.global_basis.x
	s.y = 0
	s = s.normalized()
	_punto = Vector3(j.global_position.x, pelea.centro.y, j.global_position.z)
	# Sale desde unos metros por ese lado (dentro del corro si se puede).
	var rel := _punto - pelea.centro
	rel.y = 0
	var b := rel.dot(s)
	var c := rel.length_squared() - pelea.radio * pelea.radio
	var hasta_borde := -b + sqrt(maxf(b * b - c, 0.0))
	var dist := clampf(minf(Numeros.f("toro", "distancia_salida"), hasta_borde - 0.5), 4.0, Numeros.f("toro", "distancia_salida"))
	_desde = _punto + s * dist
	_dir = -s
	_hasta = _punto - s * Numeros.f("toro", "pasa_de_largo")
	_vel = Numeros.f("toro", "velocidad")
	_estado = "colocandose"
	_t = 0.0
	var tr_ := _torero()
	if tr_:
		tr_.sacar_capa(_lado, Numeros.f("toro", "aviso") + 3.0)


func _empezar_aviso() -> void:
	var j := pelea.jugador
	var tr_ := _torero()
	if tr_ == null or tr_.estado != "capa":
		sin_aviso += 1
	_estado = "aviso"
	_t = 0.0
	_resuelto = false
	_tocados.clear()
	toro.global_position = Vector3(_desde.x, toro.global_position.y, _desde.z)
	_mirar(_punto)
	# Línea en el suelo por donde va a pasar.
	var largo := (_hasta - _desde).length()
	(_linea.mesh as BoxMesh).size = Vector3(Numeros.f("toro", "ancho_linea"), 0.02, largo)
	_linea.global_position = (_desde + _hasta) * 0.5 + Vector3(0, 0.03, 0)
	_linea.global_rotation = Vector3(0, atan2(-_dir.x, -_dir.z), 0)
	_linea.visible = true
	ataque = Ataque.new(toro, _lado, pelea.reloj + Numeros.f("toro", "aviso"), Dificultad.dano_recibido(Numeros.f("toro", "dano")))
	ataque.especial = "toro"
	ataque.pos_jugador_inicio = j.global_position
	pelea.registrar_ataque(ataque)
	embestidas += 1
	Sonido.efecto("aviso", -2.0, 0.7)
	if pelea.hud and not Partida.d.tutoriales.has("toro"):
		Partida.d.tutoriales["toro"] = true
		pelea.hud.mostrar_tutorial(tr("TUTORIAL_TORO") % Dificultad.tecla_para(_lado), 6.0)


func _resolver() -> void:
	_resuelto = true
	var a := ataque
	ataque = null
	pelea.quitar_ataque(a)
	var j := pelea.jugador
	var rel := j.global_position - _punto
	rel.y = 0
	var fuera := absf(rel.dot(Vector3(-_dir.z, 0, _dir.x))) > Numeros.f("toro", "ancho_linea") * 0.5 + 0.3
	if a.resuelto == "esquivado" or (a.resuelto == "" and fuera):
		esquivadas += 1
		Sonido.efecto("publico_ole", 0.0, 1.1)
		if pelea.publico:
			pelea.publico.vitorear(1.0)
		return
	if j.r.vida > 0.0:
		aciertos += 1
		j.recibir_golpe(a.dano, null, "alto")
		j.camara.temblor(0.6)
		Efectos.impacto(j.get_parent(), j.global_position + Vector3(0, 1.2, 0), _dir, true)


## Se lleva por delante a los matones que estén en la línea (no al torero).
func _arrollar() -> void:
	for e in pelea.enemigos_activos():
		if e == pelea.jefe or e in _tocados:
			continue
		var d := e.global_position - toro.global_position
		d.y = 0
		if d.length() < Numeros.f("toro", "radio_cuerpo"):
			_tocados.append(e)
			arrollados += 1
			e.recibir_golpe(Numeros.f("toro", "dano_matones"), toro, "toro")
			if e.vida > 0.0 and e.has_method("barrer"):
				var lado := Vector3(-_dir.z, 0, _dir.x) * (1.0 if d.dot(Vector3(-_dir.z, 0, _dir.x)) >= 0.0 else -1.0)
				e.barrer(lado + _dir * 0.5, 2.5, 0.3)


func _cancelar() -> void:
	if ataque and pelea and is_instance_valid(pelea):
		pelea.quitar_ataque(ataque)
	ataque = null
	if _linea:
		_linea.visible = false


## Pruebas (F7): el torero saca la capa ya.
func provocar(cosa: String) -> void:
	if cosa == "toro":
		_pedido = true  # en cuanto esté en su sitio (si está volviendo, al llegar)
