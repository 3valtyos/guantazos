class_name EnemigoSilla
extends EnemigoCasco
## El de la Silla de Ruedas ([DOC] Jubilados, propuesta): el más rápido. Va
## sentado y embiste derrapando: carga en línea recta (se esquiva de lado,
## A o D, como El del Casco) y, si falla, se pasa de largo derrapando.

var silla: MeshInstance3D
var derrapes := 0
var _derrape := 0.0
var _dir_derrape := Vector3.ZERO


func _al_crear() -> void:
	silla = Materiales.malla_con(ModelosObjetos.jubilados("silla_ruedas"), cuerpo.mat)
	add_child(silla)


func _aguanta_objetos() -> bool:
	return false


func _pose_guardia() -> Dictionary:
	return Poses.mezclar(Poses.sentado_dormido(), {"cabeza": Vector3(4, 0, 0), "torso": Vector3(-4, 0, 0),
		"hombro_d": Vector3(30, 0, 10), "codo_d": Vector3(60, 0, 0), "hombro_i": Vector3(30, 0, -10), "codo_i": Vector3(60, 0, 0)})


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	var s := 1.0 if lado == "derecha" else -1.0
	if especial != "embestida":
		return Poses.mezclar(_pose_guardia(), {"torso": Vector3(-6, -25 * s, 0), "hombro_d": Vector3(30, 0, 60), "codo_d": Vector3(90, 0, 0)})
	# Agarra las ruedas y se echa hacia delante.
	return Poses.mezclar(_pose_guardia(), {"torso": Vector3(-28, 0, 10 * s), "cabeza": Vector3(14, 0, 0),
		"hombro_d": Vector3(-20, 0, 25), "codo_d": Vector3(10, 0, 0), "hombro_i": Vector3(-20, 0, -25), "codo_i": Vector3(10, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "embestida":
		return Poses.mezclar(_pose_guardia(), {"torso": Vector3(-10, 20, 0), "hombro_d": Vector3(90, 0, 0), "codo_d": Vector3(5, 0, 0)})
	return Poses.mezclar(_pose_guardia(), {"torso": Vector3(-35, 0, 0), "cabeza": Vector3(20, 0, 0),
		"hombro_d": Vector3(60, 0, 10), "codo_d": Vector3(10, 0, 0), "hombro_i": Vector3(60, 0, -10), "codo_i": Vector3(10, 0, 0)})


## Rueda más deprisa que los demás andan.
func _ir_hacia(punto: Vector3, vel: float, delta: float) -> void:
	super(punto, vel * Numeros.f("silla", "factor_velocidad"), delta)


func _proceso_tipo(delta: float, dist: float) -> bool:
	if _derrape > 0.0:
		_derrape -= delta
		velocity.x = _dir_derrape.x * _derrape * 8.0
		velocity.z = _dir_derrape.z * _derrape * 8.0
		rotation.y += delta * 9.0 * signf(_dir_derrape.dot(global_basis.x) + 0.01)
		if randf() < delta * 30.0:
			Efectos.polvo(get_parent(), global_position, 3)
		return estado == "aturdido"
	return super(delta, dist)


func _al_fallar(a: Ataque) -> void:
	super(a)
	if a.especial == "embestida":
		# Se pasa de largo derrapando.
		derrapes += 1
		_derrape = Numeros.f("silla", "segundos_derrape")
		_dir_derrape = -global_basis.z
		Sonido.efecto("esquiva", -4.0, 0.6)


func _physics_process(delta: float) -> void:
	super(delta)
	# Sentado: las piernas no andan.
	cuerpo.velocidad_andar = 0.0


func _al_morir(_t: String) -> void:
	if silla:
		var tw := create_tween()
		tw.tween_property(silla, "rotation:z", 1.4, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
