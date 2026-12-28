class_name EnemigoChampan
extends EnemigoCamarero
## La del Champán ([DOC] Cayetano, propuesta): vestido de fiesta y botella
## enorme. Agita la botella y dispara el corcho desde lejos (daño 10). Se
## esquiva como los vasos del Camarero. Números en [champan].

var botella: MeshInstance3D
var corchos := 0  ## estadísticas (pruebas)


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "champan"
	botella = cuerpo.sostener(ModelosObjetos.cayetano("botella"), "d", Vector3(0, -0.12, -0.02), Vector3(-20, 0, 0), 1.0)


func _pose_guardia() -> Dictionary:
	return Poses.mezclar(Poses.guardia(), {"hombro_d": Vector3(30, 0, -10), "codo_d": Vector3(70, 0, 0)})


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	# Agita la botella con las dos manos.
	return Poses.mezclar(Poses.guardia(), {"hombro_d": Vector3(80, 0, -20), "codo_d": Vector3(60, 0, 0),
		"hombro_i": Vector3(70, 0, 20), "codo_i": Vector3(70, 0, 0), "torso": Vector3(4, -10, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	# Apunta con el cuello de la botella al jugador.
	return Poses.mezclar(Poses.guardia(), {"hombro_d": Vector3(95, 0, -10), "codo_d": Vector3(10, 0, 0), "mano_d": Vector3(-70, 0, 0), "torso": Vector3(-6, 15, 0)})


func _proceso_tipo(_delta: float, _dist: float) -> bool:
	# Mientras avisa, la botella tiembla de tanto agitarla.
	if estado == "aviso" and ataque and ataque.especial == "vaso" and botella:
		botella.rotation_degrees.z = sin(t_estado * 40.0) * 18.0
	elif botella:
		botella.rotation_degrees.z = 0.0
	return false


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque and especial == "vaso":
		ataque.dano = Dificultad.dano_recibido(Numeros.f("champan", "dano_corcho"))


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "vaso":
		corchos += 1
		Sonido.efecto("botella_saca", 0.0, 1.5)
		Efectos.agua(get_parent(), cuerpo.j.mano_d.global_position + Vector3(0, 0.3, 0), -global_basis.z, 12)


func _punto_vuelo(desde: Vector3, objetivo: Vector3, t: float) -> Vector3:
	# Sale disparado casi recto.
	var p := desde.lerp(objetivo, t)
	p.y += sin(t * PI) * 0.15
	return p


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.cayetano("corcho")


func _al_llegar_proyectil(_v: Node3D) -> void:
	Sonido.efecto("golpe_objeto", -8.0, 2.0)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "vaso":
		jugador.camara.temblor(0.25)


func _al_morir(_t: String) -> void:
	if botella:
		Efectos.lanzar_objeto(get_parent(), botella.mesh, botella.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)))
		botella.visible = false
