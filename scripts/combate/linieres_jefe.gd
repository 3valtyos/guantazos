class_name LinieresJefe
extends Node3D
## Los dos linieres del jefe del Futbolero ([DOC] capítulo 4 provisional):
## uno a cada lado del campo (este y oeste del corro), corren por su banda
## para ponerse a la altura del jugador. Cada 8 a 12 s uno de ellos levanta
## el banderín, como en un fuera de juego: en el suelo se marca la línea
## durante 1,5 s y después sale el rayo láser por esa línea. Quien esté en la
## línea recibe 20 de daño. Se esquiva saliendo de la línea o agachándose (S),
## y nunca disparan los dos a la vez. No se les puede pegar: son figuras, no
## enemigos de la pelea.

var pelea: Pelea
var linieres: Array[Cuerpo] = []
var activo := true
var disparos := 0
var esquivados := 0
var aciertos := 0
var a_la_vez := 0  ## comprobación: veces que dos linieres han disparado juntos (debe ser 0)

var _siguiente := 0.0
var _turno := 0  ## quién dispara la próxima vez
var _quien := -1  ## quién está disparando ahora (-1: nadie)
var _estado := "esperando"  ## esperando, aviso, rayo
var _t := 0.0
var _z_linea := 0.0
var ataque: Ataque = null
var _linea: MeshInstance3D
var _rayo: MeshInstance3D
var _mat_linea: StandardMaterial3D


func montar(p: Pelea) -> void:
	pelea = p
	for k in 2:
		var c := Cuerpo.new()
		add_child(c)
		c.construir(Aspectos.de("linier"))
		c.sostener(ModelosObjetos.futbol("banderin"), "d", Vector3(0, -0.1, -0.05), Vector3(-90, 0, 0), 1.0)
		var x := _x_banda(k)
		c.global_position = Vector3(x, p.centro.y, p.centro.z)
		c.rotation.y = PI * 0.5 if k == 0 else -PI * 0.5  # miran al centro
		c.pose(Poses.reposo(), 0.0)
		linieres.append(c)
	_mat_linea = StandardMaterial3D.new()
	_mat_linea.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_linea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_linea.albedo_color = Color(1, 0.1, 0.1, 0.5)
	_linea = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(pelea.radio * 2.0, 0.02, Numeros.f("linieres", "ancho_linea"))
	_linea.mesh = bm
	_linea.material_override = _mat_linea
	_linea.visible = false
	add_child(_linea)
	_rayo = MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(pelea.radio * 2.0, 0.14, 0.14)
	_rayo.mesh = rm
	var mr := StandardMaterial3D.new()
	mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mr.albedo_color = Color(1.0, 0.35, 0.3)
	mr.emission_enabled = true
	mr.emission = Color(1.0, 0.2, 0.15)
	mr.emission_energy_multiplier = 3.0
	_rayo.material_override = mr
	_rayo.visible = false
	add_child(_rayo)
	_siguiente = Numeros.f("linieres", "primera_tras")


func _x_banda(k: int) -> float:
	return pelea.centro.x + (pelea.radio - 0.6) * (-1.0 if k == 0 else 1.0)


func _physics_process(delta: float) -> void:
	if pelea == null or not is_instance_valid(pelea):
		return
	if pelea.fase == "fin":
		_cancelar()
		return
	if pelea.fase != "pelea":
		return
	var j := pelea.jugador
	# Corren por su banda a la altura del jugador (el que avisa se queda quieto).
	for k in linieres.size():
		var c := linieres[k]
		if k == _quien:
			c.velocidad_andar = 0.0
			continue
		var objetivo_z := clampf(j.global_position.z, pelea.centro.z - pelea.radio * 0.8, pelea.centro.z + pelea.radio * 0.8)
		var dz := objetivo_z - c.global_position.z
		var paso := clampf(dz, -Numeros.f("linieres", "velocidad") * delta, Numeros.f("linieres", "velocidad") * delta)
		c.global_position.z += paso
		c.global_position.x = _x_banda(k)
		c.velocidad_andar = absf(paso) / maxf(delta, 0.001)
	_t += delta
	match _estado:
		"esperando":
			if activo and pelea.jefe and is_instance_valid(pelea.jefe) and pelea.jefe.vida > 0.0:
				_siguiente -= delta
				if _siguiente <= 0.0:
					_levantar_banderin()
		"aviso":
			# La línea parpadea cada vez más deprisa hasta que sale el rayo.
			var u := clampf(_t / Numeros.f("linieres", "aviso"), 0.0, 1.0)
			_mat_linea.albedo_color.a = 0.25 + 0.45 * absf(sin(_t * (6.0 + u * 18.0)))
			if ataque and pelea.reloj >= ataque.t_impacto:
				_disparar()
		"rayo":
			if _t >= Numeros.f("linieres", "segundos_rayo"):
				_rayo.visible = false
				_linea.visible = false
				linieres[_quien].pose(Poses.reposo(), 0.3)
				_quien = -1
				_estado = "esperando"
				_siguiente = randf_range(Numeros.f("linieres", "entre_min"), Numeros.f("linieres", "entre_max"))


## Fuera de juego: sube el banderín y se marca la línea a la altura del jugador.
func _levantar_banderin() -> void:
	if _quien != -1:
		a_la_vez += 1
		return
	var j := pelea.jugador
	_quien = _turno
	_turno = 1 - _turno
	var c := linieres[_quien]
	_z_linea = c.global_position.z
	_estado = "aviso"
	_t = 0.0
	c.pose(Poses.mezclar(Poses.reposo(), {"hombro_d": Vector3(170, 0, 15), "codo_d": Vector3(0, 0, 0), "cabeza": Vector3(4, 0, 0)}), 0.15, Tween.TRANS_BACK, Tween.EASE_OUT)
	c.aplastar(-2.0)
	_linea.global_position = Vector3(pelea.centro.x, pelea.centro.y + 0.03, _z_linea)
	_linea.visible = true
	ataque = Ataque.new(c, "alto", pelea.reloj + Numeros.f("linieres", "aviso"), Dificultad.dano_recibido(Numeros.f("linieres", "dano")))
	ataque.especial = "laser"
	ataque.pos_jugador_inicio = j.global_position
	pelea.registrar_ataque(ataque)
	Sonido.efecto("aviso", -4.0, 1.4)  # [SUSTITUTO] silbido: no hay sonido de silbato todavía
	if pelea.hud:
		pelea.hud.bocadillos.decir(c, tr("LINIER_FUERA_DE_JUEGO"), 1.3)
		if not Partida.d.tutoriales.has("linieres"):
			Partida.d.tutoriales["linieres"] = true
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_LINIERES") % "S", 6.0)


func _disparar() -> void:
	disparos += 1
	_estado = "rayo"
	_t = 0.0
	var a := ataque
	ataque = null
	pelea.quitar_ataque(a)
	_rayo.global_position = Vector3(pelea.centro.x, pelea.centro.y + Numeros.f("linieres", "altura_rayo"), _z_linea)
	_rayo.visible = true
	Sonido.efecto("zas", 2.0, 0.4)
	var j := pelea.jugador
	var en_linea := absf(j.global_position.z - _z_linea) < Numeros.f("linieres", "ancho_linea") * 0.5 + 0.25
	var esquivado := a.resuelto == "esquivado" or not en_linea or (a.resuelto == "" and j.agachado())
	if esquivado:
		esquivados += 1
		return
	if j.r.vida > 0.0:
		aciertos += 1
		j.recibir_golpe(a.dano, null, "alto")
		j.camara.temblor(0.45)
		Efectos.impacto(j.get_parent(), j.global_position + Vector3(0, 1.4, 0), Vector3.UP, true)


func _cancelar() -> void:
	if ataque and pelea and is_instance_valid(pelea):
		pelea.quitar_ataque(ataque)
	ataque = null
	if _linea:
		_linea.visible = false
	if _rayo:
		_rayo.visible = false


## Pruebas (F7): el siguiente linier levanta el banderín ya.
func provocar(cosa: String) -> void:
	if cosa == "laser" and _estado == "esperando":
		_levantar_banderin()
