class_name EnemigoBoina
extends EnemigoCamarero
## El de la Boina ([DOC] Jubilados): lanza la boina desde lejos y, si le da,
## deja ciego al jugador igual que la arena de Playa (se quita agitando la
## cámara o con la tecla de la opción). Se esquiva como los vasos del
## Camarero. Siempre lleva otra boina puesta.


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "boina"


func _pose_guardia() -> Dictionary:
	return Poses.guardia()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	# Se quita la boina con la derecha, como un frisbi.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(4, -30, 0), "hombro_d": Vector3(150, 0, 40), "codo_d": Vector3(100, 0, 0), "cabeza": Vector3(-4, 25, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	return Poses.mezclar(Poses.lanzar(), {"torso": Vector3(-6, 30, 0), "hombro_d": Vector3(80, 0, -10)})


func _punto_vuelo(desde: Vector3, objetivo: Vector3, t: float) -> Vector3:
	# Planea en curva, como un frisbi.
	var p := desde.lerp(objetivo, t)
	p += global_basis.x * sin(t * PI) * 0.6
	p.y += sin(t * PI) * 0.25
	return p


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.jubilados("boina")


func _al_llegar_proyectil(_v: Node3D) -> void:
	Sonido.efecto("zas", -8.0, 0.7)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "vaso" and pelea:
		pelea.cegar_boina()
