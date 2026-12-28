class_name EnemigoPetanca
extends EnemigoCamarero
## El de la Petanca ([DOC] Jubilados, propuesta): lanza bolas de petanca a ras
## de suelo desde lejos. Rueda hacia los pies y llega por un lado: se esquiva
## apartándose (andando o con A o D), como los vasos del Camarero.


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "petanca"
	cuerpo.sostener(ModelosObjetos.jubilados("bola_petanca"), "i", Vector3(0, -0.08, -0.04), Vector3.ZERO, 1.0)


func _pose_guardia() -> Dictionary:
	return Poses.guardia()


func _lado_lanzar() -> String:
	return "derecha" if randf() < 0.5 else "izquierda"


func _altura_objetivo(_a: Ataque) -> float:
	return 0.12


## Sale de la mano, bota una vez y rueda por el suelo.
func _punto_vuelo(desde: Vector3, objetivo: Vector3, t: float) -> Vector3:
	var p := desde.lerp(objetivo, t)
	var suelo := objetivo.y
	if t < 0.3:
		p.y = lerpf(desde.y, suelo, t / 0.3) + sin(t / 0.3 * PI) * 0.4
	else:
		p.y = suelo + absf(sin((t - 0.3) / 0.7 * PI)) * 0.12
	return p


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	# Agachado, la bola atrás, como en el campo de petanca.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-35, -15, 0), "cadera_pos": Vector3(0, -0.2, 0),
		"hombro_d": Vector3(-50, 0, 10), "codo_d": Vector3(10, 0, 0), "pierna_d": Vector3(-40, 0, 0), "rodilla_d": Vector3(-60, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-30, 5, 0), "cadera_pos": Vector3(0, -0.15, 0),
		"hombro_d": Vector3(70, 0, 0), "codo_d": Vector3(0, 0, 0), "pierna_d": Vector3(-40, 0, 0), "rodilla_d": Vector3(-50, 0, 0)})


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.jubilados("bola_petanca")


func _al_llegar_proyectil(v: Node3D) -> void:
	Efectos.polvo(v.get_parent(), v.global_position, 8)
	Sonido.efecto("golpe_objeto", -6.0, 1.5)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "vaso":
		jugador.camara.temblor(0.25)
