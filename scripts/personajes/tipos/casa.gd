class_name EnemigoCasa
extends Enemigo
## La Casa Encantada, jefa de Fantasma ([DOC] capítulo 10 provisional). No
## tiene cuerpo: es la casa entera. Tiene una barra de vida normal (500) y
## vale pegar a cualquier cosa del salón: paredes, puertas y lámparas
## (ParteCasa). Ataca con puertas (tiemblan 1 s y salen volando hacia el
## jugador) y con lámparas (se ponen encima, su sombra marca el sitio durante
## 1 s y caen). Daño 18. Se esquivan apartándose o con la tecla que sale. No se
## deja poseer. La pelea es dentro y los 5 matones reservados entran desde el
## principio. Números en [casa].

var puertas: Array = []  ## [{nodo, pie, n}] del constructor
var lamparas: Array[Node3D] = []
var partes: Array[ParteCasa] = []
## Para las pruebas.
var portazos := 0
var lamparazos := 0
var esquivados := 0
var aciertos := 0
var golpes_recibidos := 0

var _montada := false
var _siguiente := 0.0
var _ataque_tipo := ""  ## "", "puerta" o "lampara"
var _t := 0.0
var _puerta: Dictionary = {}
var _lampara: Node3D
var _desde := Vector3.ZERO
var _punto := Vector3.ZERO
var _sombra: MeshInstance3D
var _bajas := {}  ## lámpara -> segundos que le quedan abajo
var _temblor := {}  ## nodo -> segundos de temblor


## Pone la cadena de una lámpara a «largo» metros.
static func colgar(raiz: Node3D, largo: float) -> void:
	raiz.set_meta("largo", largo)
	var cadena := raiz.get_node_or_null("Cadena") as MeshInstance3D
	var pantalla := raiz.get_node_or_null("Pantalla") as Node3D
	if cadena:
		cadena.scale = Vector3(1, maxf(largo, 0.05), 1)
		cadena.position = Vector3(0, -largo * 0.5, 0)
	if pantalla:
		pantalla.position = Vector3(0, -largo, 0)


func _al_crear() -> void:
	cuerpo.visible = false
	collision_layer = 0
	collision_mask = 0


func se_puede_golpear() -> bool:
	return false  # se le pega en sus partes (ParteCasa)


## El dibujo de su recuadro en la barra de vida: una casita torcida.
func malla_retrato() -> Mesh:
	return ModelosObjetos.fantasma("casita")


func se_puede_poseer() -> bool:
	return false  # [DOC] la Posesión no afecta a la Casa


func _montar() -> void:
	_montada = true
	# El salón lo hace el constructor del barrio; el barrio lo pasa a la pelea.
	var s: Dictionary = pelea.opciones.get("casa", {})
	puertas = s.get("puertas", [])
	for l in s.get("lamparas", []):
		lamparas.append(l)
	for info in s.get("paredes", []):
		_poner_parte("pared", info.p, null)
	for p in puertas:
		_poner_parte("puerta", (p.pie as Vector3) + (p.n as Vector3) * 0.2 + Vector3(0, 1.2, 0), null)
	for l in lamparas:
		_poner_parte("lampara", l.global_position, l)
	_siguiente = Numeros.f("casa", "primer_ataque")
	_sombra = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = Numeros.f("casa", "radio_lampara")
	cm.bottom_radius = cm.top_radius
	cm.height = 0.02
	_sombra.mesh = cm
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.05, 0.02, 0.06, 0.6)
	_sombra.material_override = mt
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.visible = false
	pelea.add_child(_sombra)


func _poner_parte(t: String, pos: Vector3, lampara: Node3D) -> void:
	var p := ParteCasa.new()
	pelea.add_child(p)
	p.global_position = pos
	p.montar(self, t)
	p.lampara = lampara
	if t == "puerta":
		p.radio_golpe = 0.9
	partes.append(p)


func lampara_baja(l: Node3D) -> bool:
	return _bajas.has(l)


## Le han dado en una de sus partes: tiembla eso y baja la vida.
func golpe_en_parte(parte: ParteCasa, cantidad: float, desde: Node3D, tipo_golpe: String) -> bool:
	if estado == "ko" or vida <= 0.0:
		return false
	golpes_recibidos += 1
	vida -= cantidad
	golpeado.emit(self, cantidad)
	var punto := parte.global_position
	if parte.lampara:
		punto = (parte.lampara.get_node("Pantalla") as Node3D).global_position
	var dir := punto - desde.global_position if desde else Vector3.FORWARD
	dir.y = 0
	Efectos.impacto(pelea, punto, -dir.normalized() + Vector3(0, 0.3, 0), cantidad >= 15.0)
	Efectos.polvo(pelea, punto, 6)
	Sonido.efecto("golpe_objeto", 0.0, randf_range(0.7, 0.95))
	if randf() < 0.35:
		Sonido.efecto("chirrido", -10.0, randf_range(0.7, 1.2))
	jugador.camara.temblor(0.12)
	# Tiembla la puerta o la lámpara golpeada (las paredes, el polvo).
	if parte.tipo == "puerta":
		var mas_cerca: Dictionary = {}
		for p in puertas:
			if mas_cerca.is_empty() or (p.pie as Vector3).distance_to(parte.global_position) < (mas_cerca.pie as Vector3).distance_to(parte.global_position):
				mas_cerca = p
		if not mas_cerca.is_empty() and mas_cerca != _puerta:
			_temblor[mas_cerca.nodo] = 0.35
	if vida <= 0.0:
		vida = 0.0
		morir(dir.normalized(), tipo_golpe)
	return true


func _physics_process(delta: float) -> void:
	t_estado += delta
	if pelea == null or not is_instance_valid(pelea):
		return
	if not _montada:
		_montar()
	_temblar(delta)
	_lamparas_abajo(delta)
	if estado == "ko" or not en_combate or pelea.fase != "pelea":
		return
	if estado != "casa":
		cambiar("casa")  # nunca coge turno de golpe normal
	tiene_turno = false
	match _ataque_tipo:
		"":
			_siguiente -= delta
			if _siguiente <= 0.0:
				_elegir_ataque()
		"puerta":
			_proceso_puerta(delta)
		"lampara":
			_proceso_lampara(delta)


func _cada() -> float:
	var s := Numeros.f("casa", "segundos_entre_ataques")
	if vida < vida_max * 0.5:
		s *= Numeros.f("casa", "factor_media_vida")
	return s


func _elegir_ataque() -> void:
	var j := jugador
	var adelante := -j.global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	# Una puerta que el jugador tenga a la vista (para que vea cómo tiembla).
	var mejor: Dictionary = {}
	var mejor_ang := deg_to_rad(Numeros.f("casa", "cono_puerta"))
	for p in puertas:
		var hacia: Vector3 = (p.pie as Vector3) - j.global_position
		hacia.y = 0
		var ang := adelante.angle_to(hacia.normalized())
		if ang < mejor_ang and hacia.length() < Numeros.f("casa", "distancia_puerta"):
			mejor_ang = ang
			mejor = p
	if not mejor.is_empty() and (lamparas.is_empty() or randf() < Numeros.f("casa", "prob_puerta")):
		_empezar_puerta(mejor)
	elif not lamparas.is_empty():
		_empezar_lampara()
	else:
		_siguiente = 1.0


# --- Puertas ------------------------------------------------------------

func _empezar_puerta(p: Dictionary) -> void:
	portazos += 1
	_ataque_tipo = "puerta"
	_puerta = p
	_t = 0.0
	var nodo: Node3D = p.nodo
	nodo.set_meta("pos_base", nodo.global_position)
	nodo.set_meta("rot_base", nodo.global_rotation)
	_desde = nodo.global_position
	var j := jugador
	var lado := _lado_desde((p.pie as Vector3))
	var aviso := Numeros.f("casa", "segundos_aviso")
	var viaje := maxf(j.global_position.distance_to(p.pie) / Numeros.f("casa", "velocidad_puerta"), 0.12)
	ataque = Ataque.new(nodo, lado, pelea.reloj + aviso + viaje, Dificultad.dano_recibido(Numeros.f("casa", "dano")))
	ataque.especial = "puerta"
	ataque.pos_jugador_inicio = j.global_position
	ataque.set_meta("viaje", viaje)
	pelea.registrar_ataque(ataque)
	Sonido.efecto("chirrido", 0.0, 0.8)
	Sonido.efecto("aviso", -8.0, 0.7, 0.0)
	_tutorial()


func _proceso_puerta(delta: float) -> void:
	_t += delta
	var nodo: Node3D = _puerta.nodo
	var aviso := Numeros.f("casa", "segundos_aviso")
	if ataque == null:
		return
	var viaje: float = ataque.get_meta("viaje")
	if _t < aviso:
		# Tiembla en el marco: se abre y se cierra a golpes, cada vez más.
		var k := _t / aviso
		nodo.global_rotation = (nodo.get_meta("rot_base") as Vector3) + Vector3(0, sin(_t * 38.0) * (0.06 + 0.25 * k), 0)
		if int(_t * 8.0) != int((_t - delta) * 8.0):
			Sonido.efecto("golpe_objeto", -10.0, randf_range(0.5, 0.7))
		return
	# ¡Sale volando hacia el jugador!
	var tv := clampf((_t - aviso) / viaje, 0.0, 1.0)
	var objetivo := ataque.pos_jugador_inicio + Vector3(0, 0.2, 0)
	if ataque.resuelto != "esquivado":
		objetivo = objetivo.lerp(jugador.global_position, 0.4)
	nodo.global_position = _desde.lerp(objetivo, tv) + Vector3(0, sin(tv * PI) * 0.4, 0)
	nodo.global_rotation = (nodo.get_meta("rot_base") as Vector3) + Vector3(0, tv * 0.6, 0)
	if pelea.reloj >= ataque.t_impacto:
		_resolver_peligro("puerta")


# --- Lámparas -----------------------------------------------------------

func _empezar_lampara() -> void:
	lamparazos += 1
	_ataque_tipo = "lampara"
	_t = 0.0
	var j := jugador
	# La lámpara libre más cercana se pone encima del jugador.
	_lampara = null
	for l in lamparas:
		if _bajas.has(l):
			continue
		if _lampara == null or l.global_position.distance_to(j.global_position) < _lampara.global_position.distance_to(j.global_position):
			_lampara = l
	if _lampara == null:
		_ataque_tipo = ""
		_siguiente = 0.5
		return
	if not _lampara.has_meta("casa_base"):
		_lampara.set_meta("casa_base", _lampara.global_position)
	_desde = _lampara.global_position
	_punto = Vector3(j.global_position.x, pelea.centro.y, j.global_position.z)
	var lado := "izquierda" if randf() < 0.5 else "derecha"
	ataque = Ataque.new(_lampara, lado, pelea.reloj + Numeros.f("casa", "segundos_aviso"), Dificultad.dano_recibido(Numeros.f("casa", "dano")))
	ataque.especial = "lampara"
	ataque.pos_jugador_inicio = j.global_position
	pelea.registrar_ataque(ataque)
	_sombra.global_position = _punto + Vector3(0, 0.03, 0)
	_sombra.scale = Vector3.ONE * 0.3
	_sombra.visible = true
	Sonido.efecto("chirrido", -2.0, 1.3)
	Sonido.efecto("aviso", -8.0, 0.9, 0.0)
	_tutorial()


func _proceso_lampara(delta: float) -> void:
	_t += delta
	if ataque == null:
		return
	var aviso := Numeros.f("casa", "segundos_aviso")
	var largo_base: float = Numeros.f("casa", "cadena_lampara")
	var arriba := Vector3(_punto.x, _desde.y, _punto.z)
	var k := clampf(_t / (aviso * 0.45), 0.0, 1.0)
	_lampara.global_position = _desde.lerp(arriba, k * k * (3.0 - 2.0 * k))
	_sombra.global_position = _punto + Vector3(0, 0.03, 0)
	_sombra.scale = Vector3.ONE * lerpf(0.3, 1.0, clampf(_t / aviso, 0.0, 1.0))
	if _t < aviso:
		# Se balancea y la cadena chirría.
		var pant := _lampara.get_node("Pantalla") as Node3D
		pant.rotation.z = sin(_t * 18.0) * 0.25
		colgar(_lampara, largo_base + sin(_t * 9.0) * 0.08)
		return
	# Cae de golpe hasta la altura de la cabeza.
	var caida := clampf((_t - aviso) / 0.1, 0.0, 1.0)
	colgar(_lampara, lerpf(largo_base, _desde.y - pelea.centro.y - 1.0, caida))
	if pelea.reloj >= ataque.t_impacto:
		_resolver_peligro("lampara")


## Por qué lado llega algo que viene de «p» (para la tecla de esquiva).
func _lado_desde(p: Vector3) -> String:
	var j := jugador
	var hacia := p - j.global_position
	hacia.y = 0
	var derecha := j.global_basis.x
	return "derecha" if hacia.dot(derecha) > 0.0 else "izquierda"


func _resolver_peligro(cual: String) -> void:
	var a := ataque
	ataque = null
	pelea.quitar_ataque(a)
	var j := jugador
	var fuera := false
	if cual == "puerta":
		var mov := j.global_position - a.pos_jugador_inicio
		mov.y = 0
		fuera = mov.length() >= Numeros.f("esquiva", "distancia_para_esquivar_andando")
	else:
		var off := j.global_position - _punto
		off.y = 0
		fuera = off.length() > Numeros.f("casa", "radio_lampara") + 0.25
	if a.resuelto == "esquivado" or (a.resuelto == "" and fuera):
		esquivados += 1
		Sonido.efecto("zas", -2.0, 0.7)
	elif j.r.vida > 0.0:
		aciertos += 1
		j.recibir_golpe(a.dano, null, a.lado)
		j.camara.temblor(0.5)
		Sonido.efecto("golpe_fuerte", 0.0, 0.7)
		Efectos.impacto(pelea, j.global_position + Vector3(0, 1.4, 0), Vector3.UP, true)
	if cual == "puerta":
		_volver_puerta()
	else:
		Sonido.efecto("romper", -4.0, 1.3)
		Efectos.polvo(pelea, _punto + Vector3(0, 0.6, 0), 14)
		_sombra.visible = false
		_bajas[_lampara] = Numeros.f("casa", "segundos_lampara_abajo")
	_ataque_tipo = ""
	_siguiente = _cada()


func _volver_puerta() -> void:
	var nodo: Node3D = _puerta.nodo
	var base: Vector3 = nodo.get_meta("pos_base")
	var rot: Vector3 = nodo.get_meta("rot_base")
	Efectos.polvo(pelea, nodo.global_position, 10)
	Sonido.efecto("puerta", -2.0, 0.9)
	var tw := nodo.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(nodo, "global_position", base, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nodo, "global_rotation", rot, 0.45)
	tw.tween_callback(func() -> void: Sonido.efecto("puerta", 0.0, 1.1))
	_puerta = {}


## Las lámparas que cayeron se quedan abajo un rato (se les puede pegar) y
## vuelven a subir a su sitio.
func _lamparas_abajo(delta: float) -> void:
	for l: Node3D in _bajas.keys():
		_bajas[l] -= delta
		if _bajas[l] <= 0.0:
			_bajas.erase(l)
			var base: Vector3 = l.get_meta("casa_base", l.global_position)
			var desde := l.global_position
			var largo0: float = l.get_meta("largo", 3.2)
			var tw := l.create_tween()
			tw.tween_method(func(k: float) -> void:
				l.global_position = desde.lerp(base, k)
				colgar(l, lerpf(largo0, Numeros.f("casa", "cadena_lampara"), k))
				(l.get_node("Pantalla") as Node3D).rotation.z = 0.0, 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)


func _temblar(delta: float) -> void:
	for nodo: Node3D in _temblor.keys():
		_temblor[nodo] -= delta
		if not nodo.has_meta("rot_temblor"):
			nodo.set_meta("rot_temblor", nodo.rotation)
		var base: Vector3 = nodo.get_meta("rot_temblor")
		if _temblor[nodo] <= 0.0:
			nodo.rotation = base
			nodo.remove_meta("rot_temblor")
			_temblor.erase(nodo)
		else:
			nodo.rotation = base + Vector3(0, sin(_temblor[nodo] * 60.0) * 0.08, 0)


## Pruebas (F7): un ataque ya, una vez puerta y otra lámpara.
var _prueba_puerta := true


func provocar(cosa: String) -> void:
	if cosa != "casa" or _ataque_tipo != "" or estado == "ko":
		return
	_prueba_puerta = not _prueba_puerta
	if not _prueba_puerta and not puertas.is_empty():
		var mejor: Dictionary = puertas[0]
		for p in puertas:
			if (p.pie as Vector3).distance_to(jugador.global_position) < (mejor.pie as Vector3).distance_to(jugador.global_position):
				mejor = p
		_empezar_puerta(mejor)
	else:
		_empezar_lampara()


func _tutorial() -> void:
	if pelea.hud and not Partida.d.tutoriales.has("casa"):
		Partida.d.tutoriales["casa"] = true
		pelea.hud.mostrar_tutorial(tr("TUTORIAL_CASA"), 6.0)


func cancelar_ataque() -> void:
	if ataque and pelea and is_instance_valid(pelea):
		pelea.quitar_ataque(ataque)
	ataque = null
	if _ataque_tipo == "puerta" and not _puerta.is_empty():
		_volver_puerta()
	if _sombra:
		_sombra.visible = false
	_ataque_tipo = ""


## Vencida: todas las puertas se abren de golpe, las lámparas caen al suelo y
## la casa se queda quieta (y en silencio).
func morir(_dir: Vector3, tipo_golpe: String) -> void:
	cancelar_ataque()
	pelea.devolver_turno(self)
	cambiar("ko")
	Sonido.efecto("romper", 2.0, 0.6)
	Sonido.efecto("ko", 0.0, 0.7)
	jugador.camara.temblor(0.8)
	for p in puertas:
		var nodo: Node3D = p.nodo
		nodo.create_tween().tween_property(nodo, "rotation:y", nodo.rotation.y - 1.5, 0.35).set_trans(Tween.TRANS_BACK)
	for l in lamparas:
		var largo0: float = l.get_meta("largo", 3.2)
		var hasta: float = l.global_position.y - pelea.centro.y - 0.7
		l.create_tween().tween_method(func(k: float) -> void: colgar(l, lerpf(largo0, hasta, k)), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Efectos.polvo(pelea, Vector3(l.global_position.x, pelea.centro.y + 0.4, l.global_position.z), 12)
	for p in partes:
		p.remove_from_group("golpeable")
	if pelea.hud:
		pelea.hud.mostrar_mensaje(tr("CASA_VENCIDA"), 2.5)
	vencido.emit(self)
	_al_morir(tipo_golpe)


func _exit_tree() -> void:
	for p in partes:
		if is_instance_valid(p):
			p.queue_free()
	if _sombra and is_instance_valid(_sombra):
		_sombra.queue_free()
