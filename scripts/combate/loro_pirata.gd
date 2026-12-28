class_name LoroPirata
extends Node3D
## El loro del pirata ([DOC] capítulo 3 provisional). Va en su hombro y, de vez
## en cuando (cada 12 a 18 s), echa a volar y ataca de frente o de lado con
## 1 s de aviso (daño 12). Se esquiva agachándose (S), como la bola de Obras.
## Si viene de lado, el jugador se gira solo, con el mismo giro que el empujón.
## De frente también se le puede tumbar: cae con 2 puñetazos y vuelve a los
## 20 s. Números en numeros.cfg, sección [loro].

var pirata: EnemigoPirata
var cuerpo_m: MeshInstance3D
var alas: Array[MeshInstance3D] = []
var estado := "hombro"  ## hombro, despegar, aviso, picado, volver, caido, fuera
var golpes := 0
var vida := 2.0
var vida_max := 2.0
var radio_golpe := 0.2
var ataque: Ataque
## Estadísticas (pruebas)
var ataques := 0
var de_lado := 0
var esquivados := 0
var aciertos := 0
var tumbado := 0

var _t := 0.0
var _siguiente := 0.0
var _desde := Vector3.ZERO
var _punto := Vector3.ZERO
var _vel_y := 0.0


func montar(p: EnemigoPirata) -> void:
	pirata = p
	top_level = true
	cuerpo_m = Materiales.malla_con(ModelosObjetos.playa("loro"), p.cuerpo.mat)
	add_child(cuerpo_m)
	for s in [1.0, -1.0]:
		var piv := Node3D.new()
		piv.position = Vector3(0.06 * s, 0.12, 0.0)
		add_child(piv)
		var a := Materiales.malla_con(ModelosObjetos.playa("ala_loro"), p.cuerpo.mat)
		a.scale = Vector3(s, 1, 1)
		piv.add_child(a)
		alas.append(a)
	_siguiente = Numeros.f("loro", "primera_tras")


func _hombro() -> Vector3:
	return (pirata.cuerpo.j.hombro_d as Node3D).global_position + Vector3(0, 0.16, 0)


func se_puede_golpear() -> bool:
	return estado == "aviso"


func _physics_process(delta: float) -> void:
	if pirata == null or not is_instance_valid(pirata):
		return
	var pelea := pirata.pelea
	var j := pirata.jugador
	_t += delta
	match estado:
		"hombro":
			global_position = _hombro()
			global_rotation = Vector3(0, pirata.global_rotation.y, 0)
			_aletear(0.0)
			if pelea and pelea.fase == "pelea" and pirata.en_combate and pirata.estado not in ["ko", "tirando"] and j:
				_siguiente -= delta
				if _siguiente <= 0.0:
					_despegar()
		"despegar":
			var k := clampf(_t / Numeros.f("loro", "segundos_vuelo"), 0.0, 1.0)
			global_position = _desde.lerp(_punto, k) + Vector3(0, sin(k * PI) * 1.2, 0)
			_mirar(j.global_position + Vector3(0, 1.5, 0))
			_aletear(1.0)
			if k >= 1.0:
				_avisar()
		"aviso":
			global_position = _punto + Vector3(0, sin(_t * 9.0) * 0.06, 0)
			_mirar(j.global_position + Vector3(0, 1.5, 0))
			_aletear(1.0)
			if ataque and pelea.reloj >= ataque.t_impacto - Numeros.f("loro", "segundos_picado"):
				estado = "picado"
				_t = 0.0
				_desde = global_position
		"picado":
			var cara := j.global_position + Vector3(0, 1.5, 0)
			var fin := cara + (_desde - cara).normalized() * 0.45
			if ataque and (ataque.resuelto == "esquivado" or j.agachado()):
				fin = cara + Vector3(0, 0.5, 0) - (_desde - cara).normalized() * 1.0
			var k := clampf(_t / Numeros.f("loro", "segundos_picado"), 0.0, 1.0)
			global_position = _desde.lerp(fin, k * k)
			_aletear(0.4)
			if ataque and pelea.reloj >= ataque.t_impacto:
				_resolver()
		"volver":
			var k := clampf(_t / Numeros.f("loro", "segundos_vuelo"), 0.0, 1.0)
			global_position = _desde.lerp(_hombro(), k) + Vector3(0, sin(k * PI) * 1.5, 0)
			_mirar(_hombro())
			_aletear(1.0)
			if k >= 1.0:
				estado = "hombro"
				_siguiente = randf_range(Numeros.f("loro", "entre_min"), Numeros.f("loro", "entre_max"))
		"caido":
			if global_position.y > 0.05 or _vel_y > 0.0:
				_vel_y -= 18.0 * delta
				global_position.y = maxf(global_position.y + _vel_y * delta, 0.05)
				if global_position.y <= 0.05:
					_vel_y = 0.0
					Efectos.arena(get_parent(), global_position, Vector3.UP, 8)
			_aletear(0.0)
			if _t >= Numeros.f("loro", "vuelve_tras"):
				_t = 0.0
				_desde = global_position
				golpes = 0
				vida = vida_max
				rotation.z = 0.0
				estado = "volver"
				Sonido.efecto("loro", -4.0)
		"fuera":
			global_position += Vector3(0, 3.0, -2.0) * delta
			_aletear(1.0)
			if _t > 3.0:
				queue_free()


func _aletear(fuerza: float) -> void:
	var a := sin(_t * 28.0) * 55.0 * fuerza + (10.0 if fuerza > 0.0 else -70.0)
	for k in alas.size():
		(alas[k].get_parent() as Node3D).rotation_degrees.z = a * (1.0 if k == 0 else -1.0)


func _mirar(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() > 0.01:
		# En vuelo va inclinado hacia delante, no de pie como en el hombro.
		rotation = Vector3(deg_to_rad(-40.0), atan2(-d.x, -d.z), 0)


## Elige: de frente o de lado (entonces el jugador se gira solo).
func _despegar() -> void:
	var j := pirata.jugador
	var adelante := -j.global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	var dir := adelante
	var lado := randf() < Numeros.f("loro", "prob_de_lado")
	if has_meta("forzar_lado"):  # pruebas
		lado = get_meta("forzar_lado") == "lado"
	if lado:
		dir = j.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
		de_lado += 1
	_punto = j.global_position + Vector3(0, 1.6, 0) + dir * Numeros.f("loro", "distancia_aviso")
	_desde = global_position
	estado = "despegar"
	_t = 0.0
	set_meta("de_lado", lado)
	Sonido.efecto("loro", -2.0)


func _avisar() -> void:
	var pelea := pirata.pelea
	var j := pirata.jugador
	estado = "aviso"
	_t = 0.0
	ataques += 1
	golpes = 0
	add_to_group("golpeable")
	add_to_group("objetivo_pelea")
	ataque = Ataque.new(self, "alto", pelea.reloj + Numeros.f("loro", "aviso"), Dificultad.dano_recibido(Numeros.f("loro", "dano")))
	ataque.especial = "loro"
	ataque.pos_jugador_inicio = j.global_position
	pelea.registrar_ataque(ataque)
	Sonido.efecto("loro", 0.0, 1.1)
	if bool(get_meta("de_lado", false)):
		j.girar_hacia(_punto)
	if pelea.hud and not Partida.d.tutoriales.has("loro"):
		Partida.d.tutoriales["loro"] = true
		pelea.hud.mostrar_tutorial(tr("TUTORIAL_LORO"), 5.0)


func _resolver() -> void:
	var pelea := pirata.pelea
	var j := pirata.jugador
	var a := ataque
	_quitar_ataque()
	var esquivado := a.resuelto == "esquivado" or (a.resuelto == "" and j.agachado())
	if esquivado:
		esquivados += 1
		Sonido.efecto("zas", -2.0, 1.4)
	elif j.r.vida > 0.0:
		aciertos += 1
		j.recibir_golpe(a.dano, null, "alto")
		j.camara.temblor(0.4)
		Sonido.efecto("loro", 2.0, 1.3)
	_volver()
	pelea = pelea


func _volver() -> void:
	estado = "volver"
	_t = 0.0
	_desde = global_position


func _quitar_ataque() -> void:
	remove_from_group("golpeable")
	remove_from_group("objetivo_pelea")
	if ataque and pirata and pirata.pelea:
		pirata.pelea.quitar_ataque(ataque)
	ataque = null


## De frente, a puñetazos: con 2 cae.
func recibir_golpe(_cantidad: float, desde: Node3D, _tipo: String = "normal") -> bool:
	if not se_puede_golpear():
		return false
	golpes += 1
	vida = vida_max - golpes
	Sonido.efecto("loro", 0.0, 1.6)
	Efectos._rafaga(get_parent(), global_position + Vector3(0, 0.15, 0), 10, Efectos._grad(Color(0.2, 0.75, 0.3), Color(0.9, 0.2, 0.15)), 2.0, 0.04, 0.8, -3.0, Vector3.UP, 90.0)
	var atras := global_position - desde.global_position
	atras.y = 0
	global_position += atras.normalized() * 0.25
	_punto = global_position
	if golpes >= Numeros.i("loro", "punetazos_para_caer"):
		_caer()
	return true


func _caer() -> void:
	tumbado += 1
	_quitar_ataque()
	estado = "caido"
	_t = 0.0
	_vel_y = 1.5
	rotation.z = deg_to_rad(90)
	Sonido.efecto("caida", -6.0, 1.8)


## El pirata cae: el loro se va volando.
func irse() -> void:
	_quitar_ataque()
	estado = "fuera"
	_t = 0.0


func provocar(cosa: String) -> void:
	if cosa == "loro" and estado == "hombro":
		_siguiente = 0.0


func _exit_tree() -> void:
	_quitar_ataque()
