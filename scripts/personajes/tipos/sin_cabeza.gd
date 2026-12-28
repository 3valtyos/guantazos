class_name EnemigoSinCabeza
extends EnemigoCamarero
## El Sin Cabeza ([DOC] Fantasma): caballero antiguo que lleva la cabeza en
## la mano y la lanza. La cabeza vuela hacia el jugador (se esquiva como los
## vasos del Camarero) y luego vuelve rodando a su mano. Cuando no lanza,
## pega con la otra mano. Números en [sin_cabeza].

var cabezas_lanzadas := 0  ## estadísticas (pruebas)
var _cabeza_mano: MeshInstance3D
var _malla_cabeza: Mesh
var _lanza := false


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "sin_cabeza"
	# Sin cabeza sobre los hombros: va en la mano izquierda, a la altura del pecho.
	for c in cuerpo.j.cabeza.get_children():
		if c is MeshInstance3D and c in cuerpo.mallas:
			_malla_cabeza = (c as MeshInstance3D).mesh
			c.visible = false
	# La cabeza no cuelga de la mano (giraría con cada pose): la sigue cada
	# fotograma, siempre derecha y mirando al frente.
	_cabeza_mano = Materiales.malla_con(_malla_cabeza, cuerpo.mat)
	_cabeza_mano.scale = Vector3.ONE * float(aspecto_escala())
	cuerpo.add_child(_cabeza_mano)
	_cabeza_mano.top_level = true


func aspecto_escala() -> float:
	return float(cuerpo.aspecto.get("escala", 1.0))


func _process(_delta: float) -> void:
	if _cabeza_mano and _cabeza_mano.visible:
		var m: Node3D = cuerpo.j.mano_i
		_cabeza_mano.global_position = m.global_position + Vector3(0, -0.05, 0)
		_cabeza_mano.global_rotation = Vector3(0, global_rotation.y, 0)


func _pose_guardia() -> Dictionary:
	# La cabeza bien a la vista, delante de la tripa; el puño derecho en guardia.
	return Poses.mezclar(Poses.guardia(), {"hombro_i": Vector3(35, 0, 10), "codo_i": Vector3(65, 0, 0), "mano_i": Vector3(0, 0, 0)})


func _acercarse(delta: float, dist: float) -> void:
	if not tiene_turno:
		cambiar("rondar")
		return
	if t_estado <= delta:
		# Al empezar a acercarse decide si esta vez lanza la cabeza.
		_lanza = randf() < Numeros.f("sin_cabeza", "prob_lanzar")
	if _lanza and _cabeza_mano.visible:
		super(delta, dist)
	else:
		_acercarse_cuerpo(delta, dist)


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.mezclar(Poses.aviso(lado), {"hombro_i": Vector3(70, 0, 8), "codo_i": Vector3(70, 0, 0)}) if lado != "izquierda" else Poses.aviso("derecha")
	# Echa la cabeza hacia atrás con la mano izquierda, como una bola de bolos.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(8, 24, 0), "hombro_i": Vector3(-50, 0, -30), "codo_i": Vector3(20, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado if lado != "izquierda" else "derecha")
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-8, -20, 0), "hombro_i": Vector3(110, 0, -10), "codo_i": Vector3(10, 0, 0)})


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque and especial == "vaso":
		ataque.dano = Dificultad.dano_recibido(Numeros.f("sin_cabeza", "dano_cabeza"))


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "vaso" and not ataque.amago:
		cabezas_lanzadas += 1
		_cabeza_mano.visible = false
		_lanza = false


func _malla_proyectil() -> Mesh:
	return _malla_cabeza


func _al_llegar_proyectil(v: Node3D) -> void:
	Sonido.efecto("golpe_objeto", -6.0, 0.8)
	# La cabeza vuelve rodando hasta su mano.
	var vuelta := Materiales.malla_con(_malla_cabeza, cuerpo.mat)
	v.get_parent().add_child(vuelta)
	vuelta.global_position = Vector3(v.global_position.x, 0.25, v.global_position.z)
	var tw := vuelta.create_tween()
	var seg := Numeros.f("sin_cabeza", "segundos_vuelta")
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(self) or estado == "ko":
			return
		var hasta: Vector3 = cuerpo.j.mano_i.global_position
		var desde := Vector3(vuelta.global_position.x, 0.25, vuelta.global_position.z)
		vuelta.global_position = desde.lerp(hasta, t * t)
		vuelta.rotation.x = -t * 14.0
		, 0.0, 1.0, seg)
	tw.tween_callback(func() -> void:
		vuelta.queue_free()
		if is_instance_valid(self) and _cabeza_mano:
			_cabeza_mano.visible = true)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "vaso":
		jugador.camara.temblor(0.2)


func _al_morir(_t: String) -> void:
	if _cabeza_mano and _cabeza_mano.visible:
		_cabeza_mano.visible = false
		Efectos.lanzar_objeto(get_parent(), _malla_cabeza, _cabeza_mano.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)))
