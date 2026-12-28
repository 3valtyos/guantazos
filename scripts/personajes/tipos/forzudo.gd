class_name EnemigoForzudo
extends EnemigoCamarero
## El Fantasma Forzudo ([DOC] Fantasma: «por definir»; propuesta del
## documento: forzudo de circo que lanza pesas). Lleva una pesa en la mano:
## a veces la lanza desde lejos (se esquiva como los vasos) y si no, pega
## con ella. Daño 14 en los dos casos. Números en [forzudo].

var pesas_lanzadas := 0  ## estadísticas (pruebas)
var _pesa_mano: MeshInstance3D
var _lanza := false


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "forzudo"
	_pesa_mano = cuerpo.sostener(ModelosObjetos.fantasma("pesa"), "d", Vector3(0, -0.12, 0), Vector3(0, 90, 0))


func _pose_guardia() -> Dictionary:
	return Poses.guardia()


func _acercarse(delta: float, dist: float) -> void:
	if not tiene_turno:
		cambiar("rondar")
		return
	if t_estado <= delta:
		_lanza = randf() < Numeros.f("forzudo", "prob_lanzar")
	if _lanza and _pesa_mano.visible:
		super(delta, dist)
	else:
		_acercarse_cuerpo(delta, dist)


func _lado_lanzar() -> String:
	return "derecha" if randf() < 0.5 else "izquierda"


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	# Levanta la pesa por encima de la cabeza.
	return Poses.mazazo(true)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	return Poses.mazazo(false)


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque and especial == "vaso":
		ataque.dano = Dificultad.dano_recibido(Numeros.f("forzudo", "dano"))


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "vaso" and not ataque.amago:
		pesas_lanzadas += 1
		_pesa_mano.visible = false
		_lanza = false
		# Saca otra pesa al rato.
		get_tree().create_timer(Numeros.f("forzudo", "segundos_otra_pesa"), false).timeout.connect(func() -> void:
			if is_instance_valid(self) and _pesa_mano:
				_pesa_mano.visible = true)


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.fantasma("pesa")


func _punto_vuelo(desde: Vector3, objetivo: Vector3, t: float) -> Vector3:
	var p := desde.lerp(objetivo, t)
	p.y += sin(t * PI) * 1.2  # la pesa va por lo alto, en parábola
	return p


func _al_llegar_proyectil(v: Node3D) -> void:
	Sonido.efecto("caida", -2.0, 0.8)
	Efectos.polvo(v.get_parent(), Vector3(v.global_position.x, 0.1, v.global_position.z), 12)
	Efectos.lanzar_objeto(v.get_parent(), ModelosObjetos.fantasma("pesa"), v.global_position, Vector3(randf_range(-1, 1), 1.5, randf_range(-1, 1)), 1.5)


func _al_acertar(a: Ataque) -> void:
	jugador.camara.temblor(0.35)


func _al_morir(_t: String) -> void:
	if _pesa_mano and _pesa_mano.visible:
		_pesa_mano.visible = false
		Efectos.lanzar_objeto(get_parent(), ModelosObjetos.fantasma("pesa"), _pesa_mano.global_position, Vector3(0, 3, 0))
