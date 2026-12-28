class_name EnemigoCarretilla
extends EnemigoCamarero
## El de la Carretilla ([DOC] Obras): lanza los ladrillos que lleva en la
## carretilla. Pelea como el Camarero (de lejos, se esquiva igual), pero sin
## bandeja: empuja la carretilla y se le puede pegar de frente.

var carretilla: MeshInstance3D


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "carretilla"
	carretilla = Materiales.malla_con(ModelosObjetos.herramienta("carretilla"), cuerpo.mat)
	# Inclinada, con la rueda en el suelo y los mangos a la altura de las manos.
	carretilla.position = Vector3(0, 0.62, -0.36)
	carretilla.rotation_degrees = Vector3(-25, 0, 0)
	carretilla.scale = Vector3.ONE * 1.3
	add_child(carretilla)


func _pose_guardia() -> Dictionary:
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-12, 0, 0),
		"hombro_d": Vector3(38, 0, 8), "codo_d": Vector3(20, 0, 0), "mano_d": Vector3(10, 0, 0),
		"hombro_i": Vector3(38, 0, -8), "codo_i": Vector3(20, 0, 0), "mano_i": Vector3(10, 0, 0)})


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	var b := _pose_guardia()
	return Poses.mezclar(Poses.tirar(true), {"hombro_i": b.hombro_i, "codo_i": b.codo_i, "mano_i": b.mano_i})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	var b := _pose_guardia()
	return Poses.mezclar(Poses.tirar(false), {"hombro_i": b.hombro_i, "codo_i": b.codo_i, "mano_i": b.mano_i})


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.herramienta("ladrillo")


func _al_llegar_proyectil(v: Node3D) -> void:
	Efectos.polvo(v.get_parent(), v.global_position, 8)
	Sonido.efecto("romper", -6.0, 1.1)
	for k in 3:
		Efectos.lanzar_objeto(v.get_parent(), ModelosObjetos.cubito(Color(0.72, 0.32, 0.22)), v.global_position,
			Vector3(randf_range(-2, 2), randf_range(1.5, 3), randf_range(-2, 2)), 0.7)


func _al_morir(_t: String) -> void:
	if carretilla:
		var tw := carretilla.create_tween()
		tw.tween_property(carretilla, "rotation_degrees:z", 70.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Sonido.efecto("caida", -4.0, 1.2)
