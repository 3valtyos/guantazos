class_name EnemigoCamarero
extends Enemigo
## El Camarero Harto: está sobrio, se cubre con la bandeja y lanza vasos
## desde lejos. Enseña a esquivar a distancia. De frente, la bandeja para
## casi todo: hay que pillarlo de lado o tras esquivarle un vaso.

var bandeja: MeshInstance3D
var _vaso_vuelo: MeshInstance3D
## Los tipos que heredan de este (lanzan cosas desde lejos) cambian estas tres
## cosas; el camarero usa su bandeja, sus vasos y la sección [camarero].
var usa_bandeja := true
var seccion_lanzar := "camarero"


func _al_crear() -> void:
	# La bandeja va en vertical delante del pecho, cogida con las dos manos
	# por los lados, como un escudo. Va unida al torso para que no baile.
	bandeja = Materiales.malla_con(ModelosObjetos.bandeja(), cuerpo.mat)
	bandeja.position = Vector3(0, 0.40, -0.36)
	bandeja.rotation_degrees = Vector3(90, 0, 0)
	bandeja.scale = Vector3.ONE * Numeros.f("camarero", "tamano_bandeja")
	cuerpo.j.torso.add_child(bandeja)


func _pose_guardia() -> Dictionary:
	return Poses.con_bandeja()


func _acercarse(delta: float, dist: float) -> void:
	if not tiene_turno:
		cambiar("rondar")
		return
	if detras_del_jugador():
		super(delta, dist)
		return
	var lanzar := Numeros.f(seccion_lanzar, "distancia_lanzar")
	if dist < lanzar - 1.2:
		var atras := global_position - jugador.global_position
		atras.y = 0
		_ir_hacia(global_position + atras.normalized() * 2.0, Numeros.f("enemigos", "velocidad"), delta)
		return
	if dist > lanzar + 1.0:
		_ir_hacia(jugador.global_position, Numeros.f("enemigos", "velocidad"), delta)
		return
	_frenar(delta)
	combo_restante = 0
	_preparar_golpe(_lado_lanzar(), "vaso")
	if ataque:
		var viaje := dist / Numeros.f(seccion_lanzar, "velocidad_vaso")
		ataque.t_impacto += viaje


## Por dónde llega lo que lanza (los que heredan lo cambian: la bola de
## petanca rueda por el suelo y llega de lado).
func _lado_lanzar() -> String:
	return "derecha" if randf() < 0.6 else "alto"


## Dónde va lo lanzado en el instante t (0..1) de su vuelo.
func _punto_vuelo(desde: Vector3, objetivo: Vector3, t: float) -> Vector3:
	var p := desde.lerp(objetivo, t)
	p.y += sin(t * PI) * 0.5
	return p


## Altura a la que apunta lo lanzado.
func _altura_objetivo(a: Ataque) -> float:
	return 1.4 if a.lado == "alto" else 1.1


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return super(lado, especial)
	# Suelta la mano derecha para coger un vaso; la izquierda sigue en la bandeja.
	return Poses.mezclar(Poses.con_bandeja(), {"torso": Vector3(6, -20, 0), "hombro_d": Vector3(160, 0, 26), "codo_d": Vector3(90, 0, 0), "mano_d": Vector3(0, 0, 0), "cabeza": Vector3(-4, 20, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return super(lado, especial)
	var b := Poses.con_bandeja()
	return Poses.mezclar(Poses.lanzar(), {"torso": Vector3(-8, 18, 0), "hombro_i": b.hombro_i, "codo_i": b.codo_i, "mano_i": b.mano_i})


func _lanzar_golpe() -> void:
	super()
	if ataque == null or ataque.especial != "vaso":
		return
	_vaso_vuelo = Materiales.malla_con(_malla_proyectil(), cuerpo.mat)
	get_parent().add_child(_vaso_vuelo)
	var desde: Vector3 = cuerpo.j.mano_d.global_position
	_vaso_vuelo.global_position = desde
	var a := ataque
	var duracion := maxf(a.t_impacto - pelea.reloj, 0.05)
	var t0 := pelea.reloj
	var v := _vaso_vuelo
	var tw := v.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(jugador):
			return
		var alto := _altura_objetivo(a)
		var objetivo := a.pos_jugador_inicio + Vector3(0, alto, 0)
		if a.resuelto != "esquivado":
			objetivo = objetivo.lerp(jugador.global_position + Vector3(0, 1.3 if alto > 1.0 else alto, 0), 0.4)
		v.global_position = _punto_vuelo(desde, objetivo, t)
		v.rotation = Vector3(t * 12.0, t * 7.0, 0)
		, 0.0, 1.0, duracion)
	tw.tween_callback(func() -> void:
		_al_llegar_proyectil(v)
		v.queue_free())
	t0 = t0


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.vaso()


func _al_llegar_proyectil(v: Node3D) -> void:
	Efectos.cristales(v.get_parent(), v.global_position)
	Sonido.efecto("cristal_roto", -6.0)


func golpe_acierta(a: Ataque) -> bool:
	if a.especial != "vaso":
		return super(a)
	if a.resuelto != "":
		return a.resuelto == "fallado"
	if detras_del_jugador():
		return false
	if a.lado == "alto" and jugador.agachado():
		return false
	var mov := jugador.global_position - a.pos_jugador_inicio
	mov.y = 0
	return mov.length() < Numeros.f("esquiva", "distancia_para_esquivar_andando")


func _defensa(cantidad: float, desde: Node3D, tipo_golpe: String) -> float:
	if not usa_bandeja:
		return cantidad
	if estado in ["aturdido", "golpe"] or tipo_golpe.begins_with("tecnica_"):
		return cantidad
	var hacia := desde.global_position - global_position
	hacia.y = 0
	var adelante := -global_basis.z
	if rad_to_deg(adelante.angle_to(hacia.normalized())) < 55.0:
		Sonido.efecto("bandeja", -2.0)
		cuerpo.aplastar(1.0)
		return cantidad * (1.0 - Numeros.f("camarero", "reduccion_dano_bandeja"))
	return cantidad


func _al_morir(_t: String) -> void:
	if bandeja:
		Efectos.lanzar_objeto(get_parent(), ModelosObjetos.bandeja(), bandeja.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)))
		bandeja.visible = false
